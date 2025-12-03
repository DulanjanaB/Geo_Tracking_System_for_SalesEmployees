<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\EmployeeController;
use App\Http\Controllers\Api\ShopController;
use App\Http\Controllers\Api\RouteController;
use App\Http\Controllers\Api\GPSController;
use App\Http\Controllers\Api\GeofenceController;
use App\Http\Controllers\Api\ReportController;
use App\Http\Controllers\Api\SyncController;
use App\Http\Controllers\Api\NotificationController;
use App\Http\Controllers\Api\DashboardController;

/*
|--------------------------------------------------------------------------
| API Routes
|--------------------------------------------------------------------------
|
| Here is where you can register API routes for your application.
| All routes are loaded by the ServiceProvider within a group which
| is assigned the "api" middleware group.
|
*/

// Public routes (no authentication required)
Route::prefix('auth')->group(function () {
    Route::post('/login', [AuthController::class, 'login']);
    Route::post('/register', [AuthController::class, 'register']); // Optional
    Route::post('/forgot-password', [AuthController::class, 'forgotPassword']);
    Route::post('/reset-password', [AuthController::class, 'resetPassword']);
});

// Protected routes (JWT authentication required)
Route::middleware(['auth:api'])->group(function () {
    
    // Authentication
    Route::prefix('auth')->group(function () {
        Route::post('/logout', [AuthController::class, 'logout']);
        Route::post('/refresh', [AuthController::class, 'refresh']);
        Route::get('/me', [AuthController::class, 'me']);
        Route::put('/change-password', [AuthController::class, 'changePassword']);
        Route::post('/update-device-token', [AuthController::class, 'updateDeviceToken']);
    });

    // Employee routes
    Route::prefix('employees')->group(function () {
        Route::get('/', [EmployeeController::class, 'index']); // List all
        Route::post('/', [EmployeeController::class, 'store'])->middleware('role:admin,manager'); // Create
        Route::get('/{id}', [EmployeeController::class, 'show']); // Get one
        Route::put('/{id}', [EmployeeController::class, 'update'])->middleware('role:admin,manager'); // Update
        Route::delete('/{id}', [EmployeeController::class, 'destroy'])->middleware('role:admin'); // Delete
        Route::post('/{id}/reset-password', [EmployeeController::class, 'resetPassword'])->middleware('role:admin,manager');
        Route::get('/{id}/routes', [EmployeeController::class, 'getRoutes']); // Get assigned routes
        Route::get('/{id}/location', [EmployeeController::class, 'getLastLocation']); // Get last known location
        Route::get('/{id}/attendance', [EmployeeController::class, 'getAttendance']); // Get attendance logs
    });

    // Shop routes
    Route::prefix('shops')->group(function () {
        Route::get('/', [ShopController::class, 'index']); // List all
        Route::post('/', [ShopController::class, 'store'])->middleware('role:admin,manager'); // Create
        Route::get('/{id}', [ShopController::class, 'show']); // Get one
        Route::put('/{id}', [ShopController::class, 'update'])->middleware('role:admin,manager'); // Update
        Route::delete('/{id}', [ShopController::class, 'destroy'])->middleware('role:admin'); // Delete
        Route::post('/{id}/checkin', [ShopController::class, 'checkin']); // Employee check-in
        Route::post('/{id}/checkout', [ShopController::class, 'checkout']); // Employee check-out
        Route::get('/{id}/visits', [ShopController::class, 'getVisits']); // Get visit history
        Route::post('/import', [ShopController::class, 'import'])->middleware('role:admin,manager'); // Bulk import
    });

    // Route management
    Route::prefix('routes')->group(function () {
        Route::get('/', [RouteController::class, 'index']); // List all
        Route::post('/', [RouteController::class, 'store'])->middleware('role:admin,manager'); // Create
        Route::get('/{id}', [RouteController::class, 'show']); // Get one
        Route::put('/{id}', [RouteController::class, 'update'])->middleware('role:admin,manager'); // Update
        Route::delete('/{id}', [RouteController::class, 'destroy'])->middleware('role:admin'); // Delete
        Route::post('/{id}/assign', [RouteController::class, 'assignToEmployee'])->middleware('role:admin,manager'); // Assign to employee
        Route::get('/{id}/progress', [RouteController::class, 'getProgress']); // Get route progress
        Route::get('/employee/{employeeId}/today', [RouteController::class, 'getTodayRoutes']); // Get today's routes for employee
    });

    // GPS tracking
    Route::prefix('gps')->group(function () {
        Route::post('/log', [GPSController::class, 'log']); // Log GPS location
        Route::post('/log-batch', [GPSController::class, 'logBatch']); // Batch log for efficiency
        Route::get('/trail/{employeeId}', [GPSController::class, 'getTrail']); // Get GPS trail
        Route::get('/last-location/{employeeId}', [GPSController::class, 'getLastLocation']); // Get last location
        Route::delete('/cleanup', [GPSController::class, 'cleanup'])->middleware('role:admin'); // Cleanup old logs
    });

    // Geofencing
    Route::prefix('geofence')->group(function () {
        Route::post('/check', [GeofenceController::class, 'check']); // Check if employee in geofence
        Route::post('/entry', [GeofenceController::class, 'handleEntry']); // Handle geofence entry
        Route::post('/exit', [GeofenceController::class, 'handleExit']); // Handle geofence exit
        Route::get('/nearby-shops', [GeofenceController::class, 'getNearbyShops']); // Get nearby shops
    });

    // Attendance
    Route::prefix('attendance')->group(function () {
        Route::post('/login', [AuthController::class, 'clockIn']); // Clock in
        Route::post('/logout', [AuthController::class, 'clockOut']); // Clock out
        Route::get('/today', [AuthController::class, 'getTodayAttendance']); // Get today's attendance
        Route::get('/history', [AuthController::class, 'getAttendanceHistory']); // Get attendance history
    });

    // Offline sync
    Route::prefix('sync')->group(function () {
        Route::post('/bulk', [SyncController::class, 'bulkSync']); // Bulk sync offline data
        Route::post('/gps', [SyncController::class, 'syncGPS']); // Sync GPS logs
        Route::post('/visits', [SyncController::class, 'syncVisits']); // Sync shop visits
        Route::get('/status', [SyncController::class, 'getSyncStatus']); // Get sync status
        Route::post('/resolve-conflicts', [SyncController::class, 'resolveConflicts']); // Resolve sync conflicts
    });

    // Reports
    Route::prefix('reports')->group(function () {
        Route::get('/employee-activity', [ReportController::class, 'employeeActivity']); // Employee activity report
        Route::get('/route-completion', [ReportController::class, 'routeCompletion']); // Route completion report
        Route::get('/shop-visits', [ReportController::class, 'shopVisits']); // Shop visits report
        Route::get('/attendance', [ReportController::class, 'attendance']); // Attendance report
        Route::get('/gps-trail', [ReportController::class, 'gpsTrail']); // GPS trail report
        Route::get('/summary', [ReportController::class, 'summary']); // Summary dashboard
        Route::post('/export-csv', [ReportController::class, 'exportCSV']); // Export to CSV
        Route::post('/export-pdf', [ReportController::class, 'exportPDF']); // Export to PDF
    });

    // Notifications
    Route::prefix('notifications')->group(function () {
        Route::get('/', [NotificationController::class, 'index']); // List notifications
        Route::get('/unread', [NotificationController::class, 'unread']); // Unread notifications
        Route::post('/{id}/read', [NotificationController::class, 'markAsRead']); // Mark as read
        Route::post('/read-all', [NotificationController::class, 'markAllAsRead']); // Mark all as read
        Route::delete('/{id}', [NotificationController::class, 'destroy']); // Delete notification
    });

    // Dashboard (admin)
    Route::prefix('dashboard')->middleware('role:admin,manager')->group(function () {
        Route::get('/overview', [DashboardController::class, 'overview']); // Dashboard overview
        Route::get('/live-tracking', [DashboardController::class, 'liveTracking']); // Live employee locations
        Route::get('/stats', [DashboardController::class, 'stats']); // Statistics
        Route::get('/alerts', [DashboardController::class, 'alerts']); // System alerts
    });

    // Settings
    Route::prefix('settings')->middleware('role:admin')->group(function () {
        Route::get('/', [DashboardController::class, 'getSettings']); // Get all settings
        Route::put('/', [DashboardController::class, 'updateSettings']); // Update settings
    });
});

// Health check endpoint (public)
Route::get('/health', function () {
    return response()->json([
        'status' => 'ok',
        'timestamp' => now(),
        'service' => 'Employee Tracking API'
    ]);
});

// Version endpoint
Route::get('/version', function () {
    return response()->json([
        'version' => '1.0.0',
        'laravel' => app()->version(),
        'php' => phpversion()
    ]);
});
