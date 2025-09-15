# Application Flow Diagrams: PHP-FPM, Nginx, MySQL & Redis

## Table of Contents
- [Overview](#overview)
- [Basic Request Flow](#basic-request-flow)
- [Static File Serving](#static-file-serving)
- [Dynamic PHP Processing](#dynamic-php-processing)
- [Database Operations](#database-operations)
- [Caching Scenarios](#caching-scenarios)
- [Error Handling Flows](#error-handling-flows)
- [Performance Optimization Flows](#performance-optimization-flows)
- [Security Scenarios](#security-scenarios)
- [Real-World Application Flows](#real-world-application-flows)

## Overview

This document provides comprehensive flow diagrams showing how PHP-FPM, Nginx, MySQL, and Redis work together in various scenarios within our Docker environment.

### Components Overview
- **Nginx**: Web server, reverse proxy, load balancer
- **PHP-FPM**: FastCGI Process Manager for PHP execution
- **MySQL**: Relational database for persistent data
- **Redis**: In-memory cache and session store

## Basic Request Flow

### 1. Simple HTTP Request

```
┌─────────────┐    HTTP Request     ┌─────────────┐
│   Client    │ ──────────────────▶ │   Nginx     │
│  (Browser)  │                     │  (Port 81)  │
└─────────────┘                     └─────────────┘
                                             │
                                             │ 1. Parse Request
                                             ▼
                                    ┌─────────────┐
                                    │   Nginx     │
                                    │  Processing │
                                    └─────────────┘
                                             │
                                             │ 2. Route to PHP
                                             ▼
                                    ┌─────────────┐
                                    │   PHP-FPM   │
                                    │  (Port 9000)│
                                    └─────────────┘
                                             │
                                             │ 3. Execute PHP
                                             ▼
                                    ┌─────────────┐
                                    │   PHP       │
                                    │  Execution  │
                                    └─────────────┘
                                             │
                                             │ 4. Return Response
                                             ▼
┌─────────────┐    HTTP Response    ┌─────────────┐
│   Client    │ ◀────────────────── │   Nginx     │
│  (Browser)  │                     │  (Port 81)  │
└─────────────┘                     └─────────────┘
```

### 2. Request Processing Steps

```
Step 1: Client Request
┌─────────────┐
│   Browser   │ ── HTTP GET /index.php ──▶
└─────────────┘

Step 2: Nginx Receives Request
┌─────────────┐
│   Nginx     │
│ - Parse URL │
│ - Check file│
│ - Route to  │
│   PHP-FPM   │
└─────────────┘

Step 3: PHP-FPM Processing
┌─────────────┐
│   PHP-FPM   │
│ - Receive   │
│   request   │
│ - Execute   │
│   PHP code  │
│ - Return    │
│   response  │
└─────────────┘

Step 4: Response to Client
┌─────────────┐
│   Browser   │ ◀── HTML Response ───
└─────────────┘
```

## Static File Serving

### 1. CSS/JS/Image Request Flow

```
┌─────────────┐    GET /css/style.css    ┌─────────────┐
│   Client    │ ──────────────────────▶ │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
                                                 │
                                                 │ 1. Check if file exists
                                                 ▼
                                        ┌─────────────┐
                                        │   Nginx     │
                                        │ File Check  │
                                        └─────────────┘
                                                 │
                                                 │ 2. File found
                                                 ▼
                                        ┌─────────────┐
                                        │   Nginx     │
                                        │ Serve File  │
                                        │ (No PHP)    │
                                        └─────────────┘
                                                 │
                                                 │ 3. Return file content
                                                 ▼
┌─────────────┐    CSS Content         ┌─────────────┐
│   Client    │ ◀────────────────────── │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
```

### 2. Static File Caching Flow

```
┌─────────────┐    GET /img/logo.png    ┌─────────────┐
│   Client    │ ──────────────────────▶ │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
                                                 │
                                                 │ 1. Check cache headers
                                                 ▼
                                        ┌─────────────┐
                                        │   Nginx     │
                                        │ Cache Check │
                                        └─────────────┘
                                                 │
                                                 │ 2. File cached?
                                                 ▼
                                        ┌─────────────┐
                                        │   Nginx     │
                                        │ Return 304  │
                                        │ Not Modified│
                                        └─────────────┘
                                                 │
                                                 │ 3. Return cached version
                                                 ▼
┌─────────────┐    304 Not Modified    ┌─────────────┐
│   Client    │ ◀────────────────────── │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
```

## Dynamic PHP Processing

### 1. PHP Page Request Flow

```
┌─────────────┐    GET /dashboard.php   ┌─────────────┐
│   Client    │ ──────────────────────▶ │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
                                                 │
                                                 │ 1. Route to PHP-FPM
                                                 ▼
                                        ┌─────────────┐
                                        │   Nginx     │
                                        │ FastCGI     │
                                        │ Pass        │
                                        └─────────────┘
                                                 │
                                                 │ 2. Send to PHP-FPM
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP-FPM   │
                                        │  (Port 9000)│
                                        └─────────────┘
                                                 │
                                                 │ 3. Execute PHP
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP       │
                                        │ Execution   │
                                        │ Engine      │
                                        └─────────────┘
                                                 │
                                                 │ 4. Return HTML
                                                 ▼
┌─────────────┐    HTML Response       ┌─────────────┐
│   Client    │ ◀────────────────────── │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
```

### 2. PHP-FPM Process Management

```
┌─────────────┐
│   Nginx     │
│  Request    │
└─────────────┘
         │
         │ 1. FastCGI Request
         ▼
┌─────────────┐
│   PHP-FPM   │
│   Master    │
│  Process    │
└─────────────┘
         │
         │ 2. Distribute to Worker
         ▼
┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│   Worker 1  │    │   Worker 2  │    │   Worker 3  │
│   (Idle)    │    │ (Processing)│    │   (Idle)    │
└─────────────┘    └─────────────┘    └─────────────┘
         │
         │ 3. Process Request
         ▼
┌─────────────┐
│   PHP       │
│ Execution   │
└─────────────┘
         │
         │ 4. Return Response
         ▼
┌─────────────┐
│   Nginx     │
│  Response   │
└─────────────┘
```

## Database Operations

### 1. Simple Database Query Flow

```
┌─────────────┐    GET /users.php      ┌─────────────┐
│   Client    │ ──────────────────────▶ │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
                                                 │
                                                 │ 1. Route to PHP-FPM
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP-FPM   │
                                        │  (Port 9000)│
                                        └─────────────┘
                                                 │
                                                 │ 2. Execute PHP
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP       │
                                        │ Code        │
                                        └─────────────┘
                                                 │
                                                 │ 3. Database Query
                                                 ▼
                                        ┌─────────────┐
                                        │   MySQL     │
                                        │  (Port 3306)│
                                        └─────────────┘
                                                 │
                                                 │ 4. Return Data
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP       │
                                        │ Process     │
                                        │ Data        │
                                        └─────────────┘
                                                 │
                                                 │ 5. Generate HTML
                                                 ▼
┌─────────────┐    HTML with Data      ┌─────────────┐
│   Client    │ ◀────────────────────── │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
```

### 2. Complex Database Transaction Flow

```
┌─────────────┐    POST /order.php     ┌─────────────┐
│   Client    │ ──────────────────────▶ │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
                                                 │
                                                 │ 1. Route to PHP-FPM
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP-FPM   │
                                        │  (Port 9000)│
                                        └─────────────┘
                                                 │
                                                 │ 2. Start Transaction
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP       │
                                        │ Transaction │
                                        │ Start       │
                                        └─────────────┘
                                                 │
                                                 │ 3. Multiple Queries
                                                 ▼
                                        ┌─────────────┐
                                        │   MySQL     │
                                        │  (Port 3306)│
                                        │ Transaction │
                                        └─────────────┘
                                                 │
                                                 │ 4. Commit/Rollback
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP       │
                                        │ Transaction │
                                        │ Complete    │
                                        └─────────────┘
                                                 │
                                                 │ 5. Return Response
                                                 ▼
┌─────────────┐    Success/Error       ┌─────────────┐
│   Client    │ ◀────────────────────── │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
```

## Caching Scenarios

### 1. Redis Cache Hit Flow

```
┌─────────────┐    GET /products.php   ┌─────────────┐
│   Client    │ ──────────────────────▶ │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
                                                 │
                                                 │ 1. Route to PHP-FPM
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP-FPM   │
                                        │  (Port 9000)│
                                        └─────────────┘
                                                 │
                                                 │ 2. Check Redis Cache
                                                 ▼
                                        ┌─────────────┐
                                        │   Redis     │
                                        │  (Port 6379)│
                                        │ Cache Hit!  │
                                        └─────────────┘
                                                 │
                                                 │ 3. Return Cached Data
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP       │
                                        │ Process     │
                                        │ Cached Data │
                                        └─────────────┘
                                                 │
                                                 │ 4. Return Response
                                                 ▼
┌─────────────┐    Fast Response       ┌─────────────┐
│   Client    │ ◀────────────────────── │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
```

### 2. Redis Cache Miss Flow

```
┌─────────────┐    GET /products.php   ┌─────────────┐
│   Client    │ ──────────────────────▶ │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
                                                 │
                                                 │ 1. Route to PHP-FPM
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP-FPM   │
                                        │  (Port 9000)│
                                        └─────────────┘
                                                 │
                                                 │ 2. Check Redis Cache
                                                 ▼
                                        ┌─────────────┐
                                        │   Redis     │
                                        │  (Port 6379)│
                                        │ Cache Miss! │
                                        └─────────────┘
                                                 │
                                                 │ 3. Query Database
                                                 ▼
                                        ┌─────────────┐
                                        │   MySQL     │
                                        │  (Port 3306)│
                                        └─────────────┘
                                                 │
                                                 │ 4. Return Data
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP       │
                                        │ Process     │
                                        │ Data        │
                                        └─────────────┘
                                                 │
                                                 │ 5. Store in Cache
                                                 ▼
                                        ┌─────────────┐
                                        │   Redis     │
                                        │  (Port 6379)│
                                        │ Store Data  │
                                        └─────────────┘
                                                 │
                                                 │ 6. Return Response
                                                 ▼
┌─────────────┐    Response            ┌─────────────┐
│   Client    │ ◀────────────────────── │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
```

### 3. Session Management Flow

```
┌─────────────┐    POST /login.php     ┌─────────────┐
│   Client    │ ──────────────────────▶ │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
                                                 │
                                                 │ 1. Route to PHP-FPM
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP-FPM   │
                                        │  (Port 9000)│
                                        └─────────────┘
                                                 │
                                                 │ 2. Validate Credentials
                                                 ▼
                                        ┌─────────────┐
                                        │   MySQL     │
                                        │  (Port 3306)│
                                        └─────────────┘
                                                 │
                                                 │ 3. Create Session
                                                 ▼
                                        ┌─────────────┐
                                        │   Redis     │
                                        │  (Port 6379)│
                                        │ Store       │
                                        │ Session     │
                                        └─────────────┘
                                                 │
                                                 │ 4. Return Response
                                                 ▼
┌─────────────┐    Set Cookie          ┌─────────────┐
│   Client    │ ◀────────────────────── │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
```

## Error Handling Flows

### 1. PHP Error Flow

```
┌─────────────┐    GET /error.php      ┌─────────────┐
│   Client    │ ──────────────────────▶ │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
                                                 │
                                                 │ 1. Route to PHP-FPM
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP-FPM   │
                                        │  (Port 9000)│
                                        └─────────────┘
                                                 │
                                                 │ 2. PHP Error Occurs
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP       │
                                        │ Error       │
                                        │ Handler     │
                                        └─────────────┘
                                                 │
                                                 │ 3. Log Error
                                                 ▼
                                        ┌─────────────┐
                                        │   Log       │
                                        │ File        │
                                        └─────────────┘
                                                 │
                                                 │ 4. Return Error Page
                                                 ▼
┌─────────────┐    500 Error Page     ┌─────────────┐
│   Client    │ ◀────────────────────── │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
```

### 2. Database Connection Error Flow

```
┌─────────────┐    GET /data.php       ┌─────────────┐
│   Client    │ ──────────────────────▶ │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
                                                 │
                                                 │ 1. Route to PHP-FPM
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP-FPM   │
                                        │  (Port 9000)│
                                        └─────────────┘
                                                 │
                                                 │ 2. Try Database Connection
                                                 ▼
                                        ┌─────────────┐
                                        │   MySQL     │
                                        │  (Port 3306)│
                                        │ Connection  │
                                        │ Failed!     │
                                        └─────────────┘
                                                 │
                                                 │ 3. Handle Error
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP       │
                                        │ Error       │
                                        │ Handler     │
                                        └─────────────┘
                                                 │
                                                 │ 4. Return Error Response
                                                 ▼
┌─────────────┐    Database Error      ┌─────────────┐
│   Client    │ ◀────────────────────── │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
```

### 3. Nginx Error Handling Flow

```
┌─────────────┐    GET /missing.php    ┌─────────────┐
│   Client    │ ──────────────────────▶ │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
                                                 │
                                                 │ 1. Check File Exists
                                                 ▼
                                        ┌─────────────┐
                                        │   Nginx     │
                                        │ File Check  │
                                        └─────────────┘
                                                 │
                                                 │ 2. File Not Found
                                                 ▼
                                        ┌─────────────┐
                                        │   Nginx     │
                                        │ 404 Handler │
                                        └─────────────┘
                                                 │
                                                 │ 3. Return 404 Page
                                                 ▼
┌─────────────┐    404 Not Found       ┌─────────────┐
│   Client    │ ◀────────────────────── │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
```

## Performance Optimization Flows

### 1. OPcache Optimization Flow

```
┌─────────────┐    GET /page.php       ┌─────────────┐
│   Client    │ ──────────────────────▶ │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
                                                 │
                                                 │ 1. Route to PHP-FPM
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP-FPM   │
                                        │  (Port 9000)│
                                        └─────────────┘
                                                 │
                                                 │ 2. Check OPcache
                                                 ▼
                                        ┌─────────────┐
                                        │   OPcache   │
                                        │ Bytecode    │
                                        │ Cache       │
                                        └─────────────┘
                                                 │
                                                 │ 3. Execute Cached Code
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP       │
                                        │ Fast        │
                                        │ Execution   │
                                        └─────────────┘
                                                 │
                                                 │ 4. Return Response
                                                 ▼
┌─────────────┐    Fast Response       ┌─────────────┐
│   Client    │ ◀────────────────────── │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
```

### 2. Gzip Compression Flow

```
┌─────────────┐    GET /large-page.php ┌─────────────┐
│   Client    │ ──────────────────────▶ │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
                                                 │
                                                 │ 1. Route to PHP-FPM
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP-FPM   │
                                        │  (Port 9000)│
                                        └─────────────┘
                                                 │
                                                 │ 2. Generate Response
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP       │
                                        │ Large       │
                                        │ Response    │
                                        └─────────────┘
                                                 │
                                                 │ 3. Gzip Compression
                                                 ▼
                                        ┌─────────────┐
                                        │   Nginx     │
                                        │ Gzip        │
                                        │ Compress    │
                                        └─────────────┘
                                                 │
                                                 │ 4. Return Compressed
                                                 ▼
┌─────────────┐    Compressed Response ┌─────────────┐
│   Client    │ ◀────────────────────── │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
```

### 3. Load Balancing Flow

```
┌─────────────┐    GET /api/data       ┌─────────────┐
│   Client    │ ──────────────────────▶ │   Nginx     │
│  (Browser)  │                         │ Load        │
│             │                         │ Balancer    │
└─────────────┘                         └─────────────┘
                                                 │
                                                 │ 1. Distribute Load
                                                 ▼
                    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
                    │   PHP-FPM   │    │   PHP-FPM   │    │   PHP-FPM   │
                    │  Instance 1 │    │  Instance 2 │    │  Instance 3 │
                    │  (Port 9000)│    │  (Port 9001)│    │  (Port 9002)│
                    └─────────────┘    └─────────────┘    └─────────────┘
                                                 │
                                                 │ 2. Process Request
                                                 ▼
                    ┌─────────────┐    ┌─────────────┐    ┌─────────────┐
                    │   MySQL     │    │   MySQL     │    │   MySQL     │
                    │  (Port 3306)│    │  (Port 3306)│    │  (Port 3306)│
                    └─────────────┘    └─────────────┘    └─────────────┘
                                                 │
                                                 │ 3. Return Response
                                                 ▼
┌─────────────┐    Load Balanced       ┌─────────────┐
│   Client    │ ◀────────────────────── │   Nginx     │
│  (Browser)  │                         │ Load        │
│             │                         │ Balancer    │
└─────────────┘                         └─────────────┘
```

## Security Scenarios

### 1. Authentication Flow

```
┌─────────────┐    POST /login.php     ┌─────────────┐
│   Client    │ ──────────────────────▶ │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
                                                 │
                                                 │ 1. Route to PHP-FPM
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP-FPM   │
                                        │  (Port 9000)│
                                        └─────────────┘
                                                 │
                                                 │ 2. Validate Credentials
                                                 ▼
                                        ┌─────────────┐
                                        │   MySQL     │
                                        │  (Port 3306)│
                                        │ User Table  │
                                        └─────────────┘
                                                 │
                                                 │ 3. Check Password Hash
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP       │
                                        │ Password    │
                                        │ Verification│
                                        └─────────────┘
                                                 │
                                                 │ 4. Create Session
                                                 ▼
                                        ┌─────────────┐
                                        │   Redis     │
                                        │  (Port 6379)│
                                        │ Session     │
                                        │ Store       │
                                        └─────────────┘
                                                 │
                                                 │ 5. Return Success
                                                 ▼
┌─────────────┐    Login Success       ┌─────────────┐
│   Client    │ ◀────────────────────── │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
```

### 2. Rate Limiting Flow

```
┌─────────────┐    GET /api/data       ┌─────────────┐
│   Client    │ ──────────────────────▶ │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
                                                 │
                                                 │ 1. Check Rate Limit
                                                 ▼
                                        ┌─────────────┐
                                        │   Nginx     │
                                        │ Rate        │
                                        │ Limiter     │
                                        └─────────────┘
                                                 │
                                                 │ 2. Within Limit?
                                                 ▼
                                        ┌─────────────┐
                                        │   Nginx     │
                                        │ Allow       │
                                        │ Request     │
                                        └─────────────┘
                                                 │
                                                 │ 3. Process Request
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP-FPM   │
                                        │  (Port 9000)│
                                        └─────────────┘
                                                 │
                                                 │ 4. Return Response
                                                 ▼
┌─────────────┐    API Response        ┌─────────────┐
│   Client    │ ◀────────────────────── │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
```

### 3. SSL/TLS Termination Flow

```
┌─────────────┐    HTTPS Request       ┌─────────────┐
│   Client    │ ──────────────────────▶ │   Nginx     │
│  (Browser)  │                         │  (Port 443) │
└─────────────┘                         └─────────────┘
                                                 │
                                                 │ 1. SSL Termination
                                                 ▼
                                        ┌─────────────┐
                                        │   Nginx     │
                                        │ SSL         │
                                        │ Decryption  │
                                        └─────────────┘
                                                 │
                                                 │ 2. Route to PHP-FPM
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP-FPM   │
                                        │  (Port 9000)│
                                        └─────────────┘
                                                 │
                                                 │ 3. Process Request
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP       │
                                        │ Execution   │
                                        └─────────────┘
                                                 │
                                                 │ 4. Return Response
                                                 ▼
                                        ┌─────────────┐
                                        │   Nginx     │
                                        │ SSL         │
                                        │ Encryption  │
                                        └─────────────┘
                                                 │
                                                 │ 5. Return Encrypted
                                                 ▼
┌─────────────┐    HTTPS Response      ┌─────────────┐
│   Client    │ ◀────────────────────── │   Nginx     │
│  (Browser)  │                         │  (Port 443) │
└─────────────┘                         └─────────────┘
```

## Real-World Application Flows

### 1. E-commerce Product Page Flow

```
┌─────────────┐    GET /product/123    ┌─────────────┐
│   Client    │ ──────────────────────▶ │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
                                                 │
                                                 │ 1. Route to PHP-FPM
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP-FPM   │
                                        │  (Port 9000)│
                                        └─────────────┘
                                                 │
                                                 │ 2. Check Cache
                                                 ▼
                                        ┌─────────────┐
                                        │   Redis     │
                                        │  (Port 6379)│
                                        │ Cache Miss  │
                                        └─────────────┘
                                                 │
                                                 │ 3. Query Database
                                                 ▼
                                        ┌─────────────┐
                                        │   MySQL     │
                                        │  (Port 3306)│
                                        │ Products    │
                                        │ Table       │
                                        └─────────────┘
                                                 │
                                                 │ 4. Process Data
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP       │
                                        │ Product     │
                                        │ Processing  │
                                        └─────────────┘
                                                 │
                                                 │ 5. Store in Cache
                                                 ▼
                                        ┌─────────────┐
                                        │   Redis     │
                                        │  (Port 6379)│
                                        │ Store       │
                                        │ Product     │
                                        └─────────────┘
                                                 │
                                                 │ 6. Return HTML
                                                 ▼
┌─────────────┐    Product Page        ┌─────────────┐
│   Client    │ ◀────────────────────── │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
```

### 2. User Registration Flow

```
┌─────────────┐    POST /register.php  ┌─────────────┐
│   Client    │ ──────────────────────▶ │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
                                                 │
                                                 │ 1. Route to PHP-FPM
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP-FPM   │
                                        │  (Port 9000)│
                                        └─────────────┘
                                                 │
                                                 │ 2. Validate Input
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP       │
                                        │ Validation  │
                                        │ Logic       │
                                        └─────────────┘
                                                 │
                                                 │ 3. Check if User Exists
                                                 ▼
                                        ┌─────────────┐
                                        │   MySQL     │
                                        │  (Port 3306)│
                                        │ Users Table │
                                        └─────────────┘
                                                 │
                                                 │ 4. Hash Password
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP       │
                                        │ Password    │
                                        │ Hashing     │
                                        └─────────────┘
                                                 │
                                                 │ 5. Insert User
                                                 ▼
                                        ┌─────────────┐
                                        │   MySQL     │
                                        │  (Port 3306)│
                                        │ Insert      │
                                        │ User        │
                                        └─────────────┘
                                                 │
                                                 │ 6. Send Email
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP       │
                                        │ Email       │
                                        │ Service     │
                                        └─────────────┘
                                                 │
                                                 │ 7. Return Success
                                                 ▼
┌─────────────┐    Registration        ┌─────────────┐
│   Client    │ ◀────────────────────── │   Nginx     │
│  (Browser)  │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
```

### 3. API Request Flow

```
┌─────────────┐    GET /api/users      ┌─────────────┐
│   Client    │ ──────────────────────▶ │   Nginx     │
│  (API)      │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
                                                 │
                                                 │ 1. Route to PHP-FPM
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP-FPM   │
                                        │  (Port 9000)│
                                        └─────────────┘
                                                 │
                                                 │ 2. Check Authentication
                                                 ▼
                                        ┌─────────────┐
                                        │   Redis     │
                                        │  (Port 6379)│
                                        │ Session     │
                                        │ Check       │
                                        └─────────────┘
                                                 │
                                                 │ 3. Query Database
                                                 ▼
                                        ┌─────────────┐
                                        │   MySQL     │
                                        │  (Port 3306)│
                                        │ Users Table │
                                        └─────────────┘
                                                 │
                                                 │ 4. Process Data
                                                 ▼
                                        ┌─────────────┐
                                        │   PHP       │
                                        │ JSON        │
                                        │ Processing  │
                                        └─────────────┘
                                                 │
                                                 │ 5. Return JSON
                                                 ▼
┌─────────────┐    JSON Response       ┌─────────────┐
│   Client    │ ◀────────────────────── │   Nginx     │
│  (API)      │                         │  (Port 81)  │
└─────────────┘                         └─────────────┘
```

## Summary

These flow diagrams illustrate how PHP-FPM, Nginx, MySQL, and Redis work together in various scenarios:

### **Key Patterns:**
1. **Request Flow**: Client → Nginx → PHP-FPM → PHP → Response
2. **Database Operations**: PHP → MySQL → Data Processing → Response
3. **Caching**: PHP → Redis → Cache Hit/Miss → Response
4. **Error Handling**: Error Detection → Logging → Error Response
5. **Performance**: OPcache → Gzip → Load Balancing → Fast Response
6. **Security**: Authentication → Authorization → Session Management

### **Benefits of This Architecture:**
- **Scalability**: Each component can be scaled independently
- **Performance**: Caching and optimization at multiple levels
- **Security**: Multiple layers of security and validation
- **Reliability**: Error handling and fallback mechanisms
- **Maintainability**: Clear separation of concerns

Understanding these flows helps in debugging, optimization, and scaling your application effectively!
