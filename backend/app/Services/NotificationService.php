<?php

namespace App\Services;

use App\Models\Employee;
use App\Models\Shop;
use App\Models\Route;
use App\Models\Notification;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Http;

class NotificationService
{
    /**
     * Send push notification via Firebase Cloud Messaging
     */
    public function sendPushNotification($deviceToken, $title, $body, $data = [])
    {
        $fcmServerKey = config('services.fcm.server_key') ?? env('FCM_SERVER_KEY');

        if (empty($fcmServerKey) || empty($deviceToken)) {
            Log::warning('FCM not configured or device token missing');
            return false;
        }

        try {
            $response = Http::withHeaders([
                'Authorization' => 'key=' . $fcmServerKey,
                'Content-Type' => 'application/json',
            ])->post('https://fcm.googleapis.com/fcm/send', [
                'to' => $deviceToken,
                'notification' => [
                    'title' => $title,
                    'body' => $body,
                    'sound' => 'default',
                    'badge' => '1',
                ],
                'data' => $data,
                'priority' => 'high',
            ]);

            return $response->successful();
        } catch (\Exception $e) {
            Log::error('FCM push notification failed: ' . $e->getMessage());
            return false;
        }
    }

    /**
     * Store notification in database
     */
    public function storeNotification($employeeId, $title, $body, $type = 'info', $data = [])
    {
        return Notification::create([
            'employee_id' => $employeeId,
            'title' => $title,
            'body' => $body,
            'type' => $type,
            'data' => json_encode($data),
            'is_read' => false,
        ]);
    }

    /**
     * Send shop check-in notification
     */
    public function sendShopCheckInNotification($employee, $shop)
    {
        $title = 'Shop Check-In';
        $body = "You have checked in at {$shop->name}";
        $data = [
            'type' => 'shop_checkin',
            'shop_id' => $shop->id,
            'shop_name' => $shop->name,
        ];

        // Store in database
        $this->storeNotification($employee->id, $title, $body, 'shop', $data);

        // Send push notification
        if ($employee->device_token) {
            $this->sendPushNotification($employee->device_token, $title, $body, $data);
        }
    }

    /**
     * Send shop check-out notification
     */
    public function sendShopCheckOutNotification($employee, $shop, $durationMinutes = null)
    {
        $title = 'Shop Check-Out';
        $body = "You have checked out from {$shop->name}";
        
        if ($durationMinutes) {
            $body .= " (Duration: {$durationMinutes} minutes)";
        }

        $data = [
            'type' => 'shop_checkout',
            'shop_id' => $shop->id,
            'shop_name' => $shop->name,
            'duration_minutes' => $durationMinutes,
        ];

        // Store in database
        $this->storeNotification($employee->id, $title, $body, 'shop', $data);

        // Send push notification
        if ($employee->device_token) {
            $this->sendPushNotification($employee->device_token, $title, $body, $data);
        }
    }

    /**
     * Send route assignment notification
     */
    public function sendRouteAssignmentNotification($employee, $route, $assignedDate)
    {
        $title = 'New Route Assigned';
        $body = "You have been assigned '{$route->name}' for {$assignedDate->format('M d, Y')}";
        
        $data = [
            'type' => 'route_assigned',
            'route_id' => $route->id,
            'route_name' => $route->name,
            'assigned_date' => $assignedDate->format('Y-m-d'),
        ];

        // Store in database
        $this->storeNotification($employee->id, $title, $body, 'route', $data);

        // Send push notification
        if ($employee->device_token) {
            $this->sendPushNotification($employee->device_token, $title, $body, $data);
        }
    }

    /**
     * Send route completion notification
     */
    public function sendRouteCompletionNotification($employee, $route)
    {
        $title = 'Route Completed!';
        $body = "Congratulations! You have completed '{$route->name}'";
        
        $data = [
            'type' => 'route_completed',
            'route_id' => $route->id,
            'route_name' => $route->name,
        ];

        // Store in database
        $this->storeNotification($employee->id, $title, $body, 'route', $data);

        // Send push notification
        if ($employee->device_token) {
            $this->sendPushNotification($employee->device_token, $title, $body, $data);
        }
    }

    /**
     * Send route reminder notification
     */
    public function sendRouteReminderNotification($employee, $route)
    {
        $title = 'Route Reminder';
        $body = "Don't forget to complete your route: {$route->name}";
        
        $data = [
            'type' => 'route_reminder',
            'route_id' => $route->id,
            'route_name' => $route->name,
        ];

        // Store in database
        $this->storeNotification($employee->id, $title, $body, 'route', $data);

        // Send push notification
        if ($employee->device_token) {
            $this->sendPushNotification($employee->device_token, $title, $body, $data);
        }
    }

    /**
     * Send alert notification (for admins)
     */
    public function sendAlertNotification($employee, $alertTitle, $alertMessage)
    {
        $data = [
            'type' => 'alert',
            'message' => $alertMessage,
        ];

        // Store in database
        $this->storeNotification($employee->id, $alertTitle, $alertMessage, 'alert', $data);

        // Send push notification
        if ($employee->device_token) {
            $this->sendPushNotification($employee->device_token, $alertTitle, $alertMessage, $data);
        }
    }

    /**
     * Broadcast to all employees with specific role
     */
    public function broadcastToRole($role, $title, $body, $type = 'info', $data = [])
    {
        $employees = Employee::where('role', $role)
            ->where('status', 'active')
            ->whereNotNull('device_token')
            ->get();

        foreach ($employees as $employee) {
            $this->storeNotification($employee->id, $title, $body, $type, $data);
            $this->sendPushNotification($employee->device_token, $title, $body, $data);
        }
    }

    /**
     * Broadcast to all active employees
     */
    public function broadcastToAll($title, $body, $type = 'info', $data = [])
    {
        $employees = Employee::where('status', 'active')
            ->whereNotNull('device_token')
            ->get();

        foreach ($employees as $employee) {
            $this->storeNotification($employee->id, $title, $body, $type, $data);
            $this->sendPushNotification($employee->device_token, $title, $body, $data);
        }
    }
}
