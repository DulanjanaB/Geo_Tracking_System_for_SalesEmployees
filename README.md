# Employee Tracking System

A comprehensive employee tracking solution with mobile app, admin web portal, and backend APIs for real-time GPS tracking, route management, geofencing, and reporting.

## 🏗️ Architecture

```
┌─────────────────┐         ┌─────────────────┐
│  Flutter Mobile │◄────────┤   Admin Portal  │
│      App        │         │   (React.js)    │
└────────┬────────┘         └────────┬────────┘
         │                           │
         │      REST APIs (JWT)      │
         │                           │
         └───────────┬───────────────┘
                     ▼
         ┌─────────────────────┐
         │  Laravel Backend    │
         │  - Authentication   │
         │  - GPS Tracking     │
         │  - Geofencing       │
         │  - Offline Sync     │
         │  - Reporting        │
         └──────────┬──────────┘
                    ▼
         ┌─────────────────────┐
         │   MySQL Database    │
         │  - Employees        │
         │  - Routes & Shops   │
         │  - GPS Logs         │
         │  - Visit Tracking   │
         └─────────────────────┘
```

## 🚀 Features

### Mobile App (Flutter)
- ✅ Mandatory login with location permission check
- ✅ Real-time GPS tracking with background support
- ✅ Automatic route progress updates via geofencing
- ✅ Google Maps integration with route visualization
- ✅ Offline mode with automatic sync
- ✅ Push notifications (Firebase Cloud Messaging)
- ✅ Auto check-in/out at shops via geofencing

### Admin Web Portal (React.js)
- ✅ Role-based admin authentication
- ✅ Employee, shop, and route management (CRUD)
- ✅ Real-time employee tracking on Google Maps
- ✅ Dynamic route assignment
- ✅ Password management
- ✅ Comprehensive reporting with filters
- ✅ Export reports (CSV/PDF)
- ✅ Interactive dashboards

### Backend APIs (Laravel)
- ✅ JWT authentication
- ✅ RESTful API design
- ✅ GPS logging endpoints
- ✅ Geofencing detection
- ✅ Offline data sync
- ✅ Advanced reporting engine
- ✅ Role-based access control
- ✅ Secure password hashing

## 📁 Project Structure

```
Employee Tracking System/
├── backend/                  # Laravel backend
├── admin-portal/            # React.js admin dashboard
├── mobile-app/              # Flutter mobile application
├── database/                # Database schemas and migrations
├── docs/                    # Documentation and API specs
└── deployment/              # Deployment configurations
```

## 🛠️ Technical Stack

| Component | Technology |
|-----------|-----------|
| Mobile App | Flutter 3.x (Android/iOS) |
| Web Portal | React.js 18.x |
| Backend | Laravel 10.x (PHP 8.1+) |
| Database | MySQL 8.0+ |
| Maps | Google Maps API |
| Authentication | JWT (tymon/jwt-auth) |
| Offline Storage | SQLite (mobile) |
| Push Notifications | Firebase Cloud Messaging |
| API Documentation | OpenAPI 3.0 |

## 📦 Quick Start

### Prerequisites
- PHP 8.1+ with Composer
- Node.js 18+ with npm/yarn
- Flutter SDK 3.x
- MySQL 8.0+
- Google Maps API key
- Firebase project (for push notifications)

### 1. Backend Setup
```bash
cd backend
composer install
cp .env.example .env
# Configure database and API keys in .env
php artisan key:generate
php artisan jwt:secret
php artisan migrate --seed
php artisan serve
```

### 2. Admin Portal Setup
```bash
cd admin-portal
npm install
cp .env.example .env
# Configure API URL and Google Maps key
npm start
```

### 3. Mobile App Setup
```bash
cd mobile-app
flutter pub get
# Configure google-services.json (Android) and GoogleService-Info.plist (iOS)
flutter run
```

## 📚 Documentation

- [API Documentation](./docs/API_DOCUMENTATION.md)
- [Database Schema](./docs/DATABASE_SCHEMA.md)
- [Deployment Guide](./docs/DEPLOYMENT_GUIDE.md)
- [Architecture Details](./docs/ARCHITECTURE.md)

## 🔐 Default Credentials

**Admin Portal:**
- Email: admin@example.com
- Password: admin123

**Test Employee:**
- Email: employee@example.com
- Password: employee123

⚠️ **Change these credentials in production!**

## 🌟 Key Features Explained

### Automatic Route Progress
When an employee logs in and starts their route, the system automatically detects when they enter a shop's geofence (based on GPS coordinates). The app logs arrival/departure times without manual intervention.

### Offline Support
All tracking data is stored locally in SQLite when offline. Once the device reconnects, data automatically syncs to the backend server.

### Background Tracking
GPS tracking continues even when the app is minimized, ensuring complete route coverage.

### Geofencing
Each shop has defined coordinates with a configurable radius (default 100m). The system automatically detects entry/exit events.

## 📊 Reporting Capabilities

- Employee activity logs (login/logout times)
- Route completion status
- Shop visit details with timestamps
- GPS trail visualization
- Filter by date range, employee, route, or shop
- Export to CSV/PDF

## 🔒 Security Features

- JWT token-based authentication
- Password hashing with bcrypt
- HTTPS enforcement
- Role-based access control (RBAC)
- API rate limiting
- SQL injection prevention
- XSS protection

## 📱 Mobile App Screens

1. Login Screen (with location permission check)
2. Dashboard (today's route, progress)
3. Map View (current location, route, shops)
4. Profile Screen
5. Offline indicator

## 💻 Admin Portal Sections

1. Dashboard (overview, live map)
2. Employees Management
3. Shops Management
4. Routes Management
5. Reports & Analytics
6. Settings

## 🧪 Testing

### Backend Tests
```bash
cd backend
php artisan test
```

### Frontend Tests
```bash
cd admin-portal
npm test
```

### Mobile Tests
```bash
cd mobile-app
flutter test
```

## 📝 License

This project is proprietary software. All rights reserved.

## 👥 Support

For issues and questions, please contact your system administrator.

## 🔄 Version

Current Version: 1.0.0
Last Updated: December 2025
