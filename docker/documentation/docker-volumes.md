# Docker Volumes Documentation

## Table of Contents
- [Overview](#overview)
- [Volume Types](#volume-types)
- [Named Volumes](#named-volumes)
- [External Named Volumes](#external-named-volumes)
- [Named Volumes with Drivers](#named-volumes-with-drivers)
- [Bind Mounts](#bind-mounts)
- [Volume Configuration in Our Project](#volume-configuration-in-our-project)
- [Best Practices](#best-practices)
- [Common Use Cases](#common-use-cases)
- [Troubleshooting](#troubleshooting)
- [Commands Reference](#commands-reference)

## Overview

Docker volumes are the preferred way to persist data in Docker containers. They provide a way to store data outside the container's filesystem, ensuring data persistence even when containers are stopped, removed, or recreated.

### Why Use Volumes?
- **Data Persistence**: Data survives container restarts and removals
- **Performance**: Better performance than bind mounts on most systems
- **Portability**: Easy to backup, restore, and migrate
- **Security**: Docker manages permissions and access control

## Volume Types

Docker supports two main types of volumes:

1. **Named Volumes** - Docker-managed storage
2. **Bind Mounts** - Direct host filesystem mapping

## Named Volumes

### What are Named Volumes?

Named volumes are Docker-managed storage spaces that exist independently of containers. They are created and managed by Docker, providing optimized performance and data persistence.

### Characteristics
- ✅ **Docker-managed**: Created and maintained by Docker
- ✅ **Persistent**: Data survives container restarts
- ✅ **Optimized**: Better performance than bind mounts
- ✅ **Isolated**: Not directly accessible from host filesystem
- ✅ **Portable**: Easy to backup and restore

### Configuration in docker-compose.yml

```yaml
# Volume definition
volumes:
  mysql-data:           # Basic named volume
  php-fpm-socket:       # Basic named volume
  redis-data:           # Basic named volume

# Usage in services
services:
  mysql:
    image: mysql:8.0
    volumes:
      - mysql-data:/var/lib/mysql
      
  php-fpm:
    build: ./docker/php-fpm
    volumes:
      - type: volume
        source: php-fpm-socket
        target: /var/run/php-fpm
      
  redis:
    image: redis:alpine
    volumes:
      - redis-data:/data
```

### Advanced Named Volume Configuration

```yaml
volumes:
  # Basic named volume
  mysql-data:
  
  # External named volume (must exist before starting)
  external-data:
    external: true
    name: my-existing-volume
    
  # Named volume with custom driver
  custom-storage:
    driver: local
    driver_opts:
      type: none
      o: bind
      device: /path/to/host/directory
```

## External Named Volumes

### What are External Named Volumes?

External named volumes are volumes that **already exist** outside of your Docker Compose project. They are not created by Docker Compose but are referenced and used by it.

### Characteristics
- ✅ **Pre-existing**: Volume must exist before starting services
- ✅ **Shared**: Can be used across multiple projects
- ✅ **Persistent**: Data survives project removal
- ✅ **Independent**: Not managed by Docker Compose lifecycle
- ✅ **Portable**: Can be moved between environments

### Configuration

```yaml
volumes:
  # External volume reference
  shared-database:
    external: true
    name: company-mysql-data  # Must match existing volume name
    
  # External volume with different name
  app-cache:
    external: true
    name: production-redis-cache
```

### Benefits of External Named Volumes

#### 1. **Cross-Project Data Sharing**
```yaml
# Project A (Web App)
volumes:
  shared-db:
    external: true
    name: company-database

# Project B (Analytics)
volumes:
  shared-db:
    external: true
    name: company-database  # Same volume, different project
```

#### 2. **Data Persistence Across Projects**
```bash
# Create volume once
docker volume create company-database

# Use in multiple projects
# Project 1: Web application
# Project 2: Analytics dashboard
# Project 3: Reporting system
# All share the same database volume
```

#### 3. **Environment Migration**
```bash
# Development environment
docker volume create dev-mysql-data

# Production environment
docker volume create prod-mysql-data

# Easy migration between environments
```

#### 4. **Backup and Recovery**
```bash
# Backup external volume
docker run --rm -v company-database:/data -v $(pwd):/backup alpine tar czf /backup/db-backup.tar.gz -C /data .

# Restore to new environment
docker volume create new-company-database
docker run --rm -v new-company-database:/data -v $(pwd):/backup alpine tar xzf /backup/db-backup.tar.gz -C /data
```

### Real-World Use Cases

#### 1. **Multi-Service Architecture**
```yaml
# Web Service
version: '3.8'
services:
  web:
    volumes:
      - shared-db:/var/lib/mysql
volumes:
  shared-db:
    external: true
    name: company-database

# Analytics Service
version: '3.8'
services:
  analytics:
    volumes:
      - shared-db:/var/lib/mysql  # Same database
volumes:
  shared-db:
    external: true
    name: company-database
```

#### 2. **Development to Production Pipeline**
```yaml
# Development
volumes:
  app-data:
    external: true
    name: dev-app-data

# Staging
volumes:
  app-data:
    external: true
    name: staging-app-data

# Production
volumes:
  app-data:
    external: true
    name: prod-app-data
```

## Named Volumes with Drivers

### What are Volume Drivers?

Volume drivers are **plugins** that extend Docker's volume functionality. They determine how and where data is stored, providing different storage backends and features.

### Default Driver: `local`

The `local` driver is Docker's default volume driver that stores data on the host filesystem.

### Available Drivers

#### 1. **Local Driver (Default)**
```yaml
volumes:
  mysql-data:
    driver: local
    driver_opts:
      type: none
      o: bind
      device: /custom/path/mysql
```

#### 2. **NFS Driver**
```yaml
volumes:
  shared-storage:
    driver: local
    driver_opts:
      type: nfs
      o: addr=192.168.1.100,rw
      device: ":/path/to/nfs/share"
```

#### 3. **CIFS/SMB Driver**
```yaml
volumes:
  windows-share:
    driver: local
    driver_opts:
      type: cifs
      o: username=user,password=pass,uid=1000,gid=1000
      device: "//192.168.1.100/shared"
```

#### 4. **TmpFS Driver (Memory)**
```yaml
volumes:
  temp-cache:
    driver: local
    driver_opts:
      type: tmpfs
      device: tmpfs
      o: size=1g,uid=1000,gid=1000
```

### How Drivers Work

#### 1. **Driver Selection Process**
```yaml
volumes:
  my-volume:
    driver: local  # Docker uses this driver
    driver_opts:   # Options passed to the driver
      type: none
      o: bind
      device: /host/path
```

**What happens:**
1. Docker identifies the driver (`local`)
2. Passes `driver_opts` to the driver
3. Driver creates/manages the storage
4. Volume is mounted to container

#### 2. **Driver Options Processing**
```yaml
driver_opts:
  type: none        # Storage type
  o: bind          # Mount options
  device: /path     # Source device/path
```

**Driver interprets:**
- `type: none` → Use bind mount
- `o: bind` → Bind mount options
- `device: /path` → Source directory

### Benefits of Custom Drivers

#### 1. **Performance Optimization**
```yaml
# High-performance local storage
volumes:
  fast-storage:
    driver: local
    driver_opts:
      type: none
      o: bind,noatime
      device: /ssd/mysql-data  # SSD storage
```

#### 2. **Network Storage Integration**
```yaml
# NFS for shared storage
volumes:
  shared-data:
    driver: local
    driver_opts:
      type: nfs
      o: addr=192.168.1.100,rw,soft
      device: ":/shared/mysql"
```

#### 3. **Memory-Based Storage**
```yaml
# Temporary cache in memory
volumes:
  temp-cache:
    driver: local
    driver_opts:
      type: tmpfs
      device: tmpfs
      o: size=2g,uid=1000
```

#### 4. **Encrypted Storage**
```yaml
# Encrypted volume
volumes:
  secure-data:
    driver: local
    driver_opts:
      type: none
      o: bind,encryption
      device: /encrypted/mysql
```

### Real-World Driver Examples

#### 1. **Development Environment with Custom Paths**
```yaml
volumes:
  mysql-data:
    driver: local
    driver_opts:
      type: none
      o: bind
      device: /Users/developer/docker-data/mysql
      
  redis-data:
    driver: local
    driver_opts:
      type: none
      o: bind
      device: /Users/developer/docker-data/redis
```

#### 2. **Production with NFS Storage**
```yaml
volumes:
  mysql-data:
    driver: local
    driver_opts:
      type: nfs
      o: addr=10.0.0.100,rw,soft,timeo=600
      device: ":/data/mysql"
      
  app-logs:
    driver: local
    driver_opts:
      type: nfs
      o: addr=10.0.0.100,rw,soft
      device: ":/logs/app"
```

#### 3. **High-Performance SSD Storage**
```yaml
volumes:
  database-ssd:
    driver: local
    driver_opts:
      type: none
      o: bind,noatime,nodiratime
      device: /mnt/ssd/mysql
      
  cache-ssd:
    driver: local
    driver_opts:
      type: none
      o: bind,noatime
      device: /mnt/ssd/redis
```

### Driver Options Reference

#### Local Driver Options
```yaml
driver_opts:
  type: none          # Bind mount
  type: tmpfs         # Memory filesystem
  type: nfs           # NFS mount
  type: cifs          # SMB/CIFS mount
  
  # Bind mount options
  o: bind,noatime     # Mount options
  device: /host/path  # Source path
  
  # NFS options
  o: addr=ip,rw,soft  # NFS options
  device: ":/nfs/path" # NFS path
  
  # TmpFS options
  o: size=1g,uid=1000 # Memory size and ownership
  device: tmpfs       # TmpFS device
```

### Best Practices for Drivers

#### 1. **Choose the Right Driver**
```yaml
# For local development
driver: local
driver_opts:
  type: none
  device: /local/path

# For shared storage
driver: local
driver_opts:
  type: nfs
  device: ":/shared/path"

# For temporary data
driver: local
driver_opts:
  type: tmpfs
  device: tmpfs
```

#### 2. **Performance Considerations**
```yaml
# High performance
driver_opts:
  o: bind,noatime,nodiratime

# Network storage
driver_opts:
  o: addr=ip,rw,soft,timeo=600
```

#### 3. **Security Considerations**
```yaml
# Secure permissions
driver_opts:
  o: bind,uid=1000,gid=1000,umask=077

# Encrypted storage
driver_opts:
  o: bind,encryption
```

### Troubleshooting Driver Issues

#### 1. **Driver Not Found**
```bash
ERROR: error while mounting volume: volume driver not found
```

**Solution**: Install the required driver plugin
```bash
# For NFS
docker plugin install --grant-all-permissions vieux/sshfs

# For CIFS
docker plugin install --grant-all-permissions vieux/cifs
```

#### 2. **Permission Denied**
```bash
ERROR: permission denied while mounting volume
```

**Solution**: Check permissions and ownership
```yaml
driver_opts:
  o: bind,uid=1000,gid=1000
```

#### 3. **Network Storage Unavailable**
```bash
ERROR: NFS mount failed
```

**Solution**: Verify network connectivity and NFS server
```bash
# Test NFS connection
showmount -e 192.168.1.100
```

## Bind Mounts

### What are Bind Mounts?

Bind mounts map a specific directory or file from the host filesystem directly into a container. They provide direct access to host files and directories.

### Characteristics
- ✅ **Direct mapping**: Host directory → Container directory
- ✅ **Real-time sync**: Changes appear immediately
- ✅ **Host access**: Files accessible from host filesystem
- ✅ **IDE integration**: Works with development tools
- ❌ **Performance**: Slower than named volumes on some systems
- ❌ **Platform differences**: Behavior varies between OS

### Configuration in docker-compose.yml

```yaml
services:
  php-fpm:
    build: ./docker/php-fpm
    volumes:
      # Basic bind mount
      - ./src:/var/www/
      
      # Bind mount with options
      - type: bind
        source: ./src
        target: /var/www/
        consistency: cached
        
      # Read-only bind mount
      - ./config:/app/config:ro
      
      # Single file bind mount
      - ./config/app.php:/var/www/config/app.php
```

### Bind Mount Options

```yaml
volumes:
  - type: bind
    source: ./src                    # Host path
    target: /var/www/                # Container path
    consistency: cached              # Performance optimization
    read_only: false                 # Read/write access
    bind:
      create_host_path: true         # Create host path if missing
      propagation: rshared           # Mount propagation
```

## Volume Configuration in Our Project

### Current Setup

Our project uses a combination of both volume types for optimal development experience:

```yaml
# docker-compose.yml
services:
  php-fpm:
    volumes:
      # Named volume for PHP-FPM socket
      - type: volume
        source: php-fpm-socket
        target: /var/run/php-fpm
        volume:
          nocopy: true
      
      # Bind mount for source code
      - type: bind
        source: ./src
        target: /var/www/
        consistency: cached

  mysql:
    volumes:
      # Named volume for database data
      - mysql-data:/var/lib/mysql

volumes:
  php-fpm-socket:    # PHP-FPM communication socket
  mysql-data:        # MySQL database files
```

### Why This Configuration?

#### Named Volumes for:
- **Database data** (`mysql-data`): Requires persistence and performance
- **Socket files** (`php-fpm-socket`): Runtime communication files
- **Cache data**: Redis, application cache
- **Log files**: Application logs that need persistence

#### Bind Mounts for:
- **Source code** (`./src`): Development files that need live editing
- **Configuration files**: Environment-specific configs
- **Static assets**: Images, CSS, JS files
- **Development tools**: IDE integration, Git operations

## Best Practices

### 1. Choose the Right Volume Type

| **Use Case** | **Volume Type** | **Reason** |
|--------------|-----------------|------------|
| Source code | Bind mount | Live editing, IDE integration |
| Database data | Named volume | Performance, persistence |
| Configuration | Bind mount | Easy editing, version control |
| Cache/sessions | Named volume | Performance, cleanup |
| Logs | Named volume | Persistence, rotation |
| Socket files | Named volume | Runtime data, permissions |

### 2. Volume Naming Conventions

```yaml
volumes:
  # Good naming
  mysql-data:           # Clear purpose
  php-fpm-socket:       # Service-specific
  redis-cache:          # Descriptive
  app-logs:             # Clear purpose
  
  # Avoid
  volume1:              # Unclear
  data:                 # Too generic
  temp:                 # Misleading
```

### 3. Performance Optimization

```yaml
# For development (macOS/Windows)
volumes:
  - type: bind
    source: ./src
    target: /var/www/
    consistency: cached    # Better performance

# For production
volumes:
  - type: bind
    source: /host/app
    target: /var/www/
    consistency: delegated  # Better consistency
```

### 4. Security Considerations

```yaml
# Read-only bind mounts for sensitive files
volumes:
  - ./config/secrets:/app/config:ro

# Proper permissions
volumes:
  - type: bind
    source: ./src
    target: /var/www/
    bind:
      create_host_path: true
      propagation: rshared
```

## Common Use Cases

### 1. Development Environment

```yaml
services:
  php-fpm:
    volumes:
      # Source code for live editing
      - ./src:/var/www/
      
      # Configuration files
      - ./docker/php-fpm/php.ini:/usr/local/etc/php/php.ini
      
      # Logs for debugging
      - app-logs:/var/log/app
      
  mysql:
    volumes:
      # Database persistence
      - mysql-data:/var/lib/mysql
      
      # Initial database setup
      - ./docker/mysql/initdb:/docker-entrypoint-initdb.d:ro

volumes:
  mysql-data:
  app-logs:
```

### 2. Production Environment

```yaml
services:
  php-fpm:
    volumes:
      # Application code (read-only in production)
      - ./src:/var/www/:ro
      
      # Logs
      - app-logs:/var/log/app
      
      # Cache
      - app-cache:/var/cache/app
      
  nginx:
    volumes:
      # Static assets
      - ./public:/var/www/public:ro
      
      # Nginx configuration
      - ./docker/nginx/nginx.conf:/etc/nginx/nginx.conf:ro

volumes:
  app-logs:
  app-cache:
```

### 3. Testing Environment

```yaml
services:
  php-fpm:
    volumes:
      # Test code
      - ./tests:/var/www/tests
      
      # Test database
      - test-db:/var/lib/mysql
      
      # Test logs
      - test-logs:/var/log/app

volumes:
  test-db:
  test-logs:
```

## Troubleshooting

### Common Issues

#### 1. Volume Not Found Error

```bash
ERROR: Volume php-fpm-socket declared as external, but could not be found
```

**Solution**: Define the volume in the `volumes:` section:

```yaml
volumes:
  php-fpm-socket:  # Add this line

services:
  php-fpm:
    volumes:
      - php-fpm-socket:/var/run/php-fpm
```

#### 2. Permission Denied

```bash
Permission denied: can't create directory '/var/run/php-fpm'
```

**Solution**: Use named volumes for system directories:

```yaml
volumes:
  - php-fpm-socket:/var/run/php-fpm  # Instead of bind mount
```

#### 3. Performance Issues

```bash
# Slow file operations on macOS/Windows
```

**Solution**: Use `consistency: cached` for bind mounts:

```yaml
volumes:
  - type: bind
    source: ./src
    target: /var/www/
    consistency: cached
```

#### 4. Data Not Persisting

```bash
# Data lost after container restart
```

**Solution**: Use named volumes for data that needs persistence:

```yaml
volumes:
  - mysql-data:/var/lib/mysql  # Data persists
```

### Debugging Commands

```bash
# List all volumes
docker volume ls

# Inspect a specific volume
docker volume inspect fn-backend_mysql-data

# See volume usage
docker system df -v

# Check volume contents
docker run --rm -v fn-backend_mysql-data:/data alpine ls -la /data

# Remove unused volumes
docker volume prune
```

## Commands Reference

### Volume Management

```bash
# List volumes
docker volume ls

# Create volume
docker volume create my-volume

# Inspect volume
docker volume inspect my-volume

# Remove volume
docker volume rm my-volume

# Remove all unused volumes
docker volume prune
```

### Docker Compose Volume Commands

```bash
# Start services with volumes
docker-compose up -d

# Stop services (volumes persist)
docker-compose down

# Stop services and remove volumes
docker-compose down -v

# Recreate volumes
docker-compose up -d --force-recreate

# Scale services with volumes
docker-compose up -d --scale php-fpm=3
```

### Volume Backup and Restore

```bash
# Backup volume
docker run --rm -v fn-backend_mysql-data:/data -v $(pwd):/backup alpine tar czf /backup/mysql-backup.tar.gz -C /data .

# Restore volume
docker run --rm -v fn-backend_mysql-data:/data -v $(pwd):/backup alpine tar xzf /backup/mysql-backup.tar.gz -C /data
```

### Volume Inspection

```bash
# See what's in a volume
docker run --rm -v fn-backend_mysql-data:/data alpine ls -la /data

# Check volume size
docker system df -v

# Monitor volume usage
docker stats --no-stream
```

## Examples

### Complete Development Setup

```yaml
version: '3.8'

services:
  php-fpm:
    build: ./docker/php-fpm
    volumes:
      # Source code (bind mount for development)
      - type: bind
        source: ./src
        target: /var/www/
        consistency: cached
      
      # PHP-FPM socket (named volume)
      - type: volume
        source: php-fpm-socket
        target: /var/run/php-fpm
        volume:
          nocopy: true
      
      # Logs (named volume)
      - app-logs:/var/log/app
      
    networks:
      - backend

  nginx:
    build: ./docker/nginx
    ports:
      - "81:81"
    volumes:
      # Source code (bind mount)
      - ./src:/var/www/
      
      # Nginx config (bind mount)
      - ./docker/nginx/conf.d:/etc/nginx/conf.d:ro
      
    depends_on:
      - php-fpm
    networks:
      - backend

  mysql:
    image: mysql:8.0
    environment:
      MYSQL_ROOT_PASSWORD: rootpassword
      MYSQL_DATABASE: fn_evaluation2
      MYSQL_USER: user
      MYSQL_PASSWORD: password
    volumes:
      # Database data (named volume)
      - mysql-data:/var/lib/mysql
      
      # Initial database setup (bind mount)
      - ./docker/mysql/initdb:/docker-entrypoint-initdb.d:ro
      
    ports:
      - "3306:3306"
    networks:
      - backend

  redis:
    image: redis:alpine
    volumes:
      # Redis data (named volume)
      - redis-data:/data
      
    ports:
      - "6379:6379"
    networks:
      - backend

volumes:
  php-fpm-socket:    # PHP-FPM communication socket
  mysql-data:        # MySQL database files
  redis-data:        # Redis cache and session data
  app-logs:          # Application log files

networks:
  backend:
    driver: bridge
```

This configuration provides:
- **Development-friendly**: Live code editing with bind mounts
- **Data persistence**: Named volumes for important data
- **Performance**: Optimized volume configuration
- **Flexibility**: Easy to modify and extend

---

## Summary

Understanding Docker volumes is crucial for effective containerized development and deployment. Our project uses a balanced approach:

- **Named volumes** for data that needs persistence and performance
- **Bind mounts** for development files that need live editing
- **Proper configuration** for optimal performance and security

This setup ensures a smooth development experience while maintaining data integrity and performance.
