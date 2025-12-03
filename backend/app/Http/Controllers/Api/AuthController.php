<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Employee;
use App\Models\AttendanceLog;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Validator;
use Tymon\JWTAuth\Facades\JWTAuth;
use Illuminate\Support\Facades\Password;
use Illuminate\Support\Str;

class AuthController extends Controller
{
    /**
     * Login employee and return JWT token
     */
    public function login(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'email' => 'required|email',
            'password' => 'required|string|min:6',
            'device_token' => 'nullable|string',
            'latitude' => 'nullable|numeric',
            'longitude' => 'nullable|numeric',
            'device_info' => 'nullable|string',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validation error',
                'errors' => $validator->errors()
            ], 422);
        }

        $credentials = $request->only('email', 'password');

        // Find employee by email
        $employee = Employee::where('email', $request->email)->first();

        if (!$employee) {
            return response()->json([
                'success' => false,
                'message' => 'Invalid credentials'
            ], 401);
        }

        // Check if employee is active
        if ($employee->status !== 'active') {
            return response()->json([
                'success' => false,
                'message' => 'Your account is not active. Please contact administrator.'
            ], 403);
        }

        // Verify password
        if (!Hash::check($request->password, $employee->password_hash)) {
            return response()->json([
                'success' => false,
                'message' => 'Invalid credentials'
            ], 401);
        }

        // Generate JWT token
        $token = JWTAuth::fromUser($employee);

        // Update employee info
        $employee->update([
            'last_login' => now(),
            'device_token' => $request->device_token ?? $employee->device_token,
        ]);

        // Create attendance log
        if ($request->has('latitude') && $request->has('longitude')) {
            AttendanceLog::create([
                'employee_id' => $employee->id,
                'login_time' => now(),
                'login_latitude' => $request->latitude,
                'login_longitude' => $request->longitude,
                'device_info' => $request->device_info,
            ]);
        }

        return response()->json([
            'success' => true,
            'message' => 'Login successful',
            'data' => [
                'token' => $token,
                'token_type' => 'bearer',
                'expires_in' => config('jwt.ttl') * 60,
                'employee' => [
                    'id' => $employee->id,
                    'name' => $employee->name,
                    'email' => $employee->email,
                    'role' => $employee->role,
                    'phone' => $employee->phone,
                ],
            ]
        ], 200);
    }

    /**
     * Logout employee
     */
    public function logout(Request $request)
    {
        try {
            $employee = auth()->user();

            // Update logout time in attendance log
            if ($request->has('latitude') && $request->has('longitude')) {
                $todayAttendance = AttendanceLog::where('employee_id', $employee->id)
                    ->whereDate('login_time', today())
                    ->whereNull('logout_time')
                    ->latest()
                    ->first();

                if ($todayAttendance) {
                    $todayAttendance->update([
                        'logout_time' => now(),
                        'logout_latitude' => $request->latitude,
                        'logout_longitude' => $request->longitude,
                    ]);
                }
            }

            // Update employee last logout
            $employee->update(['last_logout' => now()]);

            // Invalidate token
            JWTAuth::invalidate(JWTAuth::getToken());

            return response()->json([
                'success' => true,
                'message' => 'Logout successful'
            ], 200);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Logout failed',
                'error' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Refresh JWT token
     */
    public function refresh()
    {
        try {
            $token = JWTAuth::refresh(JWTAuth::getToken());

            return response()->json([
                'success' => true,
                'data' => [
                    'token' => $token,
                    'token_type' => 'bearer',
                    'expires_in' => config('jwt.ttl') * 60,
                ]
            ], 200);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Token refresh failed',
                'error' => $e->getMessage()
            ], 401);
        }
    }

    /**
     * Get authenticated user info
     */
    public function me()
    {
        $employee = auth()->user();

        // Get today's routes
        $todayRoutes = $employee->routes()
            ->wherePivot('assigned_date', today())
            ->with('shops')
            ->get();

        // Get today's attendance
        $todayAttendance = $employee->todayAttendance;

        return response()->json([
            'success' => true,
            'data' => [
                'employee' => [
                    'id' => $employee->id,
                    'name' => $employee->name,
                    'email' => $employee->email,
                    'role' => $employee->role,
                    'phone' => $employee->phone,
                    'status' => $employee->status,
                    'last_login' => $employee->last_login,
                    'last_logout' => $employee->last_logout,
                ],
                'today_routes' => $todayRoutes,
                'today_attendance' => $todayAttendance,
            ]
        ], 200);
    }

    /**
     * Change password
     */
    public function changePassword(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'current_password' => 'required|string',
            'new_password' => 'required|string|min:8|confirmed',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'message' => 'Validation error',
                'errors' => $validator->errors()
            ], 422);
        }

        $employee = auth()->user();

        // Verify current password
        if (!Hash::check($request->current_password, $employee->password_hash)) {
            return response()->json([
                'success' => false,
                'message' => 'Current password is incorrect'
            ], 401);
        }

        // Update password
        $employee->update([
            'password_hash' => Hash::make($request->new_password)
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Password changed successfully'
        ], 200);
    }

    /**
     * Update device token for push notifications
     */
    public function updateDeviceToken(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'device_token' => 'required|string',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'errors' => $validator->errors()
            ], 422);
        }

        $employee = auth()->user();
        $employee->update(['device_token' => $request->device_token]);

        return response()->json([
            'success' => true,
            'message' => 'Device token updated successfully'
        ], 200);
    }

    /**
     * Forgot password - send reset link
     */
    public function forgotPassword(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'email' => 'required|email',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'errors' => $validator->errors()
            ], 422);
        }

        $employee = Employee::where('email', $request->email)->first();

        if (!$employee) {
            return response()->json([
                'success' => false,
                'message' => 'Email not found'
            ], 404);
        }

        // Generate reset token
        $token = Str::random(60);

        // Store in password_resets table
        \DB::table('password_resets')->updateOrInsert(
            ['email' => $request->email],
            ['token' => Hash::make($token), 'created_at' => now()]
        );

        // TODO: Send email with reset link
        // Mail::to($employee->email)->send(new PasswordResetMail($token));

        return response()->json([
            'success' => true,
            'message' => 'Password reset link sent to your email',
            'token' => $token // Remove in production, only for testing
        ], 200);
    }

    /**
     * Reset password with token
     */
    public function resetPassword(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'email' => 'required|email',
            'token' => 'required|string',
            'password' => 'required|string|min:8|confirmed',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'errors' => $validator->errors()
            ], 422);
        }

        // Verify token
        $passwordReset = \DB::table('password_resets')
            ->where('email', $request->email)
            ->first();

        if (!$passwordReset || !Hash::check($request->token, $passwordReset->token)) {
            return response()->json([
                'success' => false,
                'message' => 'Invalid reset token'
            ], 401);
        }

        // Check if token expired (24 hours)
        if (now()->diffInHours($passwordReset->created_at) > 24) {
            return response()->json([
                'success' => false,
                'message' => 'Reset token has expired'
            ], 401);
        }

        // Update password
        $employee = Employee::where('email', $request->email)->first();
        $employee->update([
            'password_hash' => Hash::make($request->password)
        ]);

        // Delete reset token
        \DB::table('password_resets')->where('email', $request->email)->delete();

        return response()->json([
            'success' => true,
            'message' => 'Password reset successful'
        ], 200);
    }

    /**
     * Clock in (attendance)
     */
    public function clockIn(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'latitude' => 'required|numeric',
            'longitude' => 'required|numeric',
            'device_info' => 'nullable|string',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'errors' => $validator->errors()
            ], 422);
        }

        $employee = auth()->user();

        // Check if already clocked in today
        $existingAttendance = AttendanceLog::where('employee_id', $employee->id)
            ->whereDate('login_time', today())
            ->whereNull('logout_time')
            ->first();

        if ($existingAttendance) {
            return response()->json([
                'success' => false,
                'message' => 'Already clocked in today'
            ], 400);
        }

        $attendance = AttendanceLog::create([
            'employee_id' => $employee->id,
            'login_time' => now(),
            'login_latitude' => $request->latitude,
            'login_longitude' => $request->longitude,
            'device_info' => $request->device_info,
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Clocked in successfully',
            'data' => $attendance
        ], 200);
    }

    /**
     * Clock out (attendance)
     */
    public function clockOut(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'latitude' => 'required|numeric',
            'longitude' => 'required|numeric',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'success' => false,
                'errors' => $validator->errors()
            ], 422);
        }

        $employee = auth()->user();

        $attendance = AttendanceLog::where('employee_id', $employee->id)
            ->whereDate('login_time', today())
            ->whereNull('logout_time')
            ->latest()
            ->first();

        if (!$attendance) {
            return response()->json([
                'success' => false,
                'message' => 'No active clock-in found'
            ], 404);
        }

        $attendance->update([
            'logout_time' => now(),
            'logout_latitude' => $request->latitude,
            'logout_longitude' => $request->longitude,
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Clocked out successfully',
            'data' => $attendance
        ], 200);
    }

    /**
     * Get today's attendance
     */
    public function getTodayAttendance()
    {
        $employee = auth()->user();

        $attendance = AttendanceLog::where('employee_id', $employee->id)
            ->whereDate('login_time', today())
            ->latest()
            ->first();

        return response()->json([
            'success' => true,
            'data' => $attendance
        ], 200);
    }

    /**
     * Get attendance history
     */
    public function getAttendanceHistory(Request $request)
    {
        $employee = auth()->user();

        $query = AttendanceLog::where('employee_id', $employee->id);

        if ($request->has('start_date') && $request->has('end_date')) {
            $query->dateRange($request->start_date, $request->end_date);
        } else {
            // Default to last 30 days
            $query->where('login_time', '>=', now()->subDays(30));
        }

        $attendance = $query->orderBy('login_time', 'desc')
            ->paginate($request->per_page ?? 15);

        return response()->json([
            'success' => true,
            'data' => $attendance
        ], 200);
    }
}
