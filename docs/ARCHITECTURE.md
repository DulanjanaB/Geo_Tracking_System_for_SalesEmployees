# System Architecture

## Overview

The Employee Tracking System follows a modern three-tier architecture with mobile-first design principles, real-time data synchronization, and offline-first capabilities.

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                        PRESENTATION LAYER                        │
├──────────────────────────────┬──────────────────────────────────┤
│   Flutter Mobile App         │     React.js Admin Portal        │
│   ├─ UI Components           │     ├─ Dashboard Components      │
│   ├─ State Management        │     ├─ Redux Store              │
│   ├─ Local SQLite DB         │     ├─ Map Integration          │
│   ├─ Background Services     │     └─ Report Generator         │
│   └─ Geofencing Service      │                                  │
└──────────────┬───────────────┴──────────────┬───────────────────┘
               │                              │
               │         HTTPS/REST           │
               │         JSON/JWT             │
               │                              │
┌──────────────▼──────────────────────────────▼───────────────────┐
│                      APPLICATION LAYER                           │
├──────────────────────────────────────────────────────────────────┤
│                    Laravel Backend (PHP)                         │
│                                                                  │
│  ┌────────────────┐  ┌────────────────┐  ┌────────────────┐   │
│  │ Authentication │  │  GPS Tracking  │  │   Reporting    │   │
│  │   Controller   │  │   Controller   │  │   Controller   │   │
│  └────────┬───────┘  └────────┬───────┘  └────────┬───────┘   │
│           │                   │                   │             │
│  ┌────────▼───────────────────▼───────────────────▼───────┐   │
│  │              Business Logic Layer                       │   │
│  │  ├─ Authentication Service (JWT)                        │   │
│  │  ├─ Geofencing Service                                  │   │
│  │  ├─ Route Management Service                            │   │
│  │  ├─ GPS Logging Service                                 │   │
│  │  └─ Offline Sync Service                                │   │
│  └─────────────────────────────────────────────────────────┘   │
│                              │                                   │
│  ┌───────────────────────────▼───────────────────────────┐     │
│  │               Data Access Layer (Eloquent ORM)        │     │
│  └───────────────────────────┬───────────────────────────┘     │
└────────────────────────────┬─┴───────────────────────────────┘
                             │
┌────────────────────────────▼─────────────────────────────────┐
│                        DATA LAYER                             │
├───────────────────────────────────────────────────────────────┤
│                    MySQL Database                             │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌──────────┐    │
│  │Employees │  │  Shops   │  │  Routes  │  │GPS Logs  │    │
│  └──────────┘  └──────────┘  └──────────┘  └──────────┘    │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐                  │
│  │Shop Visits│ │Route Shops│ │ Emp Routes│                 │
│  └──────────┘  └──────────┘  └──────────┘                  │
└───────────────────────────────────────────────────────────────┘

