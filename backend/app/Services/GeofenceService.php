<?php

namespace App\Services;

use App\Models\Shop;
use App\Models\ShopVisit;
use App\Models\Employee;
use App\Models\EmployeeRoute;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

class GeofenceService
{
    protected $notificationService;

    public function __construct(NotificationService $notificationService)
    {
        $this->notificationService = $notificationService;
    }

    /**
     * Check for geofence events (entry/exit) based on GPS location
     * This is called automatically when GPS location is logged
     */
    public function checkGeofenceEvents($employeeId, $latitude, $longitude)
    {
        try {
            $employee = Employee::find($employeeId);

            // Get today's assigned shops
            $todayRoutes = $employee->routes()
                ->wherePivot('assigned_date', today())
                ->with('shops')
                ->get();

            if ($todayRoutes->isEmpty()) {
                return;
            }

            $assignedShops = collect();
            foreach ($todayRoutes as $route) {
                $assignedShops = $assignedShops->merge($route->shops);
            }

            foreach ($assignedShops as $shop) {
                $distance = $shop->distanceTo($latitude, $longitude);
                $isWithinGeofence = $distance <= $shop->geofence_radius;

                // Check for entry event
                if ($isWithinGeofence) {
                    $this->handleAutomaticEntry($employee, $shop, $latitude, $longitude);
                }

                // Check for exit event
                if (!$isWithinGeofence) {
                    $this->handleAutomaticExit($employee, $shop, $latitude, $longitude);
                }
            }
        } catch (\Exception $e) {
            Log::error('Geofence check failed: ' . $e->getMessage());
        }
    }

    /**
     * Handle automatic check-in when employee enters geofence
     */
    protected function handleAutomaticEntry($employee, $shop, $latitude, $longitude)
    {
        // Check if already checked in today
        $existingVisit = ShopVisit::where('employee_id', $employee->id)
            ->where('shop_id', $shop->id)
            ->whereDate('arrival_time', today())
            ->where('status', 'checked_in')
            ->first();

        if ($existingVisit) {
            return; // Already checked in
        }

        try {
            DB::beginTransaction();

            // Find employee route for today
            $employeeRoute = EmployeeRoute::where('employee_id', $employee->id)
                ->whereDate('assigned_date', today())
                ->whereHas('route.shops', function ($query) use ($shop) {
                    $query->where('shops.id', $shop->id);
                })
                ->first();

            // Create shop visit
            $visit = ShopVisit::create([
                'employee_id' => $employee->id,
                'shop_id' => $shop->id,
                'route_id' => $employeeRoute->route_id ?? null,
                'employee_route_id' => $employeeRoute->id ?? null,
                'arrival_time' => now(),
                'arrival_latitude' => $latitude,
                'arrival_longitude' => $longitude,
                'visit_type' => $employeeRoute ? 'scheduled' : 'unscheduled',
                'status' => 'checked_in',
                'notes' => 'Automatic check-in via geofence',
            ]);

            // Update route status if pending
            if ($employeeRoute && $employeeRoute->status === 'pending') {
                $employeeRoute->update([
                    'status' => 'in_progress',
                    'started_at' => now()
                ]);
            }

            // Send notification
            $this->notificationService->sendShopCheckInNotification($employee, $shop);

            DB::commit();

            Log::info("Automatic check-in: Employee {$employee->id} at Shop {$shop->id}");
        } catch (\Exception $e) {
            DB::rollBack();
            Log::error('Automatic entry failed: ' . $e->getMessage());
        }
    }

    /**
     * Handle automatic check-out when employee exits geofence
     */
    protected function handleAutomaticExit($employee, $shop, $latitude, $longitude)
    {
        // Find active visit
        $visit = ShopVisit::where('employee_id', $employee->id)
            ->where('shop_id', $shop->id)
            ->where('status', 'checked_in')
            ->whereNull('departure_time')
            ->whereDate('arrival_time', today())
            ->latest()
            ->first();

        if (!$visit) {
            return; // No active visit
        }

        // Check if employee has been at shop for at least 5 minutes (to avoid false exits)
        if ($visit->arrival_time->diffInMinutes(now()) < 5) {
            return;
        }

        try {
            DB::beginTransaction();

            // Update visit with departure info
            $visit->update([
                'departure_time' => now(),
                'departure_latitude' => $latitude,
                'departure_longitude' => $longitude,
                'status' => 'checked_out',
                'notes' => ($visit->notes ?? '') . ' | Automatic check-out via geofence',
            ]);

            // Check if route is completed
            if ($visit->employee_route_id) {
                $employeeRoute = EmployeeRoute::find($visit->employee_route_id);
                $totalShops = $employeeRoute->route->shops()->count();
                $visitedShops = ShopVisit::where('employee_route_id', $employeeRoute->id)
                    ->where('status', 'checked_out')
                    ->distinct('shop_id')
                    ->count('shop_id');

                if ($visitedShops >= $totalShops) {
                    $employeeRoute->update([
                        'status' => 'completed',
                        'completed_at' => now()
                    ]);

                    $this->notificationService->sendRouteCompletionNotification($employee, $employeeRoute->route);
                }
            }

            // Send check-out notification
            $this->notificationService->sendShopCheckOutNotification($employee, $shop, $visit->duration_minutes);

            DB::commit();

            Log::info("Automatic check-out: Employee {$employee->id} from Shop {$shop->id}");
        } catch (\Exception $e) {
            DB::rollBack();
            Log::error('Automatic exit failed: ' . $e->getMessage());
        }
    }

    /**
     * Calculate distance between two GPS coordinates using Haversine formula
     * Returns distance in meters
     */
    public function calculateDistance($lat1, $lon1, $lat2, $lon2)
    {
        $earthRadius = 6371000; // meters

        $latFrom = deg2rad($lat1);
        $lonFrom = deg2rad($lon1);
        $latTo = deg2rad($lat2);
        $lonTo = deg2rad($lon2);

        $latDelta = $latTo - $latFrom;
        $lonDelta = $lonTo - $lonFrom;

        $a = sin($latDelta / 2) * sin($latDelta / 2) +
             cos($latFrom) * cos($latTo) *
             sin($lonDelta / 2) * sin($lonDelta / 2);
        
        $c = 2 * atan2(sqrt($a), sqrt(1 - $a));

        return $earthRadius * $c;
    }

    /**
     * Get all shops within radius of a location
     */
    public function getShopsWithinRadius($latitude, $longitude, $radiusMeters = 1000)
    {
        return Shop::active()
            ->get()
            ->filter(function ($shop) use ($latitude, $longitude, $radiusMeters) {
                $distance = $this->calculateDistance($latitude, $longitude, $shop->latitude, $shop->longitude);
                return $distance <= $radiusMeters;
            })
            ->map(function ($shop) use ($latitude, $longitude) {
                $shop->distance = $this->calculateDistance($latitude, $longitude, $shop->latitude, $shop->longitude);
                return $shop;
            })
            ->sortBy('distance')
            ->values();
    }
}
