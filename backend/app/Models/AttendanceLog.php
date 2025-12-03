<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class AttendanceLog extends Model
{
    use HasFactory;

    /**
     * The table associated with the model.
     *
     * @var string
     */
    protected $table = 'attendance_logs';

    /**
     * The attributes that are mass assignable.
     *
     * @var array<int, string>
     */
    protected $fillable = [
        'employee_id',
        'login_time',
        'logout_time',
        'login_latitude',
        'login_longitude',
        'logout_latitude',
        'logout_longitude',
        'device_info',
    ];

    /**
     * The attributes that should be cast.
     *
     * @var array<string, string>
     */
    protected $casts = [
        'login_time' => 'datetime',
        'logout_time' => 'datetime',
        'login_latitude' => 'decimal:8',
        'login_longitude' => 'decimal:8',
        'logout_latitude' => 'decimal:8',
        'logout_longitude' => 'decimal:8',
        'created_at' => 'datetime',
        'updated_at' => 'datetime',
    ];

    /**
     * The accessors to append to the model's array form.
     *
     * @var array
     */
    protected $appends = ['work_duration_hours'];

    /**
     * Get work duration in hours
     */
    public function getWorkDurationHoursAttribute()
    {
        if ($this->login_time && $this->logout_time) {
            return round($this->login_time->diffInMinutes($this->logout_time) / 60, 2);
        }
        return null;
    }

    /**
     * Get the employee
     */
    public function employee()
    {
        return $this->belongsTo(Employee::class, 'employee_id');
    }

    /**
     * Scope: Today's attendance
     */
    public function scopeToday($query)
    {
        return $query->whereDate('login_time', today());
    }

    /**
     * Scope: By date range
     */
    public function scopeDateRange($query, $startDate, $endDate)
    {
        return $query->whereBetween('login_time', [$startDate, $endDate]);
    }

    /**
     * Scope: Currently active (logged in, not logged out)
     */
    public function scopeActive($query)
    {
        return $query->whereNull('logout_time');
    }
}
