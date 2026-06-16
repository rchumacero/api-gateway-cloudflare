/**
 * Cloudflare API Gateway - KPLIAN
 * Secure routing with Zitadel JWT validation
 */

const ALLOWED_ORIGINS = [
  'http://127.0.0.1:5173',
  'http://localhost:5173',
  'http://localhost:3000',
  'http://localhost:8081',
  'https://app.kplian.com',
  'https://app-dev-local.kplian.com'
];

const CORS_HEADERS = {
  'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, PATCH, OPTIONS, HEAD',
  'Access-Control-Allow-Headers': 'accept, authorization, content-type, x-requested-with, X-Vendor-Id, accept-language, time-zone',
  'Access-Control-Allow-Credentials': 'true',
  'Access-Control-Max-Age': '86400',
};

// Global cache for JWKS keys to improve performance
let jwksCache = null;

// Cache for UserInfo to avoid redundant Zitadel calls
const userInfoCache = new Map();

function getCorsHeaders(origin) {
  if (ALLOWED_ORIGINS.includes(origin) || (origin && origin.includes('localhost'))) {
    return { ...CORS_HEADERS, 'Access-Control-Allow-Origin': origin };
  }
  return { ...CORS_HEADERS, 'Access-Control-Allow-Origin': origin || '*' };
}

/**
 * Decodes Base64URL strings safely
 */
function base64urlDecode(str) {
  const cleaned = str.replace(/-/g, '+').replace(/_/g, '/').replace(/[^A-Za-z0-9\+\/]/g, '');
  const padded = cleaned.padEnd(cleaned.length + (4 - cleaned.length % 4) % 4, '=');
  const binary = atob(padded);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return new TextDecoder().decode(bytes).replace(/[\x00-\x1F\x7F-\x9F\uFEFF]/g, '');
}

/**
 * Validates JWT from Zitadel (RS256)
 */
