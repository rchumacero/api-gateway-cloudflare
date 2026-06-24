#!/bin/sh

mkdir -p /etc/nginx/certs

if [ ! -f /etc/nginx/certs/nginx.crt ]; then
  echo "Generating self-signed SSL certificates for local-dev-gateway.kplian.com..."
  openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout /etc/nginx/certs/nginx.key \
    -out /etc/nginx/certs/nginx.crt \
    -subj "/C=US/ST=State/L=City/O=Organization/OU=Dev/CN=local-dev-gateway.kplian.com"
fi

exec "$@"
