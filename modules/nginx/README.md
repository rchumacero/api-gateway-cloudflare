# Local Nginx API Gateway Guide

This directory contains the alternative Nginx-based API Gateway setup for local development.

## 1. Update `/etc/hosts`

To route the local gateway domain (`local-dev-gateway.kplian.com`) to your machine, run the following command in your terminal:

127.0.0.1 local-dev-gateway.kplian.com

## 2. Launch Nginx API Gateway

Navigate to this directory and start the Docker container:

```bash
cd modules/nginx
docker compose up --build -d
```

## 3. Verify the Setup

Once running, you can test that Nginx correctly routes requests to your local microservices (ensure your local microservices are running on their respective ports):

### Health Check (Bypasses authentication)
```bash
curl -k -i https://local-dev-gateway.kplian.com/access/health
```

### Protected Route (Fails without token)
```bash
curl -k -i https://local-dev-gateway.kplian.com/access/some-route
```

### Protected Route (Passes with token present)
```bash
curl -k -i -H "Authorization: Bearer test_token" https://local-dev-gateway.kplian.com/access/some-route
```
