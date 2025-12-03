# Laravel Backend Setup Guide

## Prerequisites

- PHP 8.1 or higher
- Composer
- MySQL 8.0+
- Redis (optional, for caching and queues)

## Installation Steps

### 1. Install Dependencies

```bash
cd backend
composer install
```

### 2. Environment Configuration

```bash
# Copy environment file
cp .env.example .env

# Generate application key
php artisan key:generate

# Generate JWT secret
php artisan jwt:secret
```

### 3. Configure Database

Edit `.env` file with your database credentials:

```env
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=employee_tracking_system
DB_USERNAME=your_username
DB_PASSWORD=your_password
```

### 4. Create Database

```bash
# Using MySQL command line
mysql -u root -p
CREATE DATABASE employee_tracking_system CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
EXIT;
```

Or import the schema directly:

```bash
mysql -u root -p employee_tracking_system < ../database/schema.sql
```

### 5. Run Migrations (if using Laravel migrations instead of SQL script)

```bash
php artisan migrate
```

### 6. Seed Database with Sample Data

```bash
# Using SQL script
mysql -u root -p employee_tracking_system < ../database/sample_data.sql
```

### 7. Configure External Services

#### Google Maps API
```env
GOOGLE_MAPS_API_KEY=your_google_maps_api_key
```

#### Firebase Cloud Messaging (FCM)
```env
FCM_SERVER_KEY=your_firebase_server_key
```

### 8. Configure CORS

Edit `config/cors.php` or set in `.env`:

```env
CORS_ALLOWED_ORIGINS="http://localhost:3000,http://localhost:3001"
```

### 9. Start Development Server

```bash
php artisan serve
```

The API will be available at: `http://localhost:8000/api`

### 10. Optional: Configure Queue Worker

```bash
# Start queue worker for background jobs
php artisan queue:work
```

### 11. Optional: Configure Task Scheduler

Add to crontab (Linux/Mac):

```bash
* * * * * cd /path-to-project/backend && php artisan schedule:run >> /dev/null 2>&1
```

## Testing the API

### Health Check

```bash
curl http://localhost:8000/api/health
```

### Login

```bash
curl -X POST http://localhost:8000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "admin@example.com",
    "password": "admin123"
  }'
```

## Default Credentials

**Admin:**
- Email: admin@example.com
- Password: admin123

**Employee:**
- Email: john.doe@example.com
- Password: admin123

⚠️ **Change these credentials in production!**

## API Documentation

API documentation is available at: `/docs/API_DOCUMENTATION.md`

## Directory Structure

```
backend/
├── app/
│   ├── Http/
│   │   ├── Controllers/
│   │   │   └── Api/          # API Controllers
│   │   └── Middleware/       # Custom Middleware
│   ├── Models/               # Eloquent Models
│   └── Services/             # Business Logic Services
├── config/                   # Configuration files
├── database/
│   ├── migrations/           # Database migrations
│   └── seeders/              # Database seeders
├── routes/
│   └── api.php              # API routes
├── storage/                  # File storage
├── .env                      # Environment configuration
└── composer.json             # PHP dependencies
```

## Common Issues

### Issue: JWT Secret Not Found
**Solution:**
```bash
php artisan jwt:secret
```

### Issue: Storage Permission Denied
**Solution:**
```bash
chmod -R 775 storage bootstrap/cache
```

### Issue: CORS Errors
**Solution:** Add your frontend URL to `.env`:
```env
CORS_ALLOWED_ORIGINS="http://localhost:3000"
```

## Production Deployment

### 1. Optimize Application

```bash
php artisan config:cache
php artisan route:cache
php artisan view:cache
composer install --optimize-autoloader --no-dev
```

### 2. Set Environment to Production

```env
APP_ENV=production
APP_DEBUG=false
```

### 3. Configure HTTPS

Ensure your web server (Apache/Nginx) is configured for HTTPS.

### 4. Set Up Supervisor for Queue Worker

```ini
[program:employee-tracking-worker]
process_name=%(program_name)s_%(process_num)02d
command=php /path/to/backend/artisan queue:work
autostart=true
autorestart=true
user=www-data
numprocs=2
redirect_stderr=true
stdout_logfile=/path/to/backend/storage/logs/worker.log
```

## Security Checklist

- [ ] Change default credentials
- [ ] Generate new JWT secret
- [ ] Configure CORS properly
- [ ] Enable HTTPS
- [ ] Set strong database password
- [ ] Configure rate limiting
- [ ] Enable Laravel's security features
- [ ] Set up regular backups
- [ ] Configure firewall rules
- [ ] Keep dependencies updated

## Maintenance

### Backup Database

```bash
mysqldump -u root -p employee_tracking_system > backup.sql
```

### Clear Cache

```bash
php artisan cache:clear
php artisan config:clear
php artisan route:clear
php artisan view:clear
```

### Monitor Logs

```bash
tail -f storage/logs/laravel.log
```

## Support

For issues and questions, refer to the main project README or contact your system administrator.
