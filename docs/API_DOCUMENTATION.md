# Employee Tracking System - API Documentation

**Version:** 1.0.0  
**Base URL:** `http://localhost:8000/api`  
**Authentication:** JWT Bearer Token

---

## Table of Contents

1. [Authentication](#authentication)
2. [Employee Management](#employee-management)
3. [Shop Management](#shop-management)
4. [Route Management](#route-management)
5. [GPS Tracking](#gps-tracking)
6. [Geofencing](#geofencing)
7. [Offline Sync](#offline-sync)
8. [Reports](#reports)
9. [Notifications](#notifications)
10. [Dashboard](#dashboard)

---

## Authentication

### Login

**Endpoint:** `POST /auth/login`

**Request Body:**
```json
{
  "email": "john.doe@example.com",
  "password": "password123",
  "device_token": "fcm_device_token_here",
  "latitude": 37.7749,
  "longitude": -122.4194,
  "device_info": "iPhone 13 Pro - iOS 16.5"
}
```

**Response:**
```json
{
  "success": true,
  "message": "Login successful",
  "data": {
    "token": "eyJ0eXAiOiJKV1QiLCJhbGc...",
    "token_type": "bearer",
    "expires_in": 28800,
    "employee": {
      "id": 2,
      "name": "John Doe",
      "email": "john.doe@example.com",
      "role": "employee",
      "phone": "+1234567891"
    }
  }
}
```

### Logout

**Endpoint:** `POST /auth/logout`  
**Auth Required:** Yes

**Request Body:**
```json
{
  "latitude": 37.7749,
  "longitude": -122.4194
}
```

**Response:**
```json
{
  "success": true,
  "message": "Logout successful"
}
```

### Refresh Token

**Endpoint:** `POST /auth/refresh`  
**Auth Required:** Yes

**Response:**
```json
{
  "success": true,
  "data": {
    "token": "eyJ0eXAiOiJKV1QiLCJhbGc...",
    "token_type": "bearer",
    "expires_in": 28800
  }
}
```

### Get Current User

**Endpoint:** `GET /auth/me`  
**Auth Required:** Yes

**Response:**
```json
{
  "success": true,
  "data": {
    "employee": {
      "id": 2,
      "name": "John Doe",
      "email": "john.doe@example.com",
      "role": "employee",
      "phone": "+1234567891",
      "status": "active",
      "last_login": "2025-12-03T08:00:00Z",
      "last_logout": "2025-12-02T17:30:00Z"
    },
    "today_routes": [...],
    "today_attendance": {...}
  }
}
```

### Change Password

**Endpoint:** `PUT /auth/change-password`  
**Auth Required:** Yes

**Request Body:**
```json
{
  "current_password": "oldpassword123",
  "new_password": "newpassword456",
  "new_password_confirmation": "newpassword456"
}
```

### Forgot Password

**Endpoint:** `POST /auth/forgot-password`

**Request Body:**
```json
{
  "email": "john.doe@example.com"
}
```

---

## GPS Tracking

### Log GPS Location

**Endpoint:** `POST /gps/log`  
**Auth Required:** Yes

**Request Body:**
```json
{
  "latitude": 37.7749,
  "longitude": -122.4194,
  "accuracy": 10.5,
  "altitude": 15.0,
  "speed": 5.2,
  "bearing": 180.0,
  "timestamp": "2025-12-03T10:30:00Z",
  "device_info": "iPhone 13 Pro"
}
```

**Response:**
```json
{
  "success": true,
  "message": "GPS location logged successfully",
  "data": {
    "id": 12345,
    "employee_id": 2,
    "latitude": 37.7749,
    "longitude": -122.4194,
    "accuracy": 10.5,
    "timestamp": "2025-12-03T10:30:00Z"
  }
}
```

### Batch Log GPS Locations (Offline Sync)

**Endpoint:** `POST /gps/log-batch`  
**Auth Required:** Yes

**Request Body:**
```json
{
  "locations": [
    {
      "latitude": 37.7749,
      "longitude": -122.4194,
      "accuracy": 10.5,
      "timestamp": "2025-12-03T10:30:00Z"
    },
    {
      "latitude": 37.7750,
      "longitude": -122.4195,
      "accuracy": 12.0,
      "timestamp": "2025-12-03T10:35:00Z"
    }
  ]
}
```

**Response:**
```json
{
  "success": true,
  "message": "GPS locations logged successfully",
  "data": {
    "count": 2,
    "synced_at": "2025-12-03T10:40:00Z"
  }
}
```

### Get GPS Trail

**Endpoint:** `GET /gps/trail/{employeeId}?start_date=2025-12-01&end_date=2025-12-03`  
**Auth Required:** Yes (Admin/Manager or same employee)

**Response:**
```json
{
  "success": true,
  "data": {
    "employee_id": 2,
    "trail": [
      {
        "latitude": 37.7749,
        "longitude": -122.4194,
        "accuracy": 10.5,
        "speed": 5.2,
        "timestamp": "2025-12-03T10:30:00Z"
      },
      ...
    ],
    "total_points": 150
  }
}
```

### Get Last Location

**Endpoint:** `GET /gps/last-location/{employeeId}`  
**Auth Required:** Yes

**Response:**
```json
{
  "success": true,
  "data": {
    "employee": {
      "id": 2,
      "name": "John Doe",
      "email": "john.doe@example.com"
    },
    "last_location": {
      "latitude": 37.7749,
      "longitude": -122.4194,
      "timestamp": "2025-12-03T10:30:00Z"
    },
    "last_updated": "2025-12-03T10:30:00Z"
  }
}
```

---

## Geofencing

### Check Geofence

**Endpoint:** `POST /geofence/check`  
**Auth Required:** Yes

**Request Body:**
```json
{
  "latitude": 37.7749,
  "longitude": -122.4194
}
```

**Response:**
```json
{
  "success": true,
  "data": {
    "is_within_geofence": true,
    "nearby_shops": [
      {
        "id": 1,
        "name": "Downtown Market",
        "latitude": 37.7749,
        "longitude": -122.4194,
        "geofence_radius": 100
      }
    ],
    "count": 1
  }
}
```

### Handle Geofence Entry (Check-In)

**Endpoint:** `POST /geofence/entry`  
**Auth Required:** Yes

**Request Body:**
```json
{
  "shop_id": 1,
  "latitude": 37.7749,
  "longitude": -122.4194
}
```

**Response:**
```json
{
  "success": true,
  "message": "Checked in successfully",
  "data": {
    "id": 101,
    "employee_id": 2,
    "shop_id": 1,
    "arrival_time": "2025-12-03T09:00:00Z",
    "status": "checked_in"
  }
}
```

### Handle Geofence Exit (Check-Out)

**Endpoint:** `POST /geofence/exit`  
**Auth Required:** Yes

**Request Body:**
```json
{
  "shop_id": 1,
  "latitude": 37.7750,
  "longitude": -122.4195,
  "notes": "Completed delivery"
}
```

**Response:**
```json
{
  "success": true,
  "message": "Checked out successfully",
  "data": {
    "id": 101,
    "employee_id": 2,
    "shop_id": 1,
    "arrival_time": "2025-12-03T09:00:00Z",
    "departure_time": "2025-12-03T09:35:00Z",
    "duration_minutes": 35,
    "status": "checked_out"
  }
}
```

### Get Nearby Shops

**Endpoint:** `GET /geofence/nearby-shops?latitude=37.7749&longitude=-122.4194&radius=1000`  
**Auth Required:** Yes

**Response:**
```json
{
  "success": true,
  "data": {
    "shops": [
      {
        "id": 1,
        "name": "Downtown Market",
        "distance": 50.5,
        "latitude": 37.7749,
        "longitude": -122.4194
      }
    ],
    "count": 1,
    "radius_meters": 1000
  }
}
```

---

## Shop Management

### List All Shops

**Endpoint:** `GET /shops?page=1&per_page=15&city=San Francisco`  
**Auth Required:** Yes

**Response:**
```json
{
  "success": true,
  "data": {
    "current_page": 1,
    "data": [
      {
        "id": 1,
        "name": "Downtown Market",
        "code": "SHOP001",
        "latitude": 37.7749,
        "longitude": -122.4194,
        "address": "100 Market St",
        "city": "San Francisco",
        "status": "active"
      }
    ],
    "total": 50
  }
}
```

### Get Shop Details

**Endpoint:** `GET /shops/{id}`  
**Auth Required:** Yes

### Create Shop

**Endpoint:** `POST /shops`  
**Auth Required:** Yes (Admin/Manager)

**Request Body:**
```json
{
  "name": "New Shop",
  "code": "SHOP011",
  "latitude": 37.7749,
  "longitude": -122.4194,
  "address": "123 Main St",
  "city": "San Francisco",
  "state": "CA",
  "postal_code": "94105",
  "geofence_radius": 100,
  "contact_person": "Jane Doe",
  "contact_phone": "+1234567890"
}
```

### Shop Check-In

**Endpoint:** `POST /shops/{id}/checkin`  
**Auth Required:** Yes

**Request Body:**
```json
{
  "latitude": 37.7749,
  "longitude": -122.4194
}
```

### Shop Check-Out

**Endpoint:** `POST /shops/{id}/checkout`  
**Auth Required:** Yes

**Request Body:**
```json
{
  "latitude": 37.7750,
  "longitude": -122.4195,
  "notes": "Delivery completed"
}
```

---

## Route Management

### List All Routes

**Endpoint:** `GET /routes`  
**Auth Required:** Yes

**Response:**
```json
{
  "success": true,
  "data": [
    {
      "id": 1,
      "name": "SF Downtown Route",
      "code": "ROUTE001",
      "description": "Downtown San Francisco area shops",
      "estimated_duration": 240,
      "status": "active",
      "shops_count": 4
    }
  ]
}
```

### Get Route Details

**Endpoint:** `GET /routes/{id}`  
**Auth Required:** Yes

**Response:**
```json
{
  "success": true,
  "data": {
    "id": 1,
    "name": "SF Downtown Route",
    "shops": [
      {
        "shop_id": 1,
        "name": "Downtown Market",
        "sequence_order": 1,
        "latitude": 37.7749,
        "longitude": -122.4194
      }
    ]
  }
}
```

### Assign Route to Employee

**Endpoint:** `POST /routes/{id}/assign`  
**Auth Required:** Yes (Admin/Manager)

**Request Body:**
```json
{
  "employee_id": 2,
  "assigned_date": "2025-12-04",
  "notes": "Priority route"
}
```

### Get Today's Routes for Employee

**Endpoint:** `GET /routes/employee/{employeeId}/today`  
**Auth Required:** Yes

**Response:**
```json
{
  "success": true,
  "data": [
    {
      "id": 1,
      "name": "SF Downtown Route",
      "status": "in_progress",
      "progress_percentage": 50,
      "shops": [...],
      "visited_shops": 2,
      "total_shops": 4
    }
  ]
}
```

---

## Offline Sync

### Bulk Sync

**Endpoint:** `POST /sync/bulk`  
**Auth Required:** Yes

**Request Body:**
```json
{
  "gps_logs": [
    {
      "latitude": 37.7749,
      "longitude": -122.4194,
      "timestamp": "2025-12-03T10:30:00Z"
    }
  ],
  "shop_visits": [
    {
      "shop_id": 1,
      "arrival_time": "2025-12-03T09:00:00Z",
      "departure_time": "2025-12-03T09:35:00Z",
      "arrival_latitude": 37.7749,
      "arrival_longitude": -122.4194
    }
  ],
  "last_sync_timestamp": "2025-12-03T08:00:00Z"
}
```

**Response:**
```json
{
  "success": true,
  "message": "Data synced successfully",
  "data": {
    "gps_logs_synced": 50,
    "shop_visits_synced": 3,
    "errors": []
  },
  "synced_at": "2025-12-03T10:40:00Z"
}
```

### Get Sync Status

**Endpoint:** `GET /sync/status`  
**Auth Required:** Yes

**Response:**
```json
{
  "success": true,
  "data": {
    "employee_id": 2,
    "last_gps_sync": "2025-12-03T10:40:00Z",
    "last_visit_sync": "2025-12-03T09:35:00Z",
    "last_updated": "2025-12-03T10:40:00Z"
  }
}
```

---

## Reports

### Employee Activity Report

**Endpoint:** `GET /reports/employee-activity?employee_id=2&start_date=2025-12-01&end_date=2025-12-03`  
**Auth Required:** Yes (Admin/Manager)

**Response:**
```json
{
  "success": true,
  "data": [
    {
      "date": "2025-12-03",
      "employee_name": "John Doe",
      "login_time": "08:00:00",
      "logout_time": "17:30:00",
      "work_hours": 9.5,
      "routes_completed": 1,
      "shops_visited": 4,
      "total_distance_km": 25.3
    }
  ]
}
```

### Route Completion Report

**Endpoint:** `GET /reports/route-completion?route_id=1&start_date=2025-12-01&end_date=2025-12-03`  
**Auth Required:** Yes (Admin/Manager)

### Shop Visits Report

**Endpoint:** `GET /reports/shop-visits?shop_id=1&start_date=2025-12-01&end_date=2025-12-03`  
**Auth Required:** Yes (Admin/Manager)

### Export CSV

**Endpoint:** `POST /reports/export-csv`  
**Auth Required:** Yes (Admin/Manager)

**Request Body:**
```json
{
  "report_type": "employee_activity",
  "start_date": "2025-12-01",
  "end_date": "2025-12-03",
  "employee_id": 2
}
```

**Response:** CSV file download

---

## Notifications

### List Notifications

**Endpoint:** `GET /notifications?page=1&per_page=15`  
**Auth Required:** Yes

**Response:**
```json
{
  "success": true,
  "data": [
    {
      "id": 1,
      "title": "Route Assigned",
      "body": "You have been assigned 'SF Downtown Route' for Dec 03, 2025",
      "type": "route",
      "is_read": false,
      "sent_at": "2025-12-03T07:00:00Z"
    }
  ]
}
```

### Get Unread Notifications

**Endpoint:** `GET /notifications/unread`  
**Auth Required:** Yes

### Mark as Read

**Endpoint:** `POST /notifications/{id}/read`  
**Auth Required:** Yes

---

## Dashboard (Admin)

### Dashboard Overview

**Endpoint:** `GET /dashboard/overview`  
**Auth Required:** Yes (Admin/Manager)

**Response:**
```json
{
  "success": true,
  "data": {
    "total_employees": 50,
    "active_employees_today": 35,
    "total_routes": 20,
    "completed_routes_today": 15,
    "total_shops": 100,
    "shops_visited_today": 75
  }
}
```

### Live Tracking

**Endpoint:** `GET /dashboard/live-tracking`  
**Auth Required:** Yes (Admin/Manager)

**Response:**
```json
{
  "success": true,
  "data": [
    {
      "employee_id": 2,
      "name": "John Doe",
      "current_location": {
        "latitude": 37.7749,
        "longitude": -122.4194,
        "timestamp": "2025-12-03T10:30:00Z"
      },
      "current_route": "SF Downtown Route",
      "status": "in_progress"
    }
  ]
}
```

---

## Error Responses

All error responses follow this format:

```json
{
  "success": false,
  "message": "Error description",
  "errors": {
    "field_name": ["Error detail"]
  }
}
```

### Common HTTP Status Codes

- `200 OK` - Success
- `201 Created` - Resource created
- `400 Bad Request` - Invalid request
- `401 Unauthorized` - Authentication required
- `403 Forbidden` - Insufficient permissions
- `404 Not Found` - Resource not found
- `422 Unprocessable Entity` - Validation error
- `500 Internal Server Error` - Server error

---

## Rate Limiting

- General endpoints: 60 requests/minute
- Login endpoint: 5 attempts/15 minutes
- GPS logging: 120 requests/minute

---

## Pagination

All list endpoints support pagination:

**Query Parameters:**
- `page` - Page number (default: 1)
- `per_page` - Items per page (default: 15, max: 100)

**Response Format:**
```json
{
  "current_page": 1,
  "data": [...],
  "total": 100,
  "per_page": 15,
  "last_page": 7
}
```

---

## Authentication Header

Include JWT token in all authenticated requests:

```
Authorization: Bearer eyJ0eXAiOiJKV1QiLCJhbGc...
```

---

**End of API Documentation**