┌───────────────────────────────────────────────────────────────┐
│                    EXTERNAL SERVICES                           │
├────────────────────────┬──────────────────────────────────────┤
│  Google Maps API       │  Firebase Cloud Messaging (FCM)      │
│  ├─ Geocoding          │  ├─ Push Notifications               │
│  ├─ Directions         │  └─ Device Token Management          │
│  └─ Maps Display       │                                      │
└────────────────────────┴──────────────────────────────────────┘
```

## Component Breakdown

### 1. Mobile Application (Flutter)

**Purpose:** Employee-facing app for route tracking and shop check-ins

**Key Components:**

- **Authentication Module**
  - Login screen with validation
  - JWT token storage (secure storage)
  - Location permission verification
  - Biometric authentication (optional)

- **GPS Tracking Service**
  - Background location tracking
  - Battery-optimized tracking intervals
  - Location accuracy filtering
  - Significant location change detection

- **Geofencing Module**
  - Shop proximity detection (100m radius)
  - Entry/exit event triggers
  - Automatic check-in/check-out
  - Distance calculation algorithms

- **Offline Storage (SQLite)**
  - Local database schema mirrors backend
  - Pending sync queue management
  - Conflict resolution strategy
  - Data compression for bandwidth optimization

- **Sync Service**
  - Automatic sync on connectivity
  - Batch upload for efficiency
  - Retry mechanism with exponential backoff
  - Data integrity verification

- **Map Integration**
  - Google Maps Flutter plugin
  - Route polyline rendering
  - Shop marker clustering
  - Current location marker

**State Management:** Provider/Riverpod for reactive state handling

### 2. Admin Web Portal (React.js)

**Purpose:** Administrative interface for system management and monitoring

**Key Components:**

- **Dashboard Module**
  - Real-time employee location display
  - Route progress indicators
  - Activity statistics
  - Alert notifications

- **Employee Management**
  - CRUD operations
  - Route assignment interface
  - Password reset functionality
  - Role management

- **Shop Management**
  - CRUD with map-based location picker
  - Batch import (CSV)
  - Geofence configuration
  - Shop categories

- **Route Management**
  - Drag-and-drop route builder
  - Multi-shop route creation
  - Route optimization suggestions
  - Schedule management

- **Reporting Engine**
  - Interactive date range picker
  - Multi-filter support
  - Real-time data refresh
  - Export to CSV/PDF (jsPDF, react-csv)

- **Map Visualization**
  - Real-time employee tracking
  - Historical route playback
  - Heatmap generation
  - Geofence visualization

**State Management:** Redux Toolkit for global state

**UI Framework:** Material-UI (MUI) or Ant Design

### 3. Backend API (Laravel)

**Purpose:** Central API server for data management and business logic

**Key Layers:**

#### Controllers
- `AuthController`: Login, logout, token refresh
- `EmployeeController`: CRUD operations
- `ShopController`: CRUD operations
- `RouteController`: CRUD and assignment
- `GPSController`: Location logging and retrieval
- `GeofenceController`: Entry/exit detection
- `ReportController`: Data aggregation and export
- `SyncController`: Offline data synchronization

#### Services
- `AuthService`: JWT token management
- `GeofenceService`: Distance calculation, entry/exit detection
- `RouteProgressService`: Automatic route updates
- `NotificationService`: Push notification dispatch
- `ReportGeneratorService`: Report compilation
- `OfflineSyncService`: Data validation and merging

#### Middleware
- `Authenticate`: JWT token verification
- `RoleCheck`: Role-based access control
- `RateLimiter`: API request throttling
- `CorsPolicy`: Cross-origin configuration

#### Models (Eloquent ORM)
- `Employee`: User credentials and profile
- `Shop`: Location and metadata
- `Route`: Route definition
- `EmployeeGPSLog`: GPS tracking data
- `ShopVisit`: Check-in/check-out records
- `RouteAssignment`: Employee-route mapping

### 4. Database (MySQL)

**Design Principles:**
- Normalized schema (3NF)
- Indexed for query performance
- Foreign key constraints
- Audit trail tables
- Soft deletes for data retention

**Key Tables:**
- `employees`: User accounts
- `shops`: Shop locations
- `routes`: Route definitions
- `route_shops`: Ordered shop list per route
- `employee_routes`: Many-to-many assignments
- `employee_gps_logs`: GPS tracking data (partitioned by date)
- `shop_visits`: Check-in/out records
- `audit_logs`: System activity tracking

**Indexing Strategy:**
- Primary keys (auto-increment)
- Foreign key indexes
- Composite indexes (employee_id, timestamp)
- Spatial indexes for lat/long (MySQL 8.0+)

## Data Flow

### 1. Employee Login Flow

```
Mobile App → POST /api/auth/login (email, password, device_token)
           ← JWT token + employee data
           → Store token securely
           → Check location permission
           → Start GPS tracking service
           → Load today's routes
```

### 2. GPS Tracking Flow

```
Background Service → Collect GPS coordinates (every 30s-5min)
                  → Check connectivity
                  
If Online:
  → POST /api/gps/log (lat, lng, timestamp, accuracy)
  ← Success confirmation
  
If Offline:
  → Store in local SQLite
  → Queue for sync
  → Retry when online
```

### 3. Geofencing Flow

```
GPS Update → Calculate distance to all route shops
           → If distance < 100m (entry):
              → Log arrival_time
              → POST /api/shops/{id}/checkin
              → Update route progress
              → Show notification
           → If distance > 100m (exit):
              → Log departure_time
              → POST /api/shops/{id}/checkout
              → Update visit duration
```

### 4. Automatic Route Update Flow

```
Backend Geofence Service:
  → Monitor employee GPS logs
  → Detect shop entry (geofence breach)
  → Update route_shops.visited_at timestamp
  → Update route_shops.status = 'visited'
  → Calculate next shop in route
  → Send push notification to employee
  → Broadcast to admin portal (WebSockets)
```

### 5. Offline Sync Flow

```
Mobile App (Online):
  → Retrieve pending sync queue from SQLite
  → Batch data into chunks (100 records/batch)
  → POST /api/sync/bulk
     Payload: {
       gps_logs: [...],
       shop_visits: [...],
       last_sync_timestamp: "..."
     }
  ← Server validation response
  → Handle conflicts (server wins)
  → Clear synced records from queue
  → Update last_sync_timestamp
```

### 6. Reporting Flow

```
Admin Portal → GET /api/reports?type=employee_activity
                                &employee_id=123
                                &date_from=2025-12-01
                                &date_to=2025-12-31
             ← Aggregated data
             → Render charts/tables
             → Export CSV/PDF
```

## Security Architecture

### Authentication & Authorization

```
┌─────────────┐
│   Client    │
└──────┬──────┘
       │ POST /api/auth/login
       │ {email, password}
       ▼
┌─────────────────┐
│  Auth Controller │
├─────────────────┤
│ 1. Validate      │
│ 2. Check bcrypt  │
│ 3. Generate JWT  │
└──────┬──────────┘
       │ JWT Token
       ▼
┌─────────────┐
│   Client    │
│ (Store JWT) │
└──────┬──────┘
       │ Subsequent Requests
       │ Header: Authorization: Bearer {JWT}
       ▼
