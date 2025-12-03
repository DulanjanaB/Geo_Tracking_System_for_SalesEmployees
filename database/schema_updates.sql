-- Additional schema updates for visit history and frequency tracking
-- Run this after the main schema.sql

-- Add visit frequency tracking columns to route_shops
ALTER TABLE route_shops 
ADD COLUMN visit_frequency_days INT DEFAULT 7 COMMENT 'Expected visit frequency in days',
ADD COLUMN last_visited_at DATETIME NULL COMMENT 'Last visit timestamp for this shop in route',
ADD COLUMN visit_count INT DEFAULT 0 COMMENT 'Total visits to this shop',
ADD COLUMN missed_visits INT DEFAULT 0 COMMENT 'Count of missed scheduled visits',
ADD COLUMN next_scheduled_visit DATE NULL COMMENT 'Next scheduled visit date';

-- Add status tracking to employee_routes
ALTER TABLE employee_routes
MODIFY COLUMN status ENUM('pending', 'in_progress', 'reached', 'completed', 'cancelled') DEFAULT 'pending';

-- Create shop visit history table for detailed analytics
CREATE TABLE IF NOT EXISTS shop_visit_history (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    shop_id BIGINT UNSIGNED NOT NULL,
    employee_id BIGINT UNSIGNED NOT NULL,
    route_id BIGINT UNSIGNED NULL,
    visit_date DATE NOT NULL,
    check_in_time DATETIME NOT NULL,
    check_out_time DATETIME NULL,
    duration_minutes INT NULL,
    visit_status ENUM('completed', 'partial', 'missed') DEFAULT 'completed',
    was_scheduled BOOLEAN DEFAULT TRUE,
    notes TEXT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_shop_date (shop_id, visit_date),
    INDEX idx_employee_date (employee_id, visit_date),
    INDEX idx_visit_status (visit_status),
    FOREIGN KEY (shop_id) REFERENCES shops(id) ON DELETE CASCADE,
    FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE,
    FOREIGN KEY (route_id) REFERENCES routes(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Create missed visits tracking table
CREATE TABLE IF NOT EXISTS missed_visits (
    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    shop_id BIGINT UNSIGNED NOT NULL,
    employee_id BIGINT UNSIGNED NOT NULL,
    route_id BIGINT UNSIGNED NULL,
    scheduled_date DATE NOT NULL,
    reason VARCHAR(255) NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_shop_scheduled (shop_id, scheduled_date),
    INDEX idx_employee_scheduled (employee_id, scheduled_date),
    FOREIGN KEY (shop_id) REFERENCES shops(id) ON DELETE CASCADE,
    FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE,
    FOREIGN KEY (route_id) REFERENCES routes(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Update shop_visits to include schedule tracking
ALTER TABLE shop_visits
ADD COLUMN visit_status ENUM('reached', 'in_progress', 'completed', 'partial') DEFAULT 'reached',
ADD COLUMN was_scheduled BOOLEAN DEFAULT TRUE,
ADD COLUMN scheduled_date DATE NULL;

-- Create view for shop visit frequency analytics
CREATE OR REPLACE VIEW v_shop_visit_analytics AS
SELECT 
    s.id as shop_id,
    s.name as shop_name,
    s.code as shop_code,
    COUNT(DISTINCT sv.id) as total_visits,
    COUNT(DISTINCT sv.employee_id) as unique_employees,
    MAX(sv.check_in_time) as last_visit_date,
    AVG(TIMESTAMPDIFF(MINUTE, sv.check_in_time, sv.check_out_time)) as avg_duration_minutes,
    COUNT(CASE WHEN sv.check_in_time >= DATE_SUB(NOW(), INTERVAL 7 DAYS) THEN 1 END) as visits_last_7_days,
    COUNT(CASE WHEN sv.check_in_time >= DATE_SUB(NOW(), INTERVAL 30 DAYS) THEN 1 END) as visits_last_30_days,
    (SELECT COUNT(*) FROM missed_visits mv WHERE mv.shop_id = s.id) as total_missed_visits
FROM shops s
LEFT JOIN shop_visits sv ON s.id = sv.shop_id AND sv.check_out_time IS NOT NULL
GROUP BY s.id, s.name, s.code;

-- Create view for route completion status with detailed shop status
CREATE OR REPLACE VIEW v_route_status_detailed AS
SELECT 
    er.id as assignment_id,
    er.employee_id,
    e.name as employee_name,
    er.route_id,
    r.name as route_name,
    er.assigned_date,
    er.status as route_status,
    COUNT(rs.id) as total_shops,
    COUNT(sv.id) as visited_shops,
    COUNT(rs.id) - COUNT(sv.id) as pending_shops,
    GROUP_CONCAT(
        CONCAT(
            s.name, ':', 
            COALESCE(sv.visit_status, 'pending'), ':', 
            COALESCE(DATE_FORMAT(rs.last_visited_at, '%Y-%m-%d %H:%i'), 'Never')
        ) SEPARATOR '|'
    ) as shop_statuses
FROM employee_routes er
INNER JOIN employees e ON er.employee_id = e.id
INNER JOIN routes r ON er.route_id = r.id
LEFT JOIN route_shops rs ON r.id = rs.route_id
LEFT JOIN shops s ON rs.shop_id = s.id
LEFT JOIN shop_visits sv ON s.id = sv.shop_id 
    AND sv.employee_id = er.employee_id 
    AND DATE(sv.check_in_time) = er.assigned_date
GROUP BY er.id, er.employee_id, e.name, er.route_id, r.name, er.assigned_date, er.status;

-- Stored procedure to update route shop last visited
DELIMITER //
CREATE PROCEDURE sp_update_route_shop_visit(
    IN p_route_id BIGINT,
    IN p_shop_id BIGINT,
    IN p_visit_time DATETIME
)
BEGIN
    -- Update last visited time and increment visit count
    UPDATE route_shops
    SET last_visited_at = p_visit_time,
        visit_count = visit_count + 1
    WHERE route_id = p_route_id AND shop_id = p_shop_id;
    
    -- Insert into visit history
    INSERT INTO shop_visit_history (
        shop_id, 
        employee_id, 
        route_id, 
        visit_date, 
        check_in_time,
        visit_status,
        was_scheduled
    )
    SELECT 
        p_shop_id,
        er.employee_id,
        p_route_id,
        DATE(p_visit_time),
        p_visit_time,
        'completed',
        TRUE
    FROM employee_routes er
    WHERE er.route_id = p_route_id 
        AND er.assigned_date = DATE(p_visit_time)
    LIMIT 1;
END//
DELIMITER ;

-- Stored procedure to check and log missed visits
DELIMITER //
CREATE PROCEDURE sp_check_missed_visits(
    IN p_check_date DATE
)
BEGIN
    -- Find scheduled visits that were missed
    INSERT INTO missed_visits (shop_id, employee_id, route_id, scheduled_date, reason)
    SELECT 
        rs.shop_id,
        er.employee_id,
        er.route_id,
        p_check_date,
        'Not visited on scheduled date'
    FROM employee_routes er
    INNER JOIN route_shops rs ON er.route_id = rs.route_id
    LEFT JOIN shop_visits sv ON sv.shop_id = rs.shop_id 
        AND sv.employee_id = er.employee_id
        AND DATE(sv.check_in_time) = p_check_date
    WHERE er.assigned_date = p_check_date
        AND er.status != 'cancelled'
        AND sv.id IS NULL;
    
    -- Update missed visit count
    UPDATE route_shops rs
    INNER JOIN missed_visits mv ON rs.shop_id = mv.shop_id 
        AND rs.route_id = mv.route_id
    SET rs.missed_visits = rs.missed_visits + 1
    WHERE mv.scheduled_date = p_check_date;
END//
DELIMITER ;

-- Trigger to auto-update shop visit status when employee checks in
DELIMITER //
CREATE TRIGGER trg_shop_visit_status
AFTER INSERT ON shop_visits
FOR EACH ROW
BEGIN
    -- Update route shop last visited
    UPDATE route_shops rs
    INNER JOIN employee_routes er ON rs.route_id = er.route_id 
        AND er.employee_id = NEW.employee_id
        AND DATE(er.assigned_date) = DATE(NEW.check_in_time)
    SET rs.last_visited_at = NEW.check_in_time,
        rs.visit_count = rs.visit_count + 1
    WHERE rs.shop_id = NEW.shop_id;
    
    -- Update employee route status to 'in_progress' if still pending
    UPDATE employee_routes
    SET status = 'in_progress'
    WHERE employee_id = NEW.employee_id
        AND DATE(assigned_date) = DATE(NEW.check_in_time)
        AND status = 'pending';
END//
DELIMITER ;

-- Event scheduler to check missed visits daily at midnight
SET GLOBAL event_scheduler = ON;

DELIMITER //
CREATE EVENT IF NOT EXISTS evt_check_missed_visits
ON SCHEDULE EVERY 1 DAY
STARTS (TIMESTAMP(CURRENT_DATE) + INTERVAL 1 DAY)
DO
BEGIN
    CALL sp_check_missed_visits(CURRENT_DATE - INTERVAL 1 DAY);
END//
DELIMITER ;