async function verifyJWT(token, env) {
  try {
    const parts = token.trim().split('.');
    if (parts.length !== 3) throw new Error('Malformed token structure');

    const header = JSON.parse(base64urlDecode(parts[0]));
    const payload = JSON.parse(base64urlDecode(parts[1]));

    // Claim validation
    const now = Math.floor(Date.now() / 1000);
    if (payload.iss !== env.ZITADEL_ISSUER) throw new Error('Invalid token issuer');
    if (payload.exp < now) throw new Error('Token has expired');

    const isAudValid = payload.aud === env.ZITADEL_CLIENT_ID ||
      (Array.isArray(payload.aud) && payload.aud.includes(env.ZITADEL_CLIENT_ID));

    if (!isAudValid) throw new Error('Token audience mismatch');

    // Fetch and cache JWKS
    if (!jwksCache) {
      const issuer = env.ZITADEL_ISSUER.endsWith('/') ? env.ZITADEL_ISSUER.slice(0, -1) : env.ZITADEL_ISSUER;
      const jwksUrl = `${issuer}/oauth/v2/keys`;
      const resp = await fetch(jwksUrl);
      if (!resp.ok) throw new Error('Could not fetch JWKS from Zitadel');
      jwksCache = await resp.json();
    }

    const keyData = jwksCache.keys.find(k => k.kid === header.kid);
    if (!keyData) throw new Error('Matching public key not found in JWKS');

    // Verify signature using Web Crypto API
    const key = await crypto.subtle.importKey(
      'jwk', keyData,
      { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
      false, ['verify']
    );

    const signature = Uint8Array.from(atob(parts[2].replace(/-/g, '+').replace(/_/g, '/').replace(/[^A-Za-z0-9\+\/]/g, '')), c => c.charCodeAt(0));
    const data = new TextEncoder().encode(parts[0] + '.' + parts[1]);
    const isValid = await crypto.subtle.verify('RSASSA-PKCS1-v1_5', key, signature, data);

    if (!isValid) throw new Error('Invalid token signature');

    return { valid: true, payload };
  } catch (err) {
    return { valid: false, error: err.message };
  }
}

export default {
  async fetch(request, env) {
    const origin = request.headers.get('Origin') || '';

    // Handle Pre-flight
    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: getCorsHeaders(origin) });
    }

    const url = new URL(request.url);
    const path = url.pathname;

    // Determine if this is a public health check endpoint
    const isHealthCheck = path.endsWith('/health') ||
                          path.endsWith('/health/live') ||
                          path.endsWith('/health/ready') ||
                          path.endsWith('/health/started');

    let userIdentifier = 'anonymous';

    if (!isHealthCheck) {
      // Authentication Layer
      const authHeader = request.headers.get('Authorization');
      if (!authHeader || !authHeader.startsWith('Bearer ')) {
        return new Response(JSON.stringify({ error: 'Unauthorized', details: 'Missing Authorization header' }), {
          status: 401,
          headers: { ...getCorsHeaders(origin), 'Content-Type': 'application/json' }
        });
      }

      const token = authHeader.split(' ')[1];
      const authResult = await verifyJWT(token, env);

      if (!authResult.valid) {
        return new Response(JSON.stringify({
          error: 'Unauthorized',
          details: authResult.error
        }), {
          status: 401,
          headers: { ...getCorsHeaders(origin), 'Content-Type': 'application/json' },
        });
      }

      // Try to get a human-readable identifier from token
      userIdentifier = authResult.payload.preferred_username ||
        authResult.payload.email ||
        authResult.payload.name;

      // If identifier is missing from token, try to fetch from UserInfo endpoint (with cache)
      if (!userIdentifier || userIdentifier === authResult.payload.sub) {
        const cacheKey = authResult.payload.sub;
        if (userInfoCache.has(cacheKey)) {
          userIdentifier = userInfoCache.get(cacheKey);
        } else {
          try {
            const issuer = env.ZITADEL_ISSUER.endsWith('/') ? env.ZITADEL_ISSUER.slice(0, -1) : env.ZITADEL_ISSUER;
            const userInfoResp = await fetch(`${issuer}/oidc/v1/userinfo`, {
              headers: { Authorization: `Bearer ${token}` }
            });
            if (userInfoResp.ok) {
              const userInfo = await userInfoResp.json();
              userIdentifier = userInfo.preferred_username || userInfo.email || userInfo.name || authResult.payload.sub;
              // Cache for the duration of the worker isolate
              userInfoCache.set(cacheKey, userIdentifier);
            }
          } catch (e) {
            console.error('Gateway: Failed to fetch userinfo', e);
            userIdentifier = authResult.payload.sub;
          }
        }
      }
    }

    // Routing Logic
    const routes = {
      '/parameter': env.PARAMETER_SERVICE_URL,
      '/bucket': env.BUCKET_SERVICE_URL,
      '/products': env.PRODUCTS_SERVICE_URL,
      '/production': env.PRODUCTION_SERVICE_URL,
      '/warehouse': env.WAREHOUSE_SERVICE_URL,
      '/access': env.ACCESS_SERVICE_URL,
      '/crm': env.CRM_SERVICE_URL,
      '/obituary': env.OBITUARY_SERVICE_URL,
      '/translation': env.TRANSLATION_SERVICE_URL,
      '/workflow': env.WORKFLOW_SERVICE_URL,
    };

    const prefix = Object.keys(routes).find(p => path.startsWith(p));

    if (!prefix) {
      return new Response('Not Found', { status: 404, headers: getCorsHeaders(origin) });
    }

    const targetUrl = routes[prefix] + path.slice(prefix.length) + url.search;
    // Forward headers (skipping Host to avoid Cloudflare routing issues)
    const backendHeaders = new Headers();
    for (const [key, value] of request.headers.entries()) {
      if (key.toLowerCase() !== 'host') {
        backendHeaders.set(key, value);
      }
    }
    backendHeaders.set('X-User-Id', userIdentifier);

    try {
      const response = await fetch(new Request(targetUrl, {
        method: request.method,
        headers: backendHeaders,
        body: request.method !== 'GET' && request.method !== 'HEAD' ? request.body : null,
        redirect: 'manual',
      }));

      const newHeaders = new Headers(response.headers);
      const cors = getCorsHeaders(origin);
      for (const [k, v] of Object.entries(cors)) newHeaders.set(k, v);

      // Debug header to see what reached the backend
      newHeaders.set('X-Debug-User-Id', userIdentifier);

      return new Response(response.body, { status: response.status, headers: newHeaders });
    } catch (e) {
      return new Response(`Gateway error: ${e.message}`, { status: 502, headers: getCorsHeaders(origin) });
    }
  }
};
