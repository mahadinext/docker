# Nginx Complete Guide

## Table of Contents
- [Overview](#overview)
- [What is Nginx?](#what-is-nginx)
- [How Nginx Works](#how-nginx-works)
- [Nginx in Our Docker Setup](#nginx-in-our-docker-setup)
- [Configuration Deep Dive](#configuration-deep-dive)
- [Real-Life Scenarios](#real-life-scenarios)
- [Performance Optimization](#performance-optimization)
- [Security Configuration](#security-configuration)
- [Troubleshooting](#troubleshooting)
- [Monitoring and Debugging](#monitoring-and-debugging)
- [Best Practices](#best-practices)

## Overview

Nginx (pronounced "engine-x") is a high-performance web server, reverse proxy, and load balancer. It's designed to handle high concurrency with minimal memory usage and is widely used for serving static content, proxying requests to backend services, and load balancing.

### Why Nginx?
- **High Performance**: Handles thousands of concurrent connections
- **Low Memory Usage**: Event-driven architecture
- **Reverse Proxy**: Routes requests to backend services
- **Load Balancing**: Distributes traffic across multiple servers
- **SSL Termination**: Handles HTTPS encryption/decryption
- **Static File Serving**: Efficiently serves static assets
- **Caching**: Built-in caching capabilities

## What is Nginx?

### Nginx vs Apache

#### **Apache (Traditional)**
```
Request → Apache Process → PHP Module → Response
```
- Process-based model
- One process per connection
- Higher memory usage
- Good for dynamic content

#### **Nginx (Modern)**
```
Request → Nginx Worker → FastCGI → PHP-FPM → Response
```
- Event-driven model
- One worker handles many connections
- Lower memory usage
- Excellent for static content and reverse proxy

### Key Components

#### 1. **Master Process**
- Manages worker processes
- Handles configuration reloading
- Manages log rotation
- Controls worker lifecycle

#### 2. **Worker Processes**
- Handle actual requests
- Event-driven architecture
- Independent of each other
- Can be restarted without downtime

#### 3. **Configuration Modules**
- **Core Module**: Basic functionality
- **HTTP Module**: Web server features
- **Mail Module**: Email proxy
- **Stream Module**: TCP/UDP proxy

## How Nginx Works

### Request Processing

```
1. Client Request → Nginx
2. Nginx → Location Matching
3. Nginx → Static File OR Proxy
4. If Proxy → Backend Service (PHP-FPM)
5. Backend → Response → Nginx
6. Nginx → Client Response
```

### Event-Driven Architecture

#### **Event Types**
- **Read Events**: Incoming data
- **Write Events**: Outgoing data
- **Timer Events**: Timeouts
- **Signal Events**: Process signals

#### **Worker Process Lifecycle**
```
1. Master starts workers
2. Workers wait for events (epoll/kqueue)
3. Event occurs → Worker processes
4. Worker handles request
5. Worker returns to event loop
```

### Connection Handling

#### **Connection States**
- **Reading**: Receiving request
- **Processing**: Handling request
- **Writing**: Sending response
- **Waiting**: Idle connection

#### **Keep-Alive Connections**
```
Client ←→ Nginx (Keep-Alive) ←→ PHP-FPM (FastCGI)
```

## Nginx in Our Docker Setup

### Current Configuration

```yaml
nginx:
  build:
    context: ./docker
    dockerfile: nginx/Dockerfile
  container_name: fn-nginx
  ports:
    - "81:81"
    - "7777:81"
  volumes:
    - ./src:/var/www/
  networks:
    - backend
```

### Architecture in Our Setup

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   Client        │    │   Nginx         │    │   PHP-FPM       │
│   Browser       │───▶│   Container     │───▶│   Container     │
└─────────────────┘    └─────────────────┘    └─────────────────┘
                              │                        │
                              │                        │
                              ▼                        ▼
                       ┌─────────────┐         ┌─────────────┐
                       │ Port 81     │         │ Unix Socket │
                       │ Port 7777   │         │ /var/run/   │
                       │ (External)  │         │ php-fpm/    │
                       └─────────────┘         └─────────────┘
```

### Volume Configuration

#### **Bind Mount for Source Code**
```yaml
- ./src:/var/www/
```

**Why bind mount?**
- Direct access to Laravel application
- Live code editing
- Static file serving
- Development workflow

### Port Configuration

#### **Multiple Ports**
```yaml
ports:
  - "81:81"      # Primary port
  - "7777:81"    # Alternative port
```

**Benefits:**
- Multiple access points
- Load testing
- Development flexibility
- Port conflict avoidance

## Configuration Deep Dive

### Nginx Configuration Structure

#### **Main Configuration**
```nginx
# /etc/nginx/nginx.conf
user nginx;
worker_processes auto;
error_log /var/log/nginx/error.log;
pid /var/run/nginx.pid;

events {
    worker_connections 1024;
    use epoll;
    multi_accept on;
}

http {
    include /etc/nginx/mime.types;
    default_type application/octet-stream;
    
    # Logging
    log_format main '$remote_addr - $remote_user [$time_local] "$request" '
                    '$status $body_bytes_sent "$http_referer" '
                    '"$http_user_agent" "$http_x_forwarded_for"';
    
    access_log /var/log/nginx/access.log main;
    
    # Performance
    sendfile on;
    tcp_nopush on;
    tcp_nodelay on;
    keepalive_timeout 65;
    
    # Gzip compression
    gzip on;
    gzip_vary on;
    gzip_min_length 1024;
    gzip_types text/plain text/css application/json application/javascript text/xml application/xml application/xml+rss text/javascript;
    
    # Include server configurations
    include /etc/nginx/conf.d/*.conf;
}
```

#### **Server Configuration**
```nginx
# /etc/nginx/conf.d/default.conf
server {
    listen 81;
    server_name localhost;
    
    root /var/www/public;
    index index.php index.html;
    
    # Security headers
    add_header X-Frame-Options "SAMEORIGIN";
    add_header X-Content-Type-Options "nosniff";
    
    # Client settings
    client_max_body_size 1024M;
    
    # Main location block
    location / {
        try_files $uri $uri/ /index.php?$query_string;
    }
    
    # PHP processing
    location ~ \.php$ {
        fastcgi_pass php-fpm:9000;
        fastcgi_param SCRIPT_FILENAME $realpath_root$fastcgi_script_name;
        include fastcgi_params;
    }
    
    # Static files
    location ~* \.(jpg|jpeg|png|gif|ico|css|js)$ {
        expires 1w;
        access_log off;
        add_header Cache-Control "public";
    }
    
    # Security
    location ~ /\.(?!well-known).* {
        deny all;
    }
}
```

### Location Block Types

#### 1. **Exact Match (=)**
```nginx
location = / {
    # Only matches exactly "/"
}
```

#### 2. **Prefix Match (^~)**
```nginx
location ^~ /api/ {
    # Matches "/api/" and anything after
}
```

#### 3. **Regular Expression (~)**
```nginx
location ~ \.php$ {
    # Matches any .php file
}
```

#### 4. **Case-Insensitive Regex (~*)**
```nginx
location ~* \.(jpg|jpeg|png)$ {
    # Matches image files (case-insensitive)
}
```

### FastCGI Configuration

#### **Basic FastCGI**
```nginx
location ~ \.php$ {
    fastcgi_pass php-fpm:9000;
    fastcgi_param SCRIPT_FILENAME $realpath_root$fastcgi_script_name;
    include fastcgi_params;
}
```

#### **Advanced FastCGI**
```nginx
location ~ \.php$ {
    fastcgi_pass php-fpm:9000;
    fastcgi_index index.php;
    fastcgi_param SCRIPT_FILENAME $realpath_root$fastcgi_script_name;
    fastcgi_param DOCUMENT_ROOT $realpath_root;
    fastcgi_param SERVER_NAME $server_name;
    fastcgi_param QUERY_STRING $query_string;
    fastcgi_param REQUEST_METHOD $request_method;
    fastcgi_param CONTENT_TYPE $content_type;
    fastcgi_param CONTENT_LENGTH $content_length;
    fastcgi_param REQUEST_URI $request_uri;
    fastcgi_param DOCUMENT_URI $document_uri;
    fastcgi_param SERVER_PROTOCOL $server_protocol;
    fastcgi_param HTTPS $https if_not_empty;
    fastcgi_param GATEWAY_INTERFACE CGI/1.1;
    fastcgi_param SERVER_SOFTWARE nginx/$nginx_version;
    fastcgi_param REMOTE_ADDR $remote_addr;
    fastcgi_param REMOTE_PORT $remote_port;
    fastcgi_param SERVER_ADDR $server_addr;
    fastcgi_param SERVER_PORT $server_port;
    fastcgi_param SERVER_NAME $server_name;
    
    # Timeouts
    fastcgi_connect_timeout 60s;
    fastcgi_send_timeout 60s;
    fastcgi_read_timeout 60s;
    
    # Buffering
    fastcgi_buffer_size 128k;
    fastcgi_buffers 4 256k;
    fastcgi_busy_buffers_size 256k;
    
    # Cache
    fastcgi_cache_bypass $skip_cache;
    fastcgi_no_cache $skip_cache;
}
```

## Real-Life Scenarios

### Scenario 1: High-Traffic E-commerce Site

#### **Problem**
- 10,000+ concurrent users
- Mix of static and dynamic content
- Database-heavy operations
- Need for caching and optimization

#### **Solution**
```nginx
# High-performance configuration
worker_processes auto;
worker_connections 4096;

http {
    # Connection optimization
    keepalive_timeout 30;
    keepalive_requests 1000;
    
    # Gzip compression
    gzip on;
    gzip_vary on;
    gzip_min_length 1000;
    gzip_comp_level 6;
    gzip_types
        text/plain
        text/css
        text/xml
        text/javascript
        application/json
        application/javascript
        application/xml+rss
        application/atom+xml
        image/svg+xml;
    
    # Rate limiting
    limit_req_zone $binary_remote_addr zone=api:10m rate=10r/s;
    limit_req_zone $binary_remote_addr zone=login:10m rate=1r/s;
    
    server {
        listen 81;
        server_name example.com;
        
        # Rate limiting
        location /api/ {
            limit_req zone=api burst=20 nodelay;
            try_files $uri $uri/ /index.php?$query_string;
        }
        
        location /login {
            limit_req zone=login burst=5 nodelay;
            try_files $uri $uri/ /index.php?$query_string;
        }
        
        # Static files with aggressive caching
        location ~* \.(jpg|jpeg|png|gif|ico|css|js|woff|woff2|ttf|eot|svg)$ {
            expires 1y;
            add_header Cache-Control "public, immutable";
            access_log off;
        }
        
        # PHP processing
        location ~ \.php$ {
            fastcgi_pass php-fpm:9000;
            fastcgi_param SCRIPT_FILENAME $realpath_root$fastcgi_script_name;
            include fastcgi_params;
            
            # FastCGI optimization
            fastcgi_buffer_size 128k;
            fastcgi_buffers 4 256k;
            fastcgi_busy_buffers_size 256k;
        }
    }
}
```

### Scenario 2: Development Environment

#### **Problem**
- Multiple developers
- Live code editing
- Debugging requirements
- Fast iteration cycles

#### **Solution**
```yaml
# docker-compose.yml
nginx:
  ports:
    - "81:81"      # Main development
    - "8080:81"    # Developer A
    - "8081:81"    # Developer B
    - "8082:81"    # Developer C
  volumes:
    - ./src:/var/www/
    - ./docker/nginx/dev.conf:/etc/nginx/conf.d/default.conf
```

#### **Development Configuration**
```nginx
server {
    listen 81;
    server_name localhost;
    
    root /var/www/public;
    index index.php index.html;
    
    # Development settings
    client_max_body_size 100M;
    
    # Enable detailed logging
    access_log /var/log/nginx/access.log main;
    error_log /var/log/nginx/error.log debug;
    
    # Main location
    location / {
        try_files $uri $uri/ /index.php?$query_string;
    }
    
    # PHP processing with debugging
    location ~ \.php$ {
        fastcgi_pass php-fpm:9000;
        fastcgi_param SCRIPT_FILENAME $realpath_root$fastcgi_script_name;
        fastcgi_param PHP_IDE_CONFIG "serverName=localhost";
        include fastcgi_params;
    }
    
    # Static files (no caching in dev)
    location ~* \.(jpg|jpeg|png|gif|ico|css|js)$ {
        expires -1;
        add_header Cache-Control "no-cache, no-store, must-revalidate";
    }
}
```

### Scenario 3: Microservices Architecture

#### **Problem**
- Multiple backend services
- API gateway functionality
- Load balancing
- Service discovery

#### **Solution**
```nginx
# API Gateway configuration
upstream user-service {
    server user-service:9000;
    keepalive 32;
}

upstream order-service {
    server order-service:9000;
    keepalive 32;
}

upstream payment-service {
    server payment-service:9000;
    keepalive 32;
}

server {
    listen 81;
    server_name api.example.com;
    
    # User service
    location /api/users/ {
        proxy_pass http://user-service/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
    
    # Order service
    location /api/orders/ {
        proxy_pass http://order-service/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
    
    # Payment service
    location /api/payments/ {
        proxy_pass http://payment-service/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

### Scenario 4: Production Deployment with SSL

#### **Problem**
- HTTPS enforcement
- SSL termination
- Security headers
- Performance optimization

#### **Solution**
```nginx
# Redirect HTTP to HTTPS
server {
    listen 80;
    server_name example.com www.example.com;
    return 301 https://$server_name$request_uri;
}

# HTTPS server
server {
    listen 443 ssl http2;
    server_name example.com www.example.com;
    
    # SSL configuration
    ssl_certificate /etc/ssl/certs/example.com.crt;
    ssl_certificate_key /etc/ssl/private/example.com.key;
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers ECDHE-RSA-AES256-GCM-SHA512:DHE-RSA-AES256-GCM-SHA512:ECDHE-RSA-AES256-GCM-SHA384:DHE-RSA-AES256-GCM-SHA384;
    ssl_prefer_server_ciphers off;
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 10m;
    
    # Security headers
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;
    add_header Referrer-Policy "no-referrer-when-downgrade" always;
    add_header Content-Security-Policy "default-src 'self' http: https: data: blob: 'unsafe-inline'" always;
    
    root /var/www/public;
    index index.php index.html;
    
    # Main location
    location / {
        try_files $uri $uri/ /index.php?$query_string;
    }
    
    # PHP processing
    location ~ \.php$ {
        fastcgi_pass php-fpm:9000;
        fastcgi_param SCRIPT_FILENAME $realpath_root$fastcgi_script_name;
        include fastcgi_params;
    }
    
    # Static files
    location ~* \.(jpg|jpeg|png|gif|ico|css|js|woff|woff2|ttf|eot|svg)$ {
        expires 1y;
        add_header Cache-Control "public, immutable";
        access_log off;
    }
}
```

## Performance Optimization

### 1. **Worker Process Optimization**

#### **Calculate Optimal Workers**
```bash
# Formula: CPU cores * 2
# Example: 4 cores = 8 workers
worker_processes 8;

# Or let Nginx decide
worker_processes auto;
```

#### **Worker Connections**
```nginx
events {
    worker_connections 1024;  # Per worker
    use epoll;                # Linux
    multi_accept on;          # Accept multiple connections
    accept_mutex off;         # Disable mutex for better performance
}
```

### 2. **Connection Optimization**

#### **Keep-Alive Settings**
```nginx
http {
    keepalive_timeout 30;      # Keep connections alive for 30s
    keepalive_requests 1000;   # Max requests per connection
    keepalive_disable msie6;   # Disable for old IE
}
```

#### **TCP Optimization**
```nginx
http {
    sendfile on;              # Use sendfile for static files
    tcp_nopush on;            # Optimize TCP packets
    tcp_nodelay on;           # Disable Nagle's algorithm
}
```

### 3. **Gzip Compression**

#### **Basic Gzip**
```nginx
http {
    gzip on;
    gzip_vary on;
    gzip_min_length 1024;
    gzip_comp_level 6;
    gzip_types
        text/plain
        text/css
        text/xml
        text/javascript
        application/json
        application/javascript
        application/xml+rss
        application/atom+xml
        image/svg+xml;
}
```

#### **Advanced Gzip**
```nginx
http {
    gzip on;
    gzip_vary on;
    gzip_min_length 1000;
    gzip_comp_level 6;
    gzip_proxied any;
    gzip_types
        text/plain
        text/css
        text/xml
        text/javascript
        application/json
        application/javascript
        application/xml+rss
        application/atom+xml
        image/svg+xml;
    
    # Pre-compressed files
    gzip_static on;
}
```

### 4. **Caching Configuration**

#### **Browser Caching**
```nginx
# Static files
location ~* \.(jpg|jpeg|png|gif|ico|css|js|woff|woff2|ttf|eot|svg)$ {
    expires 1y;
    add_header Cache-Control "public, immutable";
    access_log off;
}

# HTML files
location ~* \.html$ {
    expires 1h;
    add_header Cache-Control "public, must-revalidate";
}
```

#### **Proxy Caching**
```nginx
http {
    # Cache zone
    proxy_cache_path /var/cache/nginx levels=1:2 keys_zone=my_cache:10m max_size=1g inactive=60m use_temp_path=off;
    
    server {
        location / {
            proxy_cache my_cache;
            proxy_cache_valid 200 302 10m;
            proxy_cache_valid 404 1m;
            proxy_cache_use_stale error timeout updating http_500 http_502 http_503 http_504;
            proxy_cache_lock on;
        }
    }
}
```

### 5. **FastCGI Optimization**

#### **Buffer Settings**
```nginx
location ~ \.php$ {
    fastcgi_pass php-fpm:9000;
    fastcgi_param SCRIPT_FILENAME $realpath_root$fastcgi_script_name;
    include fastcgi_params;
    
    # Buffering
    fastcgi_buffer_size 128k;
    fastcgi_buffers 4 256k;
    fastcgi_busy_buffers_size 256k;
    fastcgi_temp_file_write_size 256k;
    
    # Timeouts
    fastcgi_connect_timeout 60s;
    fastcgi_send_timeout 60s;
    fastcgi_read_timeout 60s;
    
    # Cache
    fastcgi_cache_bypass $skip_cache;
    fastcgi_no_cache $skip_cache;
}
```

## Security Configuration

### 1. **Security Headers**

#### **Basic Security Headers**
```nginx
server {
    # Prevent clickjacking
    add_header X-Frame-Options "SAMEORIGIN" always;
    
    # Prevent MIME type sniffing
    add_header X-Content-Type-Options "nosniff" always;
    
    # XSS protection
    add_header X-XSS-Protection "1; mode=block" always;
    
    # Referrer policy
    add_header Referrer-Policy "no-referrer-when-downgrade" always;
    
    # Content Security Policy
    add_header Content-Security-Policy "default-src 'self' http: https: data: blob: 'unsafe-inline'" always;
}
```

#### **Advanced Security Headers**
```nginx
server {
    # HSTS
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains; preload" always;
    
    # Permissions Policy
    add_header Permissions-Policy "geolocation=(), microphone=(), camera=()" always;
    
    # Cross-Origin Policies
    add_header Cross-Origin-Embedder-Policy "require-corp" always;
    add_header Cross-Origin-Opener-Policy "same-origin" always;
    add_header Cross-Origin-Resource-Policy "same-origin" always;
}
```

### 2. **Rate Limiting**

#### **Basic Rate Limiting**
```nginx
http {
    # Rate limit zones
    limit_req_zone $binary_remote_addr zone=api:10m rate=10r/s;
    limit_req_zone $binary_remote_addr zone=login:10m rate=1r/s;
    limit_req_zone $binary_remote_addr zone=general:10m rate=100r/s;
    
    server {
        # API rate limiting
        location /api/ {
            limit_req zone=api burst=20 nodelay;
            try_files $uri $uri/ /index.php?$query_string;
        }
        
        # Login rate limiting
        location /login {
            limit_req zone=login burst=5 nodelay;
            try_files $uri $uri/ /index.php?$query_string;
        }
        
        # General rate limiting
        location / {
            limit_req zone=general burst=50 nodelay;
            try_files $uri $uri/ /index.php?$query_string;
        }
    }
}
```

#### **Advanced Rate Limiting**
```nginx
http {
    # Different zones for different purposes
    limit_req_zone $binary_remote_addr zone=api:10m rate=10r/s;
    limit_req_zone $binary_remote_addr zone=static:10m rate=100r/s;
    limit_req_zone $binary_remote_addr zone=admin:10m rate=5r/s;
    
    # Connection limiting
    limit_conn_zone $binary_remote_addr zone=conn_limit_per_ip:10m;
    limit_conn_zone $server_name zone=conn_limit_per_server:10m;
    
    server {
        # Connection limits
        limit_conn conn_limit_per_ip 20;
        limit_conn conn_limit_per_server 1000;
        
        # API endpoints
        location /api/ {
            limit_req zone=api burst=20 nodelay;
            limit_req_status 429;
            try_files $uri $uri/ /index.php?$query_string;
        }
        
        # Admin area
        location /admin/ {
            limit_req zone=admin burst=10 nodelay;
            try_files $uri $uri/ /index.php?$query_string;
        }
    }
}
```

### 3. **Access Control**

#### **IP Whitelisting/Blacklisting**
```nginx
server {
    # Block specific IPs
    deny 192.168.1.100;
    deny 10.0.0.0/8;
    
    # Allow specific IPs
    allow 192.168.1.0/24;
    allow 10.0.0.0/8;
    deny all;
    
    # Block user agents
    if ($http_user_agent ~* (bot|crawler|spider)) {
        return 403;
    }
    
    # Block specific requests
    location ~* \.(env|log|sql)$ {
        deny all;
    }
}
```

#### **Geographic Blocking**
```nginx
# Load GeoIP module
load_module modules/ngx_http_geoip_module.so;

http {
    # GeoIP database
    geoip_country /usr/share/GeoIP/GeoIP.dat;
    
    # Map countries to allow/deny
    map $geoip_country_code $allowed_country {
        default no;
        US yes;
        CA yes;
        GB yes;
        DE yes;
    }
    
    server {
        if ($allowed_country = no) {
            return 403;
        }
    }
}
```

## Troubleshooting

### Common Issues

#### 1. **502 Bad Gateway Error**

**Symptoms:**
- Nginx returns 502 error
- Backend service not responding
- Connection refused

**Diagnosis:**
```bash
# Check Nginx error logs
docker logs fn-nginx

# Check if PHP-FPM is running
docker exec fn-php-fpm ps aux | grep php-fpm

# Test FastCGI connection
docker exec fn-nginx curl -I http://php-fpm:9000
```

**Solutions:**
```bash
# Restart PHP-FPM
docker restart fn-php-fpm

# Check socket permissions
docker exec fn-php-fpm ls -la /var/run/php-fpm/

# Test configuration
docker exec fn-nginx nginx -t
```

#### 2. **413 Request Entity Too Large**

**Symptoms:**
- File upload fails
- Large POST requests rejected
- 413 error in logs

**Diagnosis:**
```bash
# Check client_max_body_size
docker exec fn-nginx nginx -T | grep client_max_body_size

# Check PHP upload limits
docker exec fn-php-fpm php -i | grep upload_max_filesize
```

**Solutions:**
```nginx
# Increase client body size
client_max_body_size 100M;

# Increase PHP limits
php_admin_value[upload_max_filesize] = 100M
php_admin_value[post_max_size] = 100M
```

#### 3. **504 Gateway Timeout**

**Symptoms:**
- Long-running requests timeout
- 504 error after 60 seconds
- Backend processing too slow

**Diagnosis:**
```bash
# Check timeout settings
docker exec fn-nginx nginx -T | grep timeout

# Check PHP execution time
docker exec fn-php-fpm php -i | grep max_execution_time
```

**Solutions:**
```nginx
# Increase timeouts
fastcgi_connect_timeout 300s;
fastcgi_send_timeout 300s;
fastcgi_read_timeout 300s;

# Increase PHP execution time
php_admin_value[max_execution_time] = 300
```

### Debugging Commands

#### **Configuration Testing**
```bash
# Test Nginx configuration
docker exec fn-nginx nginx -t

# Show full configuration
docker exec fn-nginx nginx -T

# Check configuration syntax
docker exec fn-nginx nginx -t -c /etc/nginx/nginx.conf
```

#### **Log Analysis**
```bash
# Access logs
docker exec fn-nginx tail -f /var/log/nginx/access.log

# Error logs
docker exec fn-nginx tail -f /var/log/nginx/error.log

# Real-time monitoring
docker exec fn-nginx tail -f /var/log/nginx/access.log | grep -E "(GET|POST|PUT|DELETE)"
```

#### **Performance Monitoring**
```bash
# Active connections
docker exec fn-nginx netstat -an | grep :81 | wc -l

# Process status
docker exec fn-nginx ps aux

# Memory usage
docker exec fn-nginx free -h

# Disk usage
docker exec fn-nginx df -h
```

## Monitoring and Debugging

### Health Checks

#### **Basic Health Check**
```yaml
healthcheck:
  test: ["CMD", "curl", "-f", "http://localhost:81/health"]
  interval: 30s
  timeout: 10s
  retries: 3
  start_period: 40s
```

#### **Custom Health Check Script**
```bash
#!/bin/bash
# nginx-healthcheck

# Check if Nginx is running
if ! pgrep nginx > /dev/null; then
    echo "Nginx is not running"
    exit 1
fi

# Check if port is listening
if ! netstat -ln | grep :81 > /dev/null; then
    echo "Port 81 is not listening"
    exit 1
fi

# Test HTTP response
if ! curl -f http://localhost:81/health > /dev/null 2>&1; then
    echo "HTTP health check failed"
    exit 1
fi

echo "Nginx is healthy"
exit 0
```

### Monitoring Tools

#### **Real-time Monitoring**
```bash
# Monitor access logs
docker exec fn-nginx tail -f /var/log/nginx/access.log

# Monitor error logs
docker exec fn-nginx tail -f /var/log/nginx/error.log

# Monitor connections
watch "docker exec fn-nginx netstat -an | grep :81 | wc -l"
```

#### **Performance Metrics**
```bash
# Response time testing
curl -w "@curl-format.txt" -o /dev/null -s "http://localhost:81/"

# Load testing
ab -n 1000 -c 10 http://localhost:81/

# Stress testing
wrk -t12 -c400 -d30s http://localhost:81/
```

### Log Analysis

#### **Access Log Analysis**
```bash
# Most requested URLs
docker exec fn-nginx awk '{print $7}' /var/log/nginx/access.log | sort | uniq -c | sort -nr | head -20

# Response status codes
docker exec fn-nginx awk '{print $9}' /var/log/nginx/access.log | sort | uniq -c | sort -nr

# Top IP addresses
docker exec fn-nginx awk '{print $1}' /var/log/nginx/access.log | sort | uniq -c | sort -nr | head -20
```

#### **Error Log Analysis**
```bash
# Common errors
docker exec fn-nginx grep -i "error\|warn" /var/log/nginx/error.log

# 404 errors
docker exec fn-nginx grep "404" /var/log/nginx/access.log

# 500 errors
docker exec fn-nginx grep "500" /var/log/nginx/access.log
```

## Best Practices

### 1. **Configuration Management**

#### **Environment-Specific Settings**
```yaml
# Development
nginx:
  environment:
    - NGINX_WORKER_PROCESSES=2
    - NGINX_WORKER_CONNECTIONS=1024
    - NGINX_CLIENT_MAX_BODY_SIZE=100M

# Production
nginx:
  environment:
    - NGINX_WORKER_PROCESSES=auto
    - NGINX_WORKER_CONNECTIONS=4096
    - NGINX_CLIENT_MAX_BODY_SIZE=10M
```

#### **Configuration Templates**
```nginx
# nginx.conf.template
user nginx;
worker_processes ${NGINX_WORKER_PROCESSES};
error_log /var/log/nginx/error.log;
pid /var/run/nginx.pid;

events {
    worker_connections ${NGINX_WORKER_CONNECTIONS};
    use epoll;
    multi_accept on;
}

http {
    client_max_body_size ${NGINX_CLIENT_MAX_BODY_SIZE};
    # ... rest of configuration
}
```

### 2. **Security Hardening**

#### **Minimal Configuration**
```nginx
# Hide Nginx version
server_tokens off;

# Disable server signature
server_signature off;

# Remove unnecessary headers
more_clear_headers 'Server';
more_clear_headers 'X-Powered-By';
```

#### **Access Control**
```nginx
# Block access to sensitive files
location ~* \.(env|log|sql|bak|backup|old)$ {
    deny all;
}

# Block access to hidden files
location ~ /\. {
    deny all;
}

# Block access to system files
location ~* /(\.htaccess|\.htpasswd|\.user\.ini)$ {
    deny all;
}
```

### 3. **Performance Optimization**

#### **Connection Optimization**
```nginx
# Optimize connections
keepalive_timeout 30;
keepalive_requests 1000;
keepalive_disable msie6;

# TCP optimization
sendfile on;
tcp_nopush on;
tcp_nodelay on;
```

#### **Caching Strategy**
```nginx
# Static files
location ~* \.(jpg|jpeg|png|gif|ico|css|js|woff|woff2|ttf|eot|svg)$ {
    expires 1y;
    add_header Cache-Control "public, immutable";
    access_log off;
}

# HTML files
location ~* \.html$ {
    expires 1h;
    add_header Cache-Control "public, must-revalidate";
}
```

### 4. **Monitoring and Alerting**

#### **Health Check Endpoint**
```php
<?php
// health.php
header('Content-Type: application/json');

$health = [
    'status' => 'healthy',
    'timestamp' => date('Y-m-d H:i:s'),
    'nginx_version' => $_SERVER['SERVER_SOFTWARE'],
    'php_version' => PHP_VERSION,
    'memory_usage' => memory_get_usage(true),
    'uptime' => shell_exec('uptime')
];

echo json_encode($health);
?>
```

#### **Log Rotation**
```bash
# /etc/logrotate.d/nginx
/var/log/nginx/*.log {
    daily
    missingok
    rotate 52
    compress
    delaycompress
    notifempty
    create 644 nginx nginx
    postrotate
        docker exec fn-nginx nginx -s reload
    endscript
}
```

### 5. **Deployment Strategies**

#### **Zero-Downtime Deployment**
```bash
#!/bin/bash
# deploy.sh

# Build new image
docker build -t fn-nginx:new ./docker/nginx

# Start new container
docker run -d --name fn-nginx-new --network fn-backend_backend -p 8080:81 fn-nginx:new

# Wait for health check
sleep 30

# Switch traffic (update load balancer)
# Reload configuration

# Stop old container
docker stop fn-nginx
docker rm fn-nginx

# Rename new container
docker rename fn-nginx-new fn-nginx
```

#### **Rollback Strategy**
```bash
#!/bin/bash
# rollback.sh

# Stop current container
docker stop fn-nginx

# Start previous version
docker run -d --name fn-nginx --network fn-backend_backend -p 81:81 fn-nginx:previous

# Reload configuration
docker exec fn-nginx nginx -s reload
```

---

## Summary

Nginx is a powerful and flexible web server that provides:

- **High Performance**: Event-driven architecture for handling thousands of connections
- **Reverse Proxy**: Efficiently routes requests to backend services
- **Load Balancing**: Distributes traffic across multiple servers
- **SSL Termination**: Handles HTTPS encryption/decryption
- **Caching**: Built-in caching for static and dynamic content
- **Security**: Comprehensive security features and access control

Our Docker setup provides:
- **Isolated Environment**: Consistent across development and production
- **Easy Configuration**: Environment-specific settings
- **Monitoring**: Health checks and logging
- **Scalability**: Easy to scale and manage

Understanding Nginx is crucial for building high-performance web applications and maintaining them in production environments.
