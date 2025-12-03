<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class EmployeeRoute extends Model
{
    use HasFactory;

    /**
     * The table associated with the model.
     *
     * @var string
     */
    protected $table = 'employee_routes';

    /**
     * The attributes that are mass assignable.
     *
     * @var array<int, string>
     */
    protected $fillable = [
        'employee_id',
        'route_id',
        'assigned_date',
        'status',
        'started_at',
        'completed_at',
        'assigned_by',
        'notes',
    ];

    /**
     * The attributes that should be cast.
     *
     * @var array<string, string>
     */
    protected $casts = [
        'assigned_date' => 'date',
        'started_at' => 'datetime',
        'completed_at' => 'datetime',
        'created_at' => 'datetime',
        'updated_at' => 'datetime',
    ];

    /**
     * Get the employee assigned to this route
     */
    public function employee()
    {
        return $this->belongsTo(Employee::class, 'employee_id');
    }

    /**
     * Get the route
     */
    public function route()
    {
        return $this->belongsTo(Route::class, 'route_id');
    }

    /**
     * Get the admin who assigned this route
     */
    public function assignedBy()
    {
        return $this->belongsTo(Employee::class, 'assigned_by');
    }

    /**
     * Get shop visits for this route assignment
     */
    public function shopVisits()
    {
        return $this->hasMany(ShopVisit::class, 'employee_route_id');
    }

    /**
     * Scope: Pending routes
     */
    public function scopePending($query)
    {
        return $query->where('status', 'pending');
    }

    /**
     * Scope: In progress routes
     */
    public function scopeInProgress($query)
    {
        return $query->where('status', 'in_progress');
    }

    /**
     * Scope: Completed routes
     */
    public function scopeCompleted($query)
    {
        return $query->where('status', 'completed');
    }

    /**
     * Scope: Today's routes
     */
    public function scopeToday($query)
    {
        return $query->whereDate('assigned_date', today());
    }

    /**
     * Scope: By date range
     */
    public function scopeDateRange($query, $startDate, $endDate)
    {
        return $query->whereBetween('assigned_date', [$startDate, $endDate]);
    }

    /**
     * Calculate route progress percentage
     */
    public function getProgressAttribute()
    {
        $totalShops = $this->route->shops()->count();
        if ($totalShops === 0) {
            return 0;
        }

        $visitedShops = $this->shopVisits()
            ->where('status', 'checked_out')
            ->distinct('shop_id')
            ->count();

        return round(($visitedShops / $totalShops) * 100, 2);
    }
}
