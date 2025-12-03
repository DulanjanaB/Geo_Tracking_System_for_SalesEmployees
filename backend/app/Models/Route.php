<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;

class Route extends Model
{
    use HasFactory, SoftDeletes;

    /**
     * The table associated with the model.
     *
     * @var string
     */
    protected $table = 'routes';

    /**
     * The attributes that are mass assignable.
     *
     * @var array<int, string>
     */
    protected $fillable = [
        'name',
        'code',
        'description',
        'estimated_duration',
        'status',
        'created_by',
    ];

    /**
     * The attributes that should be cast.
     *
     * @var array<string, string>
     */
    protected $casts = [
        'estimated_duration' => 'integer',
        'created_at' => 'datetime',
        'updated_at' => 'datetime',
        'deleted_at' => 'datetime',
    ];

    /**
     * Get the shops in this route (ordered by sequence)
     */
    public function shops()
    {
        return $this->belongsToMany(Shop::class, 'route_shops')
            ->withPivot('sequence_order', 'estimated_time_minutes', 'is_mandatory')
            ->orderBy('route_shops.sequence_order');
    }

    /**
     * Get employees assigned to this route
     */
    public function employees()
    {
        return $this->belongsToMany(Employee::class, 'employee_routes')
            ->withPivot('assigned_date', 'status', 'started_at', 'completed_at', 'notes')
            ->withTimestamps();
    }

    /**
     * Get the user who created this route
     */
    public function creator()
    {
        return $this->belongsTo(Employee::class, 'created_by');
    }

    /**
     * Get route assignments
     */
    public function assignments()
    {
        return $this->hasMany(EmployeeRoute::class, 'route_id');
    }

    /**
     * Scope: Active routes only
     */
    public function scopeActive($query)
    {
        return $query->where('status', 'active');
    }

    /**
     * Get route with shops and their details
     */
    public function getRouteDetailsAttribute()
    {
        return $this->shops->map(function ($shop) {
            return [
                'shop_id' => $shop->id,
                'name' => $shop->name,
                'code' => $shop->code,
                'latitude' => $shop->latitude,
                'longitude' => $shop->longitude,
                'address' => $shop->address,
                'sequence_order' => $shop->pivot->sequence_order,
                'estimated_time_minutes' => $shop->pivot->estimated_time_minutes,
                'is_mandatory' => $shop->pivot->is_mandatory,
            ];
        });
    }
}
