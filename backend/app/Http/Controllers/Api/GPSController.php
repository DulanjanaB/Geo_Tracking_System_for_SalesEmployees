<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\EmployeeGPSLog;
use App\Models\Employee;
use App\Services\GeofenceService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Facades\DB;

class GPSController extends Controller
{
    protected $geofenceService;

    public function __construct(GeofenceService $geofenceService)
    {
        $this->geofenceService = $geofenceService;
    }

    /**
     * Log single GPS location
     */
    public function log(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'latitude' => 'required|numeric|between:-90,90',
            'longitude' => 'required|numeric|between:-180,180',
            'accuracy' => 'nullable|numeric',
            'altitude' => 'nullable|numeric',
            'speed' => 'nullable|numeric',
            'bearing' => 'nullable|numeric',
            'timestamp' => 'nullable|date',
            'device_info' => 'nullable|string',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validation error',
                'errors' => $validator->errors()
            ], 422);
        }

        $employee = auth()->user();

        try {
            $gpsLog = EmployeeGPSLog::create([
                'employee_id' => $employee->id,
                'latitude' => $request->latitude,
                'longitude' => $request->longitude,
                'accuracy' => $request->accuracy,
                'altitude' => $request->altitude,
                'speed' => $request->speed,
                'bearing' => $request->bearing,
                'timestamp' => $request->timestamp ?? now(),
                'is_synced' => true,
                'device_info' => $request->device_info,
                'created_at' => now(),
            ]);

            // Update employee's last GPS update time
            $employee->update(['last_gps_update' => now()]);

            // Check for geofence events (async in production)
            $this->geofenceService->checkGeofenceEvents($employee->id, $request->latitude, $request->longitude);

            return response()->json([
                'success' => true,
                'message' => 'GPS location logged successfully',
                'data' => $gpsLog
            ], 201);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Failed to log GPS location',
                'error' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Log batch GPS locations (for offline sync)
     */
    public function logBatch(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'locations' => 'required|array|min:1|max:100',
            'locations.*.latitude' => 'required|numeric|between:-90,90',
            'locations.*.longitude' => 'required|numeric|between:-180,180',
            'locations.*.accuracy' => 'nullable|numeric',
            'locations.*.altitude' => 'nullable|numeric',
            'locations.*.speed' => 'nullable|numeric',
            'locations.*.bearing' => 'nullable|numeric',
            'locations.*.timestamp' => 'required|date',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validation error',
                'errors' => $validator->errors()
            ], 422);
        }

        $employee = auth()->user();

        try {
            DB::beginTransaction();

            $logsData = [];
            $now = now();

            foreach ($request->locations as $location) {
                $logsData[] = [
                    'employee_id' => $employee->id,
                    'latitude' => $location['latitude'],
                    'longitude' => $location['longitude'],
                    'accuracy' => $location['accuracy'] ?? null,
                    'altitude' => $location['altitude'] ?? null,
                    'speed' => $location['speed'] ?? null,
                    'bearing' => $location['bearing'] ?? null,
                    'timestamp' => $location['timestamp'],
                    'is_synced' => true,
                    'device_info' => $location['device_info'] ?? null,
                    'created_at' => $now,
                ];
            }

            // Bulk insert for better performance
            EmployeeGPSLog::insert($logsData);

            // Update employee's last GPS update time
            $employee->update(['last_gps_update' => now()]);

            DB::commit();

            return response()->json([
                'success' => true,
                'message' => 'GPS locations logged successfully',
                'data' => [
                    'count' => count($logsData),
                    'synced_at' => $now
                ]
            ], 201);
        } catch (\Exception $e) {
            DB::rollBack();
            
            return response()->json([
                'success' => false,
                'message' => 'Failed to log GPS locations',
                'error' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get GPS trail for an employee
     */
    public function getTrail(Request $request, $employeeId)
    {
        $validator = Validator::make($request->all(), [
            'start_date' => 'required|date',
            'end_date' => 'required|date|after_or_equal:start_date',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'errors' => $validator->errors()
            ], 422);
        }

        // Check authorization
        $currentEmployee = auth()->user();
        if ($currentEmployee->role === 'employee' && $currentEmployee->id != $employeeId) {
            return response()->json([
                'success' => false,
                'message' => 'Unauthorized access'
            ], 403);
        }

        $gpsLogs = EmployeeGPSLog::where('employee_id', $employeeId)
            ->dateRange($request->start_date, $request->end_date)
            ->orderBy('timestamp', 'asc')
            ->get(['latitude', 'longitude', 'accuracy', 'speed', 'timestamp']);

        return response()->json([
            'success' => true,
            'data' => [
                'employee_id' => $employeeId,
                'trail' => $gpsLogs,
                'total_points' => $gpsLogs->count(),
            ]
        ], 200);
    }

    /**
     * Get last known location for an employee
     */
    public function getLastLocation($employeeId)
    {
        // Check authorization
        $currentEmployee = auth()->user();
        if ($currentEmployee->role === 'employee' && $currentEmployee->id != $employeeId) {
            return response()->json([
                'success' => false,
                'message' => 'Unauthorized access'
            ], 403);
        }

        $employee = Employee::find($employeeId);

        if (!$employee) {
            return response()->json([
                'success' => false,
                'message' => 'Employee not found'
            ], 404);
        }

        $lastLocation = EmployeeGPSLog::where('employee_id', $employeeId)
            ->orderBy('timestamp', 'desc')
            ->first();

        return response()->json([
            'success' => true,
            'data' => [
                'employee' => [
                    'id' => $employee->id,
                    'name' => $employee->name,
                    'email' => $employee->email,
                ],
                'last_location' => $lastLocation,
                'last_updated' => $employee->last_gps_update,
            ]
        ], 200);
    }

    /**
     * Cleanup old GPS logs (admin only)
     * Deletes logs older than specified days
     */
    public function cleanup(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'days' => 'required|integer|min:30',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'errors' => $validator->errors()
            ], 422);
        }

        $cutoffDate = now()->subDays($request->days);

        $deletedCount = EmployeeGPSLog::where('timestamp', '<', $cutoffDate)->delete();

        return response()->json([
            'success' => true,
            'message' => 'GPS logs cleaned up successfully',
            'data' => [
                'deleted_count' => $deletedCount,
                'cutoff_date' => $cutoffDate
            ]
        ], 200);
    }
}
