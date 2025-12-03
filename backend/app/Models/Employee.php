<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Illuminate\Database\Eloquent\SoftDeletes;
use Tymon\JWTAuth\Contracts\JWTSubject;

class Employee extends Authenticatable implements JWTSubject
{
    use HasFactory, Notifiable, SoftDeletes;

    /**
     * The table associated with the model.
     *
     * @var string
     */
    protected $table = 'employees';

    /**
     * The attributes that are mass assignable.
     *
     * @var array<int, string>
     */
    protected $fillable = [
        'name',
        'email',
        'password_hash',
        'phone',
        'role',
        'status',
        'device_token',
        'last_login',
        'last_logout',
        'last_gps_update',
    ];

    /**
     * The attributes that should be hidden for serialization.
     *
     * @var array<int, string>
     */
    protected $hidden = [
        'password_hash',
        'device_token',
    ];

    /**
     * The attributes that should be cast.
     *
     * @var array<string, string>
     */
    protected $casts = [
        'last_login' => 'datetime',
        'last_logout' => 'datetime',
        'last_gps_update' => 'datetime',
        'created_at' => 'datetime',
        'updated_at' => 'datetime',
        'deleted_at' => 'datetime',
    ];

    /**
     * Get the password for authentication.
     */
    public function getAuthPassword()
    {
        return $this->password_hash;
    }

    /**
     * Get the identifier that will be stored in the JWT.
     *
     * @return mixed
     */
    public function getJWTIdentifier()
    {
        return $this->getKey();
    }

    /**
     * Return a key value array, containing any custom claims to be added to the JWT.
     *
     * @return array
     */
    public function getJWTCustomClaims()
    {
        return [
            'role' => $this->role,
            'email' => $this->email,
            'name' => $this->name,
        ];
    }

    /**
     * Check if employee has a specific role
     */
    public function hasRole(string $role): bool
    {
        return $this->role === $role;
    }

    /**
     * Check if employee has any of the given roles
     */
    public function hasAnyRole(array $roles): bool
    {
        return in_array($this->role, $roles);
    }

    /**
     * Get the routes assigned to this employee
     */
    public function routes()
    {
        return $this->belongsToMany(Route::class, 'employee_routes')
            ->withPivot('assigned_date', 'status', 'started_at', 'completed_at', 'notes')
            ->withTimestamps();
    }

    /**
     * Get GPS logs for this employee
     */
    public function gpsLogs()
    {
        return $this->hasMany(EmployeeGPSLog::class, 'employee_id');
    }

    /**
     * Get shop visits for this employee
     */
    public function shopVisits()
    {
        return $this->hasMany(ShopVisit::class, 'employee_id');
    }

    /**
     * Get attendance logs for this employee
     */
    public function attendanceLogs()
    {
        return $this->hasMany(AttendanceLog::class, 'employee_id');
    }

    /**
     * Get notifications for this employee
     */
    public function notifications()
    {
        return $this->hasMany(Notification::class, 'employee_id');
    }

    /**
     * Get last known location
     */
    public function lastLocation()
    {
        return $this->hasOne(EmployeeGPSLog::class, 'employee_id')
            ->latestOfMany('timestamp');
    }

    /**
     * Get today's attendance
     */
    public function todayAttendance()
    {
        return $this->hasOne(AttendanceLog::class, 'employee_id')
            ->whereDate('login_time', today())
            ->latest();
    }

    /**
     * Scope: Active employees only
     */
    public function scopeActive($query)
    {
        return $query->where('status', 'active');
    }

    /**
     * Scope: Filter by role
     */
    public function scopeRole($query, $role)
    {
        return $query->where('role', $role);
    }

    /**
     * Scope: Currently logged in (no logout time today)
     */
    public function scopeLoggedIn($query)
    {
        return $query->whereHas('attendanceLogs', function ($q) {
            $q->whereDate('login_time', today())
              ->whereNull('logout_time');
        });
    }
}
