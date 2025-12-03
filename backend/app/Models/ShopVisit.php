<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class ShopVisit extends Model
{
    use HasFactory;

    /**
     * The table associated with the model.
     *
     * @var string
     */
    protected $table = 'shop_visits';

    /**
     * The attributes that are mass assignable.
     *
     * @var array<int, string>
     */
    protected $fillable = [
        'employee_id',
        'shop_id',
        'route_id',
        'employee_route_id',
        'arrival_time',
        'departure_time',
        'arrival_latitude',
        'arrival_longitude',
        'departure_latitude',
        'departure_longitude',
        'visit_type',
        'status',
        'notes',
        'is_synced',
    ];

    /**
     * The attributes that should be cast.
     *
     * @var array<string, string>
     */
    protected $casts = [
        'arrival_time' => 'datetime',
        'departure_time' => 'datetime',
        'arrival_latitude' => 'decimal:8',
        'arrival_longitude' => 'decimal:8',
        'departure_latitude' => 'decimal:8',
        'departure_longitude' => 'decimal:8',
        'is_synced' => 'boolean',
        'created_at' => 'datetime',
        'updated_at' => 'datetime',
    ];

    /**
     * The accessors to append to the model's array form.
     *
     * @var array
     */
    protected $appends = ['duration_minutes'];

    /**
     * Get the duration in minutes
     */
    public function getDurationMinutesAttribute()
    {
        if ($this->arrival_time && $this->departure_time) {
            return $this->arrival_time->diffInMinutes($this->departure_time);
        }
        return null;
    }

    /**
     * Get the employee that made this visit
     */
    public function employee()
    {
        return $this->belongsTo(Employee::class, 'employee_id');
    }

    /**
     * Get the shop that was visited
     */
    public function shop()
    {
        return $this->belongsTo(Shop::class, 'shop_id');
    }

    /**
     * Get the route this visit was part of
     */
    public function route()
    {
        return $this->belongsTo(Route::class, 'route_id');
    }

    /**
     * Get the employee route assignment
     */
    public function employeeRoute()
    {
        return $this->belongsTo(EmployeeRoute::class, 'employee_route_id');
    }

    /**
     * Scope: Checked in only
     */
    public function scopeCheckedIn($query)
    {
        return $query->where('status', 'checked_in');
    }

    /**
     * Scope: Checked out only
     */
    public function scopeCheckedOut($query)
    {
        return $query->where('status', 'checked_out');
    }

    /**
     * Scope: By date range
     */
    public function scopeDateRange($query, $startDate, $endDate)
    {
        return $query->whereBetween('arrival_time', [$startDate, $endDate]);
    }

    /**
     * Scope: Today's visits
     */
    public function scopeToday($query)
    {
        return $query->whereDate('arrival_time', today());
    }

    /**
     * Scope: Unsynced visits
     */
    public function scopeUnsynced($query)
    {
        return $query->where('is_synced', false);
    }
}
