<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;

class Shop extends Model
{
    use HasFactory, SoftDeletes;

    /**
     * The table associated with the model.
     *
     * @var string
     */
    protected $table = 'shops';

    /**
     * The attributes that are mass assignable.
     *
     * @var array<int, string>
     */
    protected $fillable = [
        'name',
        'code',
        'latitude',
        'longitude',
        'address',
        'city',
        'state',
        'postal_code',
        'country',
        'geofence_radius',
        'contact_person',
        'contact_phone',
        'contact_email',
        'description',
        'status',
    ];

    /**
     * The attributes that should be cast.
     *
     * @var array<string, string>
     */
    protected $casts = [
        'latitude' => 'decimal:8',
        'longitude' => 'decimal:8',
        'geofence_radius' => 'integer',
        'created_at' => 'datetime',
        'updated_at' => 'datetime',
        'deleted_at' => 'datetime',
    ];

    /**
     * The accessors to append to the model's array form.
     *
     * @var array
     */
    protected $appends = ['coordinates'];

    /**
     * Get the shop coordinates as array
     */
    public function getCoordinatesAttribute()
    {
        return [
            'lat' => (float) $this->latitude,
            'lng' => (float) $this->longitude,
        ];
    }

    /**
     * Get the routes that include this shop
     */
    public function routes()
    {
        return $this->belongsToMany(Route::class, 'route_shops')
            ->withPivot('sequence_order', 'estimated_time_minutes', 'is_mandatory')
            ->orderBy('route_shops.sequence_order');
    }

    /**
     * Get visits to this shop
     */
    public function visits()
    {
        return $this->hasMany(ShopVisit::class, 'shop_id');
    }

    /**
     * Scope: Active shops only
     */
    public function scopeActive($query)
    {
        return $query->where('status', 'active');
    }

    /**
     * Scope: Filter by city
     */
    public function scopeCity($query, $city)
    {
        return $query->where('city', $city);
    }

    /**
     * Scope: Within radius of coordinates (in meters)
     * Uses Haversine formula
     */
    public function scopeNearby($query, $latitude, $longitude, $radiusMeters = 1000)
    {
        $earthRadius = 6371000; // Earth's radius in meters

        return $query->selectRaw("
            shops.*,
            (
                $earthRadius * acos(
                    cos(radians(?)) * cos(radians(latitude)) *
                    cos(radians(longitude) - radians(?)) +
                    sin(radians(?)) * sin(radians(latitude))
                )
            ) AS distance
        ", [$latitude, $longitude, $latitude])
        ->having('distance', '<=', $radiusMeters)
        ->orderBy('distance');
    }

    /**
     * Calculate distance to given coordinates (in meters)
     */
    public function distanceTo($latitude, $longitude)
    {
        $earthRadius = 6371000; // meters

        $latFrom = deg2rad($this->latitude);
        $lonFrom = deg2rad($this->longitude);
        $latTo = deg2rad($latitude);
        $lonTo = deg2rad($longitude);

        $latDelta = $latTo - $latFrom;
        $lonDelta = $lonTo - $lonFrom;

        $a = sin($latDelta / 2) * sin($latDelta / 2) +
             cos($latFrom) * cos($latTo) *
             sin($lonDelta / 2) * sin($lonDelta / 2);
        
        $c = 2 * atan2(sqrt($a), sqrt(1 - $a));

        return $earthRadius * $c;
    }

    /**
     * Check if coordinates are within shop's geofence
     */
    public function isWithinGeofence($latitude, $longitude)
    {
        $distance = $this->distanceTo($latitude, $longitude);
        return $distance <= $this->geofence_radius;
    }
}
