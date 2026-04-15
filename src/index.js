const ALLOWED_ORIGINS = [
  'http://127.0.0.1:5173',
  'http://localhost:5173',
  'http://localhost:3000',
];

const CORS_HEADERS = {
  'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, PATCH, OPTIONS, HEAD',
  'Access-Control-Allow-Headers': 'accept, authorization, content-type, x-requested-with',
  'Access-Control-Allow-Credentials': 'true',
  'Access-Control-Max-Age': '86400',
};

function getCorsHeaders(origin) {
  if (ALLOWED_ORIGINS.includes(origin)) {
    return { ...CORS_HEADERS, 'Access-Control-Allow-Origin': origin };
  }
  return {};
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const path = url.pathname;
    const origin = request.headers.get('Origin') || '';

    // Handle CORS preflight
    if (request.method === 'OPTIONS') {
      return new Response(null, {
        status: 204,
        headers: getCorsHeaders(origin),
      });
    }

    const routes = {
      '/parameter': env.PARAMETER_SERVICE_URL,
      '/bucket': env.BUCKET_SERVICE_URL,
      '/products': env.PRODUCTS_SERVICE_URL,
      '/production': env.PRODUCTION_SERVICE_URL,
      '/warehouse': env.WAREHOUSE_SERVICE_URL,
      '/access': env.ACCESS_SERVICE_URL,
      '/crm': env.CRM_SERVICE_URL,
      '/obituary': env.OBITUARY_SERVICE_URL,
    };

    let targetUrl = null;
    const prefix = Object.keys(routes).find(p => path.startsWith(p));

    if (prefix) {
      // Strips the prefix and appends the rest to the base service URL
      // Example: /access/api/v1/profiles -> ACCESS_SERVICE_URL + /api/v1/profiles
      const subPath = path.slice(prefix.length);
      targetUrl = routes[prefix] + subPath;
    }

    if (!targetUrl) {
      return new Response('Route not found', {
        status: 404,
        headers: getCorsHeaders(origin),
      });
    }

    // Rewrite the URL for the backend
    const backendRequest = new Request(targetUrl, {
      method: request.method,
      headers: request.headers,
      body: request.method !== 'GET' && request.method !== 'HEAD' ? request.body : null,
      redirect: 'follow',
    });

    try {
      const response = await fetch(backendRequest);
      // Inject CORS headers into the proxied response
      const newHeaders = new Headers(response.headers);
      const corsHeaders = getCorsHeaders(origin);
      for (const [key, value] of Object.entries(corsHeaders)) {
        newHeaders.set(key, value);
      }
      return new Response(response.body, {
        status: response.status,
        statusText: response.statusText,
        headers: newHeaders,
      });
    } catch (error) {
      return new Response(
        `Error connecting to backend: ${error.message}. Please check if the backend is publicly accessible.`,
        { status: 502, headers: getCorsHeaders(origin) }
      );
    }
  },
};