┌─────────────────┐
│   Middleware    │
├─────────────────┤
│ 1. Extract JWT  │
│ 2. Verify sig   │
│ 3. Check expiry │
│ 4. Load user    │
│ 5. Check role   │
└──────┬──────────┘
       │ Authorized Request
       ▼
┌─────────────────┐
│   Controller    │
└─────────────────┘
```

### Data Encryption

- **In Transit:** TLS 1.3 (HTTPS)
- **At Rest:** Database encryption (MySQL AES)
- **Passwords:** bcrypt (cost factor 12)
- **JWT:** RS256 signing algorithm
- **Mobile Storage:** Flutter secure_storage (AES-256)

### API Rate Limiting

```
Rate Limits:
- Login: 5 attempts / 15 minutes
- GPS Logging: 120 requests / minute
- General API: 60 requests / minute
- Reporting: 20 requests / minute
```

## Scalability Considerations

### Horizontal Scaling

1. **Load Balancing**
   - Multiple Laravel app servers
   - Nginx/HAProxy load balancer
   - Session-less JWT (stateless)

2. **Database Optimization**
   - Read replicas for reports
   - Partitioning GPS logs by date
   - Archiving old data (> 1 year)

3. **Caching Strategy**
   - Redis for session/cache
   - Route data caching (30 min TTL)
   - Shop location caching

### Background Jobs

```
Queue System (Laravel Queues + Redis):
- GPS log processing (batch inserts)
- Push notification dispatch
- Report generation (async)
- Offline data sync processing
- Email notifications
```

### Monitoring & Logging

- **Application Logs:** Laravel log files
- **Error Tracking:** Sentry integration
- **Performance Monitoring:** New Relic / Laravel Telescope
- **Database Monitoring:** MySQL slow query log
- **API Metrics:** Response time, error rate, throughput

## Offline-First Strategy

### Mobile App Approach

1. **Local-First Architecture**
   - All operations write to SQLite first
   - UI updates immediately (optimistic UI)
   - Background sync service handles server updates

2. **Conflict Resolution**
   - Server timestamp wins for conflicts
   - GPS logs: merge all (no conflicts)
   - Shop visits: use earliest arrival, latest departure

3. **Sync Indicators**
   - Pending sync badge on UI
   - Last sync timestamp display
   - Manual sync trigger button

## Performance Optimization

### Mobile App
- Lazy loading for map markers
- Image caching for shop photos
- Debounced GPS updates
- Efficient SQLite queries with indexes
- Memory management for background service

### Backend
- Database query optimization (eager loading)
- API response caching
- Pagination for large datasets
- Asynchronous job processing
- Database connection pooling

### Admin Portal
- Code splitting for faster load
- Virtual scrolling for large lists
- Memoized components (React.memo)
- Lazy loading routes
- Optimized map rendering (marker clustering)

## Deployment Architecture

```
Production Environment:

┌─────────────────────────────────────────────┐
│            Load Balancer (Nginx)            │
└────────┬─────────────────────┬──────────────┘
         │                     │
    ┌────▼────┐           ┌────▼────┐
    │ Laravel │           │ Laravel │
    │ App 1   │           │ App 2   │
    └────┬────┘           └────┬────┘
         │                     │
         └──────────┬──────────┘
                    │
         ┌──────────▼──────────┐
         │   MySQL Master      │
         │   (Write Operations)│
         └──────────┬──────────┘
                    │
         ┌──────────▼──────────┐
         │   MySQL Replica     │
         │   (Read Operations) │
         └─────────────────────┘

┌─────────────────┐    ┌─────────────────┐
│  Redis Cache    │    │  Redis Queue    │
└─────────────────┘    └─────────────────┘

┌─────────────────────────────────────────────┐
│         Firebase Cloud Messaging            │
└─────────────────────────────────────────────┘
```

## Technology Justification

### Why Flutter?
- Single codebase for iOS/Android
- Native performance
- Excellent geolocation plugins
- Strong community support
- Hot reload for faster development

### Why Laravel?
- Robust ecosystem (Eloquent ORM, Queue, Events)
- Built-in authentication scaffolding
- Excellent documentation
- JWT integration via tymon/jwt-auth
- Easy API development

### Why React.js?
- Component reusability
- Large ecosystem (charting, maps, UI libraries)
- Strong developer community
- Efficient re-rendering (Virtual DOM)
- Redux for predictable state management

### Why MySQL?
- ACID compliance
- Spatial data support (geolocation)
- Mature and stable
- Excellent performance for read-heavy workloads
- Strong Laravel integration

## Future Enhancements

1. **Real-time Features**
   - WebSocket integration (Laravel Echo + Socket.io)
   - Live employee location updates
   - Real-time notifications

2. **Advanced Analytics**
   - Predictive route optimization
   - Employee performance metrics
   - Anomaly detection (unusual patterns)

3. **Additional Features**
   - Voice notes at shops
   - Photo uploads at check-in
   - Customer signature capture
   - Multi-language support

4. **Integration Options**
   - ERP system integration
   - Payroll system sync
   - Third-party API webhooks
   - Export to accounting software
