<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Shop;
use App\Models\ShopVisit;
use App\Models\EmployeeRoute;
use App\Services\GeofenceService;
use App\Services\NotificationService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Facades\DB;

class GeofenceController extends Controller
{
    protected $geofenceService;
    protected $notificationService;

    public function __construct(GeofenceService $geofenceService, NotificationService $notificationService)
    {
        $this->geofenceService = $geofenceService;
        $this->notificationService = $notificationService;
    }

    /**
     * Check if employee is within any shop's geofence
     */
    public function check(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'latitude' => 'required|numeric|between:-90,90',
            'longitude' => 'required|numeric|between:-180,180',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'errors' => $validator->errors()
            ], 422);
        }

        $employee = auth()->user();

        // Get today's assigned shops
        $todayRoutes = $employee->routes()
            ->wherePivot('assigned_date', today())
            ->with('shops')
            ->get();

        $assignedShopIds = [];
        foreach ($todayRoutes as $route) {
            $assignedShopIds = array_merge($assignedShopIds, $route->shops->pluck('id')->toArray());
        }

        // Check which shops the employee is near
        $nearbyShops = Shop::active()
            ->whereIn('id', $assignedShopIds)
            ->get()
            ->filter(function ($shop) use ($request) {
                return $shop->isWithinGeofence($request->latitude, $request->longitude);
            })
            ->values();

        return response()->json([
            'success' => true,
            'data' => [
                'is_within_geofence' => $nearbyShops->isNotEmpty(),
                'nearby_shops' => $nearbyShops,
                'count' => $nearbyShops->count(),
            ]
        ], 200);
    }

    /**
     * Handle geofence entry (automatic check-in)
     */
    public function handleEntry(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'shop_id' => 'required|exists:shops,id',
            'latitude' => 'required|numeric|between:-90,90',
            'longitude' => 'required|numeric|between:-180,180',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'errors' => $validator->errors()
            ], 422);
        }

        $employee = auth()->user();
        $shop = Shop::find($request->shop_id);

        // Verify employee is within geofence
        if (!$shop->isWithinGeofence($request->latitude, $request->longitude)) {
            return response()->json([
                'success' => false,
                'message' => 'You are not within the shop geofence'
            ], 400);
        }

        // Check if already checked in at this shop today
        $existingVisit = ShopVisit::where('employee_id', $employee->id)
            ->where('shop_id', $shop->id)
            ->whereDate('arrival_time', today())
            ->where('status', 'checked_in')
            ->first();

        if ($existingVisit) {
            return response()->json([
                'success' => false,
                'message' => 'Already checked in at this shop'
            ], 400);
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
                'arrival_latitude' => $request->latitude,
                'arrival_longitude' => $request->longitude,
                'visit_type' => $employeeRoute ? 'scheduled' : 'unscheduled',
                'status' => 'checked_in',
            ]);

            // Update route status if it was pending
            if ($employeeRoute && $employeeRoute->status === 'pending') {
                $employeeRoute->update([
                    'status' => 'in_progress',
                    'started_at' => now()
                ]);
            }

            // Send notification
            $this->notificationService->sendShopCheckInNotification($employee, $shop);

            DB::commit();

            return response()->json([
                'success' => true,
                'message' => 'Checked in successfully',
                'data' => $visit
            ], 201);
        } catch (\Exception $e) {
            DB::rollBack();
            
            return response()->json([
                'success' => false,
                'message' => 'Failed to check in',
                'error' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Handle geofence exit (automatic check-out)
     */
    public function handleExit(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'shop_id' => 'required|exists:shops,id',
            'latitude' => 'required|numeric|between:-90,90',
            'longitude' => 'required|numeric|between:-180,180',
            'notes' => 'nullable|string',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'errors' => $validator->errors()
            ], 422);
        }

        $employee = auth()->user();

        // Find active visit
        $visit = ShopVisit::where('employee_id', $employee->id)
            ->where('shop_id', $request->shop_id)
            ->where('status', 'checked_in')
            ->whereNull('departure_time')
            ->latest()
            ->first();

        if (!$visit) {
            return response()->json([
                'success' => false,
                'message' => 'No active check-in found for this shop'
            ], 404);
        }

        try {
            DB::beginTransaction();

            // Update visit with departure info
            $visit->update([
                'departure_time' => now(),
                'departure_latitude' => $request->latitude,
                'departure_longitude' => $request->longitude,
                'status' => 'checked_out',
                'notes' => $request->notes ?? $visit->notes,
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

                    // Send route completion notification
                    $this->notificationService->sendRouteCompletionNotification($employee, $employeeRoute->route);
                }
            }

            // Send check-out notification
            $shop = Shop::find($request->shop_id);
            $this->notificationService->sendShopCheckOutNotification($employee, $shop, $visit->duration_minutes);

            DB::commit();

            return response()->json([
                'success' => true,
                'message' => 'Checked out successfully',
                'data' => $visit
            ], 200);
        } catch (\Exception $e) {
            DB::rollBack();
            
            return response()->json([
                'success' => false,
                'message' => 'Failed to check out',
                'error' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get nearby shops based on current location
     */
    public function getNearbyShops(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'latitude' => 'required|numeric|between:-90,90',
            'longitude' => 'required|numeric|between:-180,180',
            'radius' => 'nullable|integer|min:100|max:5000', // in meters
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'errors' => $validator->errors()
            ], 422);
        }

        $radius = $request->radius ?? 1000; // Default 1km

        $nearbyShops = Shop::active()
            ->nearby($request->latitude, $request->longitude, $radius)
            ->get();

        return response()->json([
            'success' => true,
            'data' => [
                'shops' => $nearbyShops,
                'count' => $nearbyShops->count(),
                'radius_meters' => $radius,
            ]
        ], 200);
    }
}
