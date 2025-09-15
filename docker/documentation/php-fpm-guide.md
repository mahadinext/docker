# PHP-FPM Complete Guide

## Table of Contents
- [Overview](#overview)
- [What is PHP-FPM?](#what-is-php-fpm)
- [How PHP-FPM Works](#how-php-fpm-works)
- [PHP-FPM in Our Docker Setup](#php-fpm-in-our-docker-setup)
- [Configuration Deep Dive](#configuration-deep-dive)
- [Real-Life Scenarios](#real-life-scenarios)
- [Performance Optimization](#performance-optimization)
- [Troubleshooting](#troubleshooting)
- [Monitoring and Debugging](#monitoring-and-debugging)
- [Best Practices](#best-practices)

## Overview

PHP-FPM (FastCGI Process Manager) is a robust, production-ready FastCGI implementation for PHP. It's designed to handle high-traffic websites and provides better performance, process management, and resource control compared to traditional PHP execution methods.

### Why PHP-FPM?
- **Performance**: Better memory management and process pooling
- **Scalability**: Handles multiple requests efficiently
- **Stability**: Process isolation and automatic recovery
- **Security**: Better process separation and resource limits
- **Production Ready**: Used by major web servers and hosting providers

## What is PHP-FPM?

### Traditional PHP vs PHP-FPM

#### **Traditional PHP (mod_php)**
```
Web Server (Apache) → mod_php → PHP Script
```
- PHP runs as Apache module
- Shared memory space
- Less efficient for high traffic
- Harder to scale

#### **PHP-FPM (FastCGI)**
```
Web Server (Nginx) → FastCGI → PHP-FPM Pool → PHP Scripts
```
- PHP runs as separate process manager
- Isolated processes
- Better resource management
- Easy to scale horizontally

### Key Components

#### 1. **Master Process**
- Manages worker processes
- Handles configuration reloading
- Monitors worker health
- Manages process pools

#### 2. **Worker Processes**
- Execute PHP scripts
- Handle individual requests
- Isolated from each other
- Can be restarted independently

#### 3. **Pool Configuration**
- Defines process limits
- Sets resource constraints
- Configures user/group
- Manages request handling

## How PHP-FPM Works

### Request Flow

```
1. Client Request → Nginx
2. Nginx → FastCGI Protocol → PHP-FPM
3. PHP-FPM Master → Assigns to Worker
4. Worker Process → Executes PHP Script
5. Worker → Returns Response → Nginx → Client
```

### Process Management

#### **Process States**
- **Idle**: Worker waiting for requests
- **Active**: Worker processing request
- **Terminating**: Worker shutting down
- **Dead**: Worker crashed (will be restarted)

#### **Process Lifecycle**
```
1. Master starts worker processes
2. Workers wait for requests (idle)
3. Request arrives → Worker becomes active
4. Worker processes request
5. Worker returns to idle state
6. If worker dies → Master restarts it
```

### FastCGI Protocol

#### **Communication Method**
- **Unix Socket**: `/var/run/php-fpm.sock` (faster, local)
- **TCP Socket**: `127.0.0.1:9000` (network, remote)

#### **Request/Response Cycle**
```
1. Nginx sends FastCGI request
2. PHP-FPM receives and parses
3. Worker executes PHP script
4. PHP-FPM sends FastCGI response
5. Nginx processes response
```

## PHP-FPM in Our Docker Setup

### Current Configuration

```yaml
php-fpm:
  build:
    args:
      user: nv_tech
      uid: 479
    context: ./docker
    dockerfile: php-fpm/Dockerfile
  container_name: fn-php-fpm
  volumes:
    - type: volume
      source: php-fpm-socket
      target: /var/run/php-fpm
    - type: bind
      source: ./src
      target: /var/www/
      consistency: cached
  networks:
    - backend
  healthcheck:
    test: ["CMD-SHELL", "curl -f http://localhost || exit 1"]
    interval: 30s
    timeout: 10s
    retries: 5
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
                       │ (External)  │         │ /var/run/   │
                       └─────────────┘         │ php-fpm/    │
                                               └─────────────┘
```

### Volume Configuration

#### **Named Volume for Socket**
```yaml
- type: volume
  source: php-fpm-socket
  target: /var/run/php-fpm
  volume:
    nocopy: true
```

**Why named volume?**
- Socket files are runtime data
- Need specific permissions
- Better performance than bind mount
- Isolated from host filesystem

#### **Bind Mount for Source Code**
```yaml
- type: bind
  source: ./src
  target: /var/www/
  consistency: cached
```

**Why bind mount?**
- Live code editing
- IDE integration
- Git operations
- Development workflow

## Configuration Deep Dive

### PHP-FPM Pool Configuration

#### **Default Pool Settings**
```ini
; /usr/local/etc/php-fpm.d/www.conf

[www]
user = www-data
group = www-data

listen = /var/run/php-fpm/php-fpm.sock
listen.owner = www-data
listen.group = www-data
listen.mode = 0660

pm = dynamic
pm.max_children = 5
pm.start_servers = 2
pm.min_spare_servers = 1
pm.max_spare_servers = 3
pm.max_requests = 1000

; Process management
pm.process_idle_timeout = 10s
pm.max_requests = 1000

; Logging
php_admin_value[error_log] = /var/log/php-fpm.log
php_admin_flag[log_errors] = on
```

#### **Process Management Modes**

##### **Dynamic Mode (Recommended)**
```ini
pm = dynamic
pm.max_children = 50        # Maximum processes
pm.start_servers = 5        # Start with 5 processes
pm.min_spare_servers = 5    # Minimum idle processes
pm.max_spare_servers = 35   # Maximum idle processes
```

**Benefits:**
- Scales based on demand
- Memory efficient
- Good for variable traffic

##### **Static Mode**
```ini
pm = static
pm.max_children = 20        # Fixed number of processes
```

**Benefits:**
- Predictable resource usage
- No process creation overhead
- Good for consistent high traffic

##### **Ondemand Mode**
```ini
pm = ondemand
pm.max_children = 20
pm.process_idle_timeout = 10s
```

**Benefits:**
- Most memory efficient
- Processes created only when needed
- Good for low traffic

### PHP Configuration

#### **Memory and Execution Limits**
```ini
; php.ini
memory_limit = 1024M
max_execution_time = 300
max_input_time = 60
post_max_size = 128M
upload_max_filesize = 128M
```

#### **OPcache Configuration**
```ini
; opcache.ini
opcache.enable=1
opcache.memory_consumption=128
opcache.interned_strings_buffer=8
opcache.max_accelerated_files=4000
opcache.revalidate_freq=2
opcache.fast_shutdown=1
opcache.enable_cli=1
```

## Real-Life Scenarios

### Scenario 1: High-Traffic E-commerce Site

#### **Problem**
- 1000+ concurrent users
- Database-heavy operations
- Memory usage spikes
- Slow response times

#### **Solution**
```ini
; High-performance configuration
pm = dynamic
pm.max_children = 100
pm.start_servers = 20
pm.min_spare_servers = 10
pm.max_spare_servers = 80
pm.max_requests = 500

; Memory optimization
memory_limit = 512M
opcache.memory_consumption = 256
opcache.max_accelerated_files = 10000
```

#### **Monitoring**
```bash
# Check process count
docker exec fn-php-fpm ps aux | grep php-fpm | wc -l

# Monitor memory usage
docker exec fn-php-fpm free -h

# Check slow requests
docker exec fn-php-fpm tail -f /var/log/php-fpm-slow.log
```

### Scenario 2: Development Environment

#### **Problem**
- Multiple developers
- Frequent code changes
- Need live debugging
- Fast iteration cycles

#### **Solution**
```yaml
# docker-compose.yml
php-fpm:
  volumes:
    # Live code editing
    - type: bind
      source: ./src
      target: /var/www/
      consistency: cached
    
    # Xdebug for debugging
    - ./docker/php-fpm/xdebug.ini:/usr/local/etc/php/conf.d/xdebug.ini
```

#### **Development Configuration**
```ini
; Development settings
pm = dynamic
pm.max_children = 10
pm.start_servers = 2
pm.min_spare_servers = 1
pm.max_spare_servers = 5

; Debugging
xdebug.mode = debug
xdebug.start_with_request = yes
xdebug.client_host = host.docker.internal
xdebug.client_port = 9003
```

### Scenario 3: Microservices Architecture

#### **Problem**
- Multiple PHP services
- Different resource requirements
- Independent scaling
- Service isolation

#### **Solution**
```yaml
# User Service
user-service:
  build: ./docker/php-fpm
  environment:
    - SERVICE_NAME=user-service
  volumes:
    - user-code:/var/www/
  command: php-fpm -F

# Order Service
order-service:
  build: ./docker/php-fpm
  environment:
    - SERVICE_NAME=order-service
  volumes:
    - order-code:/var/www/
  command: php-fpm -F
```

#### **Service-Specific Pools**
```ini
; user-service pool
[user-service]
user = user-service
group = user-service
listen = /var/run/php-fpm/user-service.sock
pm = dynamic
pm.max_children = 20

; order-service pool
[order-service]
user = order-service
group = order-service
listen = /var/run/php-fpm/order-service.sock
pm = dynamic
pm.max_children = 30
```

### Scenario 4: Production Deployment

#### **Problem**
- Zero-downtime deployments
- Health monitoring
- Automatic recovery
- Performance optimization

#### **Solution**
```yaml
# Production configuration
php-fpm:
  restart: unless-stopped
  healthcheck:
    test: ["CMD-SHELL", "php-fpm-healthcheck"]
    interval: 30s
    timeout: 10s
    retries: 3
    start_period: 40s
  
  # Resource limits
  deploy:
    resources:
      limits:
        memory: 1G
        cpus: '0.5'
      reservations:
        memory: 512M
        cpus: '0.25'
```

#### **Production Pool Configuration**
```ini
; Production settings
pm = dynamic
pm.max_children = 50
pm.start_servers = 10
pm.min_spare_servers = 5
pm.max_spare_servers = 35
pm.max_requests = 1000

; Logging
php_admin_value[error_log] = /var/log/php-fpm-error.log
php_admin_value[log_errors] = on
php_admin_value[slowlog] = /var/log/php-fpm-slow.log
php_admin_value[request_slowlog_timeout] = 5s
```

## Performance Optimization

### 1. **Process Management Tuning**

#### **Calculate Optimal Settings**
```bash
# Calculate based on available memory
# Formula: (Available Memory - System Memory) / Memory per Process

# Example:
# Available Memory: 2GB
# System Memory: 512MB
# Memory per Process: 64MB
# Max Children: (2048 - 512) / 64 = 24 processes
```

#### **Configuration**
```ini
pm = dynamic
pm.max_children = 24
pm.start_servers = 8
pm.min_spare_servers = 4
pm.max_spare_servers = 16
pm.max_requests = 1000
```

### 2. **OPcache Optimization**

#### **Memory Settings**
```ini
opcache.enable=1
opcache.memory_consumption=256    # 256MB for OPcache
opcache.interned_strings_buffer=16
opcache.max_accelerated_files=20000
opcache.revalidate_freq=0        # Check every request
opcache.validate_timestamps=1    # Check file modifications
```

#### **Performance Settings**
```ini
opcache.fast_shutdown=1
opcache.enable_cli=1
opcache.save_comments=1
opcache.load_comments=1
```

### 3. **Memory Optimization**

#### **PHP Memory Settings**
```ini
memory_limit = 256M              # Per process limit
max_execution_time = 30          # Prevent runaway scripts
max_input_time = 60
post_max_size = 32M
upload_max_filesize = 32M
```

#### **Garbage Collection**
```ini
zend.enable_gc = On
zend.gc_probability = 1
zend.gc_divisor = 1000
```

### 4. **Socket Optimization**

#### **Unix Socket Configuration**
```ini
listen = /var/run/php-fpm/php-fpm.sock
listen.owner = www-data
listen.group = www-data
listen.mode = 0660
listen.backlog = 511
listen.allowed_clients = 127.0.0.1
```

#### **Nginx Configuration**
```nginx
upstream php-fpm {
    server unix:/var/run/php-fpm/php-fpm.sock;
    keepalive 5;
}

location ~ \.php$ {
    fastcgi_pass php-fpm;
    fastcgi_keep_conn on;
    fastcgi_index index.php;
    fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
    include fastcgi_params;
}
```

## Troubleshooting

### Common Issues

#### 1. **502 Bad Gateway Error**

**Symptoms:**
- Nginx returns 502 error
- PHP-FPM not responding
- Connection refused

**Diagnosis:**
```bash
# Check PHP-FPM status
docker exec fn-php-fpm php-fpm -t

# Check socket permissions
docker exec fn-php-fpm ls -la /var/run/php-fpm/

# Check Nginx error logs
docker logs fn-nginx
```

**Solutions:**
```bash
# Restart PHP-FPM
docker restart fn-php-fpm

# Check socket permissions
docker exec fn-php-fpm chown www-data:www-data /var/run/php-fpm/php-fpm.sock
docker exec fn-php-fpm chmod 660 /var/run/php-fpm/php-fpm.sock
```

#### 2. **Memory Exhaustion**

**Symptoms:**
- "Fatal error: Allowed memory size exhausted"
- High memory usage
- Process crashes

**Diagnosis:**
```bash
# Check memory usage
docker exec fn-php-fpm free -h

# Check process memory
docker exec fn-php-fpm ps aux --sort=-%mem

# Check PHP memory limit
docker exec fn-php-fpm php -i | grep memory_limit
```

**Solutions:**
```ini
; Increase memory limit
memory_limit = 512M

; Optimize OPcache
opcache.memory_consumption = 128

; Reduce max_children
pm.max_children = 20
```

#### 3. **Slow Performance**

**Symptoms:**
- Slow response times
- High CPU usage
- Timeout errors

**Diagnosis:**
```bash
# Check slow log
docker exec fn-php-fpm tail -f /var/log/php-fpm-slow.log

# Monitor processes
docker exec fn-php-fpm top

# Check database queries
docker exec fn-php-fpm php artisan query:log
```

**Solutions:**
```ini
; Enable slow log
slowlog = /var/log/php-fpm-slow.log
request_slowlog_timeout = 5s

; Optimize OPcache
opcache.enable = 1
opcache.revalidate_freq = 0

; Adjust process management
pm.max_children = 30
pm.max_requests = 1000
```

### Debugging Commands

#### **Process Management**
```bash
# Check PHP-FPM status
docker exec fn-php-fpm php-fpm -t

# Reload configuration
docker exec fn-php-fpm kill -USR2 1

# Check running processes
docker exec fn-php-fpm ps aux | grep php-fpm

# Monitor process count
watch "docker exec fn-php-fpm ps aux | grep php-fpm | wc -l"
```

#### **Log Analysis**
```bash
# PHP-FPM error log
docker exec fn-php-fpm tail -f /var/log/php-fpm-error.log

# Slow request log
docker exec fn-php-fpm tail -f /var/log/php-fpm-slow.log

# Nginx error log
docker logs fn-nginx

# Application logs
docker exec fn-php-fpm tail -f /var/www/storage/logs/laravel.log
```

#### **Performance Monitoring**
```bash
# Memory usage
docker exec fn-php-fpm free -h

# CPU usage
docker exec fn-php-fpm top

# Disk usage
docker exec fn-php-fpm df -h

# Network connections
docker exec fn-php-fpm netstat -tulpn
```

## Monitoring and Debugging

### Health Checks

#### **Basic Health Check**
```yaml
healthcheck:
  test: ["CMD-SHELL", "php-fpm-healthcheck"]
  interval: 30s
  timeout: 10s
  retries: 3
  start_period: 40s
```

#### **Custom Health Check Script**
```bash
#!/bin/bash
# php-fpm-healthcheck

# Check if PHP-FPM is running
if ! pgrep php-fpm > /dev/null; then
    echo "PHP-FPM is not running"
    exit 1
fi

# Check socket file
if [ ! -S /var/run/php-fpm/php-fpm.sock ]; then
    echo "Socket file not found"
    exit 1
fi

# Test PHP execution
if ! php -v > /dev/null 2>&1; then
    echo "PHP execution failed"
    exit 1
fi

echo "PHP-FPM is healthy"
exit 0
```

### Monitoring Tools

#### **Process Monitoring**
```bash
# Real-time process monitoring
docker exec fn-php-fpm htop

# Process tree
docker exec fn-php-fpm pstree -p

# Memory usage per process
docker exec fn-php-fpm ps aux --sort=-%mem | head -10
```

#### **Performance Metrics**
```bash
# Response time testing
curl -w "@curl-format.txt" -o /dev/null -s "http://localhost:81/"

# Load testing
ab -n 1000 -c 10 http://localhost:81/

# Memory profiling
docker exec fn-php-fpm php -d memory_limit=1G -d xdebug.profiler_enable=1 /var/www/script.php
```

### Log Analysis

#### **Error Log Patterns**
```bash
# Common errors
docker exec fn-php-fpm grep -i "fatal\|error\|warning" /var/log/php-fpm-error.log

# Memory errors
docker exec fn-php-fpm grep -i "memory" /var/log/php-fpm-error.log

# Timeout errors
docker exec fn-php-fpm grep -i "timeout" /var/log/php-fpm-error.log
```

#### **Slow Query Analysis**
```bash
# Slowest requests
docker exec fn-php-fpm sort -k2 -nr /var/log/php-fpm-slow.log | head -20

# Most frequent slow requests
docker exec fn-php-fpm awk '{print $2}' /var/log/php-fpm-slow.log | sort | uniq -c | sort -nr
```

## Best Practices

### 1. **Configuration Management**

#### **Environment-Specific Settings**
```yaml
# Development
php-fpm:
  environment:
    - PHP_MEMORY_LIMIT=512M
    - PHP_MAX_EXECUTION_TIME=300
    - XDEBUG_MODE=debug

# Production
php-fpm:
  environment:
    - PHP_MEMORY_LIMIT=256M
    - PHP_MAX_EXECUTION_TIME=30
    - XDEBUG_MODE=off
```

#### **Configuration Templates**
```ini
; php-fpm.conf.template
[global]
pid = /var/run/php-fpm/php-fpm.pid
error_log = /var/log/php-fpm/error.log
log_level = warning

[www]
user = ${PHP_FPM_USER}
group = ${PHP_FPM_GROUP}
listen = ${PHP_FPM_LISTEN}
pm = ${PHP_FPM_PM}
pm.max_children = ${PHP_FPM_MAX_CHILDREN}
```

### 2. **Security Hardening**

#### **Process Isolation**
```ini
; Run as non-root user
user = www-data
group = www-data

; Restrict socket access
listen.owner = www-data
listen.group = www-data
listen.mode = 0660

; Disable dangerous functions
php_admin_value[disable_functions] = exec,passthru,shell_exec,system,proc_open,popen,curl_exec,curl_multi_exec,parse_ini_file,show_source
```

#### **Resource Limits**
```ini
; Memory limits
php_admin_value[memory_limit] = 256M
php_admin_value[max_execution_time] = 30

; File upload limits
php_admin_value[upload_max_filesize] = 10M
php_admin_value[post_max_size] = 10M
php_admin_value[max_file_uploads] = 20
```

### 3. **Performance Optimization**

#### **OPcache Configuration**
```ini
; Production OPcache
opcache.enable=1
opcache.memory_consumption=256
opcache.interned_strings_buffer=16
opcache.max_accelerated_files=20000
opcache.revalidate_freq=0
opcache.validate_timestamps=0
opcache.save_comments=1
opcache.fast_shutdown=1
```

#### **Process Management**
```ini
; Optimized for production
pm = dynamic
pm.max_children = 50
pm.start_servers = 10
pm.min_spare_servers = 5
pm.max_spare_servers = 35
pm.max_requests = 1000
pm.process_idle_timeout = 10s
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
    'php_version' => PHP_VERSION,
    'memory_usage' => memory_get_usage(true),
    'memory_limit' => ini_get('memory_limit'),
    'opcache_enabled' => function_exists('opcache_get_status') ? opcache_get_status()['opcache_enabled'] : false
];

echo json_encode($health);
?>
```

#### **Log Rotation**
```bash
# /etc/logrotate.d/php-fpm
/var/log/php-fpm/*.log {
    daily
    missingok
    rotate 52
    compress
    delaycompress
    notifempty
    create 644 www-data www-data
    postrotate
        docker exec fn-php-fpm kill -USR1 1
    endscript
}
```

### 5. **Deployment Strategies**

#### **Zero-Downtime Deployment**
```bash
#!/bin/bash
# deploy.sh

# Build new image
docker build -t fn-php-fpm:new ./docker/php-fpm

# Start new container
docker run -d --name fn-php-fpm-new --network fn-backend_backend fn-php-fpm:new

# Wait for health check
sleep 30

# Switch traffic (update nginx upstream)
# Reload nginx configuration

# Stop old container
docker stop fn-php-fpm
docker rm fn-php-fpm

# Rename new container
docker rename fn-php-fpm-new fn-php-fpm
```

#### **Rollback Strategy**
```bash
#!/bin/bash
# rollback.sh

# Stop current container
docker stop fn-php-fpm

# Start previous version
docker run -d --name fn-php-fpm --network fn-backend_backend fn-php-fpm:previous

# Reload nginx
docker exec fn-nginx nginx -s reload
```

---

## Summary

PHP-FPM is a powerful and flexible FastCGI implementation that provides:

- **High Performance**: Efficient process management and resource utilization
- **Scalability**: Easy horizontal and vertical scaling
- **Reliability**: Process isolation and automatic recovery
- **Flexibility**: Configurable for different environments and use cases
- **Production Ready**: Used by major websites and hosting providers

Our Docker setup provides:
- **Isolated Environment**: Consistent across development and production
- **Easy Configuration**: Environment-specific settings
- **Monitoring**: Health checks and logging
- **Scalability**: Easy to scale and manage

Understanding PHP-FPM is crucial for building high-performance PHP applications and maintaining them in production environments.
