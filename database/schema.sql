-- ============================================================
-- Employee Tracking System - Database Schema
-- Database: MySQL 8.0+
-- Created: December 2025
-- ============================================================

-- Drop existing database if exists (use with caution in production)
-- DROP DATABASE IF EXISTS employee_tracking_system;

-- Create database
CREATE DATABASE IF NOT EXISTS employee_tracking_system
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE employee_tracking_system;

-- ============================================================
-- Table: employees
-- Description: Stores employee/admin user information
-- ============================================================
CREATE TABLE employees (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    phone VARCHAR(20),
    role ENUM('admin', 'employee', 'manager') DEFAULT 'employee',
    status ENUM('active', 'inactive', 'suspended') DEFAULT 'active',
    device_token VARCHAR(255) NULL COMMENT 'FCM device token for push notifications',
    last_login TIMESTAMP NULL,
    last_logout TIMESTAMP NULL,
    last_gps_update TIMESTAMP NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP NULL COMMENT 'Soft delete timestamp',
    INDEX idx_email (email),
    INDEX idx_role (role),
    INDEX idx_status (status),
    INDEX idx_last_login (last_login),
    INDEX idx_deleted_at (deleted_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- Table: password_resets
-- Description: Temporary password reset tokens
-- ============================================================
CREATE TABLE password_resets (
    email VARCHAR(255) NOT NULL,
    token VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_email (email),
    INDEX idx_token (token)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- Table: shops
-- Description: Stores shop/location information
-- ============================================================
CREATE TABLE shops (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    code VARCHAR(50) UNIQUE COMMENT 'Unique shop identifier code',
    latitude DECIMAL(10, 8) NOT NULL,
    longitude DECIMAL(11, 8) NOT NULL,
    address TEXT,
    city VARCHAR(100),
    state VARCHAR(100),
    postal_code VARCHAR(20),
    country VARCHAR(100) DEFAULT 'USA',
    geofence_radius INT DEFAULT 100 COMMENT 'Radius in meters for geofencing',
    contact_person VARCHAR(255),
    contact_phone VARCHAR(20),
    contact_email VARCHAR(255),
    description TEXT,
    status ENUM('active', 'inactive', 'closed') DEFAULT 'active',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP NULL,
    INDEX idx_code (code),
    INDEX idx_city (city),
    INDEX idx_status (status),
    INDEX idx_lat_lng (latitude, longitude),
    INDEX idx_deleted_at (deleted_at),
    SPATIAL INDEX idx_location (POINT(latitude, longitude)) -- Spatial index for geospatial queries
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- Table: routes
-- Description: Stores route definitions
-- ============================================================
CREATE TABLE routes (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    code VARCHAR(50) UNIQUE COMMENT 'Unique route identifier code',
    description TEXT,
    estimated_duration INT COMMENT 'Estimated duration in minutes',
    status ENUM('active', 'inactive', 'archived') DEFAULT 'active',
    created_by BIGINT UNSIGNED,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP NULL,
    INDEX idx_code (code),
    INDEX idx_status (status),
    INDEX idx_created_by (created_by),
    INDEX idx_deleted_at (deleted_at),
    FOREIGN KEY (created_by) REFERENCES employees(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- Table: route_shops
-- Description: Defines ordered shops in a route (many-to-many with order)
-- ============================================================
CREATE TABLE route_shops (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    route_id BIGINT UNSIGNED NOT NULL,
    shop_id BIGINT UNSIGNED NOT NULL,
    sequence_order INT NOT NULL COMMENT 'Order of shop in route (1, 2, 3...)',
    estimated_time_minutes INT COMMENT 'Estimated time at this shop',
    is_mandatory BOOLEAN DEFAULT TRUE COMMENT 'Is visiting this shop mandatory',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_route_id (route_id),
    INDEX idx_shop_id (shop_id),
    INDEX idx_sequence (route_id, sequence_order),
    UNIQUE KEY unique_route_shop (route_id, shop_id),
    FOREIGN KEY (route_id) REFERENCES routes(id) ON DELETE CASCADE,
    FOREIGN KEY (shop_id) REFERENCES shops(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- Table: employee_routes
-- Description: Assigns employees to routes with dates (many-to-many)
-- ============================================================
CREATE TABLE employee_routes (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    employee_id BIGINT UNSIGNED NOT NULL,
    route_id BIGINT UNSIGNED NOT NULL,
    assigned_date DATE NOT NULL COMMENT 'Date this route is assigned for',
    status ENUM('pending', 'in_progress', 'completed', 'cancelled') DEFAULT 'pending',
    started_at TIMESTAMP NULL,
    completed_at TIMESTAMP NULL,
    assigned_by BIGINT UNSIGNED COMMENT 'Admin who assigned this route',
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_employee_id (employee_id),
    INDEX idx_route_id (route_id),
    INDEX idx_assigned_date (assigned_date),
    INDEX idx_status (status),
    INDEX idx_employee_date (employee_id, assigned_date),
    FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE,
    FOREIGN KEY (route_id) REFERENCES routes(id) ON DELETE CASCADE,
    FOREIGN KEY (assigned_by) REFERENCES employees(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- Table: employee_gps_logs
-- Description: Stores GPS tracking data (high volume table)
-- ============================================================
CREATE TABLE employee_gps_logs (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    employee_id BIGINT UNSIGNED NOT NULL,
    latitude DECIMAL(10, 8) NOT NULL,
    longitude DECIMAL(11, 8) NOT NULL,
    accuracy FLOAT COMMENT 'GPS accuracy in meters',
    altitude FLOAT COMMENT 'Altitude in meters',
    speed FLOAT COMMENT 'Speed in m/s',
    bearing FLOAT COMMENT 'Direction in degrees',
    timestamp TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    is_synced BOOLEAN DEFAULT TRUE COMMENT 'False if uploaded from offline mode',
    device_info VARCHAR(255) COMMENT 'Device info for debugging',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_employee_id (employee_id),
    INDEX idx_timestamp (timestamp),
    INDEX idx_employee_timestamp (employee_id, timestamp),
    INDEX idx_lat_lng (latitude, longitude),
    INDEX idx_is_synced (is_synced),
    FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
PARTITION BY RANGE (YEAR(timestamp)) (
    PARTITION p2024 VALUES LESS THAN (2025),
    PARTITION p2025 VALUES LESS THAN (2026),
    PARTITION p2026 VALUES LESS THAN (2027),
    PARTITION p_future VALUES LESS THAN MAXVALUE
);

-- ============================================================
-- Table: shop_visits
-- Description: Logs employee check-ins/check-outs at shops
-- ============================================================
CREATE TABLE shop_visits (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    employee_id BIGINT UNSIGNED NOT NULL,
    shop_id BIGINT UNSIGNED NOT NULL,
    route_id BIGINT UNSIGNED NULL COMMENT 'Associated route if part of route',
    employee_route_id BIGINT UNSIGNED NULL COMMENT 'Associated route assignment',
    arrival_time TIMESTAMP NULL,
    departure_time TIMESTAMP NULL,
    arrival_latitude DECIMAL(10, 8),
    arrival_longitude DECIMAL(11, 8),
    departure_latitude DECIMAL(10, 8),
    departure_longitude DECIMAL(11, 8),
    duration_minutes INT GENERATED ALWAYS AS (
        TIMESTAMPDIFF(MINUTE, arrival_time, departure_time)
    ) STORED COMMENT 'Auto-calculated duration',
    visit_type ENUM('scheduled', 'unscheduled') DEFAULT 'scheduled',
    status ENUM('checked_in', 'checked_out', 'incomplete') DEFAULT 'checked_in',
    notes TEXT,
    is_synced BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_employee_id (employee_id),
    INDEX idx_shop_id (shop_id),
    INDEX idx_route_id (route_id),
    INDEX idx_arrival_time (arrival_time),
    INDEX idx_status (status),
    INDEX idx_employee_shop_date (employee_id, shop_id, arrival_time),
    INDEX idx_is_synced (is_synced),
    FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE,
    FOREIGN KEY (shop_id) REFERENCES shops(id) ON DELETE CASCADE,
    FOREIGN KEY (route_id) REFERENCES routes(id) ON DELETE SET NULL,
    FOREIGN KEY (employee_route_id) REFERENCES employee_routes(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- Table: attendance_logs
-- Description: Daily login/logout records for employees
-- ============================================================
CREATE TABLE attendance_logs (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    employee_id BIGINT UNSIGNED NOT NULL,
    login_time TIMESTAMP NOT NULL,
    logout_time TIMESTAMP NULL,
    login_latitude DECIMAL(10, 8),
    login_longitude DECIMAL(11, 8),
    logout_latitude DECIMAL(10, 8),
    logout_longitude DECIMAL(11, 8),
    work_duration_minutes INT GENERATED ALWAYS AS (
        TIMESTAMPDIFF(MINUTE, login_time, logout_time)
    ) STORED,
    device_info VARCHAR(255),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_employee_id (employee_id),
    INDEX idx_login_time (login_time),
    INDEX idx_employee_date (employee_id, DATE(login_time)),
    FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- Table: notifications
-- Description: Push notification logs
-- ============================================================
CREATE TABLE notifications (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    employee_id BIGINT UNSIGNED NOT NULL,
    title VARCHAR(255) NOT NULL,
    body TEXT NOT NULL,
    type ENUM('info', 'warning', 'alert', 'route', 'shop') DEFAULT 'info',
    data JSON COMMENT 'Additional data payload',
    is_read BOOLEAN DEFAULT FALSE,
    sent_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    read_at TIMESTAMP NULL,
    INDEX idx_employee_id (employee_id),
    INDEX idx_is_read (is_read),
    INDEX idx_sent_at (sent_at),
    FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- Table: audit_logs
-- Description: Tracks all CRUD operations for auditing
-- ============================================================
CREATE TABLE audit_logs (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT UNSIGNED NULL,
    action VARCHAR(50) NOT NULL COMMENT 'CREATE, UPDATE, DELETE, LOGIN, LOGOUT',
    table_name VARCHAR(100),
    record_id BIGINT UNSIGNED,
    old_values JSON COMMENT 'Previous state',
    new_values JSON COMMENT 'New state',
    ip_address VARCHAR(45),
    user_agent TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_user_id (user_id),
    INDEX idx_action (action),
    INDEX idx_table_name (table_name),
    INDEX idx_created_at (created_at),
    FOREIGN KEY (user_id) REFERENCES employees(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- Table: settings
-- Description: System configuration settings
-- ============================================================
CREATE TABLE settings (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    setting_key VARCHAR(100) NOT NULL UNIQUE,
    setting_value TEXT,
    setting_type ENUM('string', 'number', 'boolean', 'json') DEFAULT 'string',
    description TEXT,
    is_public BOOLEAN DEFAULT FALSE COMMENT 'Can be accessed by mobile app',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_setting_key (setting_key),
    INDEX idx_is_public (is_public)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- Table: offline_sync_queue
-- Description: Tracks offline data sync status (optional)
-- ============================================================
CREATE TABLE offline_sync_queue (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    employee_id BIGINT UNSIGNED NOT NULL,
    data_type ENUM('gps_log', 'shop_visit', 'attendance') NOT NULL,
    payload JSON NOT NULL,
    sync_status ENUM('pending', 'processing', 'completed', 'failed') DEFAULT 'pending',
    retry_count INT DEFAULT 0,
    error_message TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    synced_at TIMESTAMP NULL,
    INDEX idx_employee_id (employee_id),
    INDEX idx_sync_status (sync_status),
    INDEX idx_data_type (data_type),
    FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================
-- Views for Reporting
-- ============================================================

-- View: Daily employee summary
CREATE OR REPLACE VIEW v_daily_employee_summary AS
SELECT 
    e.id AS employee_id,
    e.name AS employee_name,
    e.email,
    DATE(al.login_time) AS work_date,
    al.login_time,
    al.logout_time,
    al.work_duration_minutes,
    COUNT(DISTINCT sv.shop_id) AS shops_visited,
    COUNT(DISTINCT er.route_id) AS routes_assigned
FROM employees e
LEFT JOIN attendance_logs al ON e.id = al.employee_id
LEFT JOIN shop_visits sv ON e.id = sv.employee_id 
    AND DATE(sv.arrival_time) = DATE(al.login_time)
LEFT JOIN employee_routes er ON e.id = er.employee_id 
    AND er.assigned_date = DATE(al.login_time)
WHERE e.deleted_at IS NULL
GROUP BY e.id, e.name, e.email, DATE(al.login_time), al.login_time, al.logout_time, al.work_duration_minutes;

-- View: Route progress summary
CREATE OR REPLACE VIEW v_route_progress AS
SELECT 
    er.id AS employee_route_id,
    er.employee_id,
    e.name AS employee_name,
    er.route_id,
    r.name AS route_name,
    er.assigned_date,
    er.status AS route_status,
    COUNT(rs.id) AS total_shops,
    COUNT(sv.id) AS visited_shops,
    ROUND((COUNT(sv.id) / COUNT(rs.id)) * 100, 2) AS progress_percentage,
    er.started_at,
    er.completed_at
FROM employee_routes er
JOIN employees e ON er.employee_id = e.id
JOIN routes r ON er.route_id = r.id
LEFT JOIN route_shops rs ON r.id = rs.route_id
LEFT JOIN shop_visits sv ON sv.employee_id = er.employee_id 
    AND sv.shop_id = rs.shop_id 
    AND DATE(sv.arrival_time) = er.assigned_date
WHERE e.deleted_at IS NULL AND r.deleted_at IS NULL
GROUP BY er.id, er.employee_id, e.name, er.route_id, r.name, 
         er.assigned_date, er.status, er.started_at, er.completed_at;

-- View: Shop visit analytics
CREATE OR REPLACE VIEW v_shop_visit_analytics AS
SELECT 
    s.id AS shop_id,
    s.name AS shop_name,
    s.city,
    COUNT(sv.id) AS total_visits,
    COUNT(DISTINCT sv.employee_id) AS unique_employees,
    AVG(sv.duration_minutes) AS avg_visit_duration_minutes,
    MIN(sv.arrival_time) AS first_visit_date,
    MAX(sv.arrival_time) AS last_visit_date
FROM shops s
LEFT JOIN shop_visits sv ON s.id = sv.shop_id AND sv.status = 'checked_out'
WHERE s.deleted_at IS NULL
GROUP BY s.id, s.name, s.city;

-- ============================================================
-- Stored Procedures
-- ============================================================

DELIMITER //

-- Procedure: Calculate distance between two GPS coordinates (Haversine formula)
CREATE PROCEDURE sp_calculate_distance(
    IN lat1 DECIMAL(10,8),
    IN lon1 DECIMAL(11,8),
    IN lat2 DECIMAL(10,8),
    IN lon2 DECIMAL(11,8),
    OUT distance_meters DOUBLE
)
BEGIN
    DECLARE earth_radius DOUBLE DEFAULT 6371000; -- Earth radius in meters
    DECLARE dlat DOUBLE;
    DECLARE dlon DOUBLE;
    DECLARE a DOUBLE;
    DECLARE c DOUBLE;
    
    SET dlat = RADIANS(lat2 - lat1);
    SET dlon = RADIANS(lon2 - lon1);
    SET a = SIN(dlat/2) * SIN(dlat/2) + COS(RADIANS(lat1)) * COS(RADIANS(lat2)) * SIN(dlon/2) * SIN(dlon/2);
    SET c = 2 * ATAN2(SQRT(a), SQRT(1-a));
    SET distance_meters = earth_radius * c;
END //

-- Procedure: Auto check-out employees who forgot to check out (run daily)
CREATE PROCEDURE sp_auto_checkout_employees()
BEGIN
    UPDATE shop_visits
    SET 
        departure_time = DATE_ADD(arrival_time, INTERVAL 2 HOUR),
        status = 'incomplete',
        notes = CONCAT(COALESCE(notes, ''), ' [Auto-checkout: Employee did not manually check out]')
    WHERE 
        departure_time IS NULL 
        AND arrival_time < DATE_SUB(NOW(), INTERVAL 4 HOUR)
        AND status = 'checked_in';
END //

-- Procedure: Archive old GPS logs (run monthly)
CREATE PROCEDURE sp_archive_old_gps_logs(IN days_old INT)
BEGIN
    -- Create archive table if not exists
    CREATE TABLE IF NOT EXISTS employee_gps_logs_archive LIKE employee_gps_logs;
    
    -- Move old records to archive
    INSERT INTO employee_gps_logs_archive
    SELECT * FROM employee_gps_logs
    WHERE timestamp < DATE_SUB(NOW(), INTERVAL days_old DAY);
    
    -- Delete from main table
    DELETE FROM employee_gps_logs
    WHERE timestamp < DATE_SUB(NOW(), INTERVAL days_old DAY);
    
    SELECT ROW_COUNT() AS archived_records;
END //

DELIMITER ;

-- ============================================================
-- Triggers
-- ============================================================

DELIMITER //

-- Trigger: Update employee last_login on attendance insert
CREATE TRIGGER trg_update_last_login
AFTER INSERT ON attendance_logs
FOR EACH ROW
BEGIN
    UPDATE employees 
    SET last_login = NEW.login_time 
    WHERE id = NEW.employee_id;
END //

-- Trigger: Update employee last_logout on attendance update
CREATE TRIGGER trg_update_last_logout
AFTER UPDATE ON attendance_logs
FOR EACH ROW
BEGIN
    IF NEW.logout_time IS NOT NULL THEN
        UPDATE employees 
        SET last_logout = NEW.logout_time 
        WHERE id = NEW.employee_id;
    END IF;
END //

-- Trigger: Update employee_routes status on completion
CREATE TRIGGER trg_route_completion
AFTER UPDATE ON shop_visits
FOR EACH ROW
BEGIN
    DECLARE total_shops INT;
    DECLARE visited_shops INT;
    
    IF NEW.employee_route_id IS NOT NULL AND NEW.status = 'checked_out' THEN
        -- Count total shops in route
        SELECT COUNT(*) INTO total_shops
        FROM route_shops rs
        JOIN employee_routes er ON rs.route_id = er.route_id
        WHERE er.id = NEW.employee_route_id;
        
        -- Count visited shops
        SELECT COUNT(DISTINCT sv.shop_id) INTO visited_shops
        FROM shop_visits sv
        JOIN route_shops rs ON sv.shop_id = rs.shop_id
        JOIN employee_routes er ON rs.route_id = er.route_id
        WHERE er.id = NEW.employee_route_id 
          AND sv.status = 'checked_out';
        
        -- Update route status if all shops visited
        IF visited_shops >= total_shops THEN
            UPDATE employee_routes
            SET status = 'completed', completed_at = NOW()
            WHERE id = NEW.employee_route_id;
        END IF;
    END IF;
END //

-- Trigger: Audit log for employee updates
CREATE TRIGGER trg_audit_employee_update
AFTER UPDATE ON employees
FOR EACH ROW
BEGIN
    INSERT INTO audit_logs (user_id, action, table_name, record_id, old_values, new_values)
    VALUES (
        NEW.id,
        'UPDATE',
        'employees',
        NEW.id,
        JSON_OBJECT('name', OLD.name, 'email', OLD.email, 'role', OLD.role, 'status', OLD.status),
        JSON_OBJECT('name', NEW.name, 'email', NEW.email, 'role', NEW.role, 'status', NEW.status)
    );
END //

DELIMITER ;

-- ============================================================
-- Indexes for Performance Optimization
-- ============================================================

-- Additional composite indexes for common queries
CREATE INDEX idx_shop_visits_employee_date ON shop_visits(employee_id, DATE(arrival_time), status);
CREATE INDEX idx_gps_logs_employee_recent ON employee_gps_logs(employee_id, timestamp DESC);
CREATE INDEX idx_employee_routes_status_date ON employee_routes(status, assigned_date);

-- ============================================================
-- Default System Settings
-- ============================================================

INSERT INTO settings (setting_key, setting_value, setting_type, description, is_public) VALUES
('geofence_radius_meters', '100', 'number', 'Default geofence radius for shops in meters', TRUE),
('gps_tracking_interval_seconds', '30', 'number', 'GPS tracking interval for mobile app', TRUE),
('offline_sync_batch_size', '100', 'number', 'Number of records to sync in one batch', TRUE),
('auto_checkout_hours', '4', 'number', 'Hours after which to auto-checkout employees', FALSE),
('max_route_shops', '20', 'number', 'Maximum shops allowed in one route', FALSE),
('password_min_length', '8', 'number', 'Minimum password length', FALSE),
('session_timeout_minutes', '480', 'number', 'Session timeout in minutes (8 hours)', TRUE),
('enable_background_tracking', 'true', 'boolean', 'Enable background GPS tracking', TRUE),
('google_maps_api_key', '', 'string', 'Google Maps API Key', FALSE),
('firebase_server_key', '', 'string', 'Firebase Cloud Messaging Server Key', FALSE);

-- ============================================================
-- Grant Permissions (adjust as needed)
-- ============================================================

-- Create application user (replace with your credentials)
-- CREATE USER IF NOT EXISTS 'ets_app'@'localhost' IDENTIFIED BY 'secure_password_here';
-- GRANT SELECT, INSERT, UPDATE, DELETE ON employee_tracking_system.* TO 'ets_app'@'localhost';
-- GRANT EXECUTE ON employee_tracking_system.* TO 'ets_app'@'localhost';
-- FLUSH PRIVILEGES;

-- ============================================================
-- End of Schema
-- ============================================================
