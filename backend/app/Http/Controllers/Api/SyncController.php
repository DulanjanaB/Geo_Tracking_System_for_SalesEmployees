<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\EmployeeGPSLog;
use App\Models\ShopVisit;
use App\Models\AttendanceLog;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

class SyncController extends Controller
{
    /**
     * Bulk sync offline data from mobile app
     * Accepts GPS logs, shop visits, and other data
     */
    public function bulkSync(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'gps_logs' => 'nullable|array',
            'gps_logs.*.latitude' => 'required|numeric',
            'gps_logs.*.longitude' => 'required|numeric',
            'gps_logs.*.timestamp' => 'required|date',
            'shop_visits' => 'nullable|array',
            'shop_visits.*.shop_id' => 'required|exists:shops,id',
            'shop_visits.*.arrival_time' => 'required|date',
            'last_sync_timestamp' => 'nullable|date',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'errors' => $validator->errors()
            ], 422);
        }

        $employee = auth()->user();
        $results = [
            'gps_logs_synced' => 0,
            'shop_visits_synced' => 0,
            'errors' => [],
        ];

        try {
            DB::beginTransaction();

            // Sync GPS logs
            if ($request->has('gps_logs') && !empty($request->gps_logs)) {
                $gpsResults = $this->syncGPSLogs($employee->id, $request->gps_logs);
                $results['gps_logs_synced'] = $gpsResults['count'];
                $results['errors'] = array_merge($results['errors'], $gpsResults['errors']);
            }

            // Sync shop visits
            if ($request->has('shop_visits') && !empty($request->shop_visits)) {
                $visitResults = $this->syncShopVisits($employee->id, $request->shop_visits);
                $results['shop_visits_synced'] = $visitResults['count'];
                $results['errors'] = array_merge($results['errors'], $visitResults['errors']);
            }

            DB::commit();

            return response()->json([
                'success' => true,
                'message' => 'Data synced successfully',
                'data' => $results,
                'synced_at' => now()
            ], 200);
        } catch (\Exception $e) {
            DB::rollBack();
            Log::error('Bulk sync failed: ' . $e->getMessage());

            return response()->json([
                'success' => false,
                'message' => 'Sync failed',
                'error' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Sync GPS logs from offline storage
     */
    public function syncGPS(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'locations' => 'required|array|min:1',
            'locations.*.latitude' => 'required|numeric',
            'locations.*.longitude' => 'required|numeric',
            'locations.*.timestamp' => 'required|date',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'errors' => $validator->errors()
            ], 422);
        }

        $employee = auth()->user();

        try {
            $results = $this->syncGPSLogs($employee->id, $request->locations);

            return response()->json([
                'success' => true,
                'message' => 'GPS logs synced successfully',
                'data' => $results
            ], 200);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'GPS sync failed',
                'error' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Sync shop visits from offline storage
     */
    public function syncVisits(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'visits' => 'required|array|min:1',
            'visits.*.shop_id' => 'required|exists:shops,id',
            'visits.*.arrival_time' => 'required|date',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'errors' => $validator->errors()
            ], 422);
        }

        $employee = auth()->user();

        try {
            $results = $this->syncShopVisits($employee->id, $request->visits);

            return response()->json([
                'success' => true,
                'message' => 'Shop visits synced successfully',
                'data' => $results
            ], 200);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Visits sync failed',
                'error' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get sync status for employee
     */
    public function getSyncStatus(Request $request)
    {
        $employee = auth()->user();

        $lastGPSLog = EmployeeGPSLog::where('employee_id', $employee->id)
            ->orderBy('timestamp', 'desc')
            ->first();

        $lastVisit = ShopVisit::where('employee_id', $employee->id)
            ->orderBy('arrival_time', 'desc')
            ->first();

        return response()->json([
            'success' => true,
            'data' => [
                'employee_id' => $employee->id,
                'last_gps_sync' => $lastGPSLog ? $lastGPSLog->created_at : null,
                'last_visit_sync' => $lastVisit ? $lastVisit->created_at : null,
                'last_updated' => $employee->last_gps_update,
            ]
        ], 200);
    }

    /**
     * Resolve sync conflicts (server wins strategy)
     */
    public function resolveConflicts(Request $request)
    {
        // In this implementation, server data always wins
        // Could be enhanced with more sophisticated conflict resolution

        return response()->json([
            'success' => true,
            'message' => 'Conflicts resolved using server-wins strategy',
            'strategy' => 'server_wins'
        ], 200);
    }

    /**
     * Internal helper: Sync GPS logs
     */
    protected function syncGPSLogs($employeeId, $locations)
    {
        $count = 0;
        $errors = [];
        $now = now();

        $logsData = [];

        foreach ($locations as $index => $location) {
            try {
                // Check for duplicates (same employee, timestamp within 1 second)
                $exists = EmployeeGPSLog::where('employee_id', $employeeId)
                    ->whereBetween('timestamp', [
                        \Carbon\Carbon::parse($location['timestamp'])->subSecond(),
                        \Carbon\Carbon::parse($location['timestamp'])->addSecond()
                    ])
                    ->exists();

                if (!$exists) {
                    $logsData[] = [
                        'employee_id' => $employeeId,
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
                    $count++;
                }
            } catch (\Exception $e) {
                $errors[] = "GPS log index {$index}: " . $e->getMessage();
            }
        }

        // Bulk insert
        if (!empty($logsData)) {
            EmployeeGPSLog::insert($logsData);
        }

        return [
            'count' => $count,
            'errors' => $errors
        ];
    }

    /**
     * Internal helper: Sync shop visits
     */
    protected function syncShopVisits($employeeId, $visits)
    {
        $count = 0;
        $errors = [];

        foreach ($visits as $index => $visit) {
            try {
                // Check for duplicates
                $exists = ShopVisit::where('employee_id', $employeeId)
                    ->where('shop_id', $visit['shop_id'])
                    ->whereBetween('arrival_time', [
                        \Carbon\Carbon::parse($visit['arrival_time'])->subMinute(),
                        \Carbon\Carbon::parse($visit['arrival_time'])->addMinute()
                    ])
                    ->exists();

                if (!$exists) {
                    ShopVisit::create([
                        'employee_id' => $employeeId,
                        'shop_id' => $visit['shop_id'],
                        'route_id' => $visit['route_id'] ?? null,
                        'employee_route_id' => $visit['employee_route_id'] ?? null,
                        'arrival_time' => $visit['arrival_time'],
                        'departure_time' => $visit['departure_time'] ?? null,
                        'arrival_latitude' => $visit['arrival_latitude'] ?? null,
                        'arrival_longitude' => $visit['arrival_longitude'] ?? null,
                        'departure_latitude' => $visit['departure_latitude'] ?? null,
                        'departure_longitude' => $visit['departure_longitude'] ?? null,
                        'visit_type' => $visit['visit_type'] ?? 'scheduled',
                        'status' => $visit['status'] ?? 'checked_in',
                        'notes' => $visit['notes'] ?? 'Synced from offline',
                        'is_synced' => true,
                    ]);
                    $count++;
                }
            } catch (\Exception $e) {
                $errors[] = "Shop visit index {$index}: " . $e->getMessage();
            }
        }

        return [
            'count' => $count,
            'errors' => $errors
        ];
    }
}
