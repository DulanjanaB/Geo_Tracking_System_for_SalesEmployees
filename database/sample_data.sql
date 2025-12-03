-- ============================================================
-- Employee Tracking System - Sample Data
-- Description: Seed data for testing and development
-- ============================================================

USE employee_tracking_system;

-- Disable foreign key checks temporarily
SET FOREIGN_KEY_CHECKS = 0;

-- ============================================================
-- Sample Employees
-- Password: admin123 (hashed with bcrypt, cost 12)
-- ============================================================

INSERT INTO employees (id, name, email, password_hash, phone, role, status, device_token) VALUES
(1, 'Admin User', 'admin@example.com', '$2y$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5oi2uHq3k5z2i', '+1234567890', 'admin', 'active', NULL),
(2, 'John Doe', 'john.doe@example.com', '$2y$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5oi2uHq3k5z2i', '+1234567891', 'employee', 'active', 'fcm_token_john_123'),
(3, 'Jane Smith', 'jane.smith@example.com', '$2y$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5oi2uHq3k5z2i', '+1234567892', 'employee', 'active', 'fcm_token_jane_456'),
(4, 'Mike Johnson', 'mike.johnson@example.com', '$2y$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5oi2uHq3k5z2i', '+1234567893', 'employee', 'active', 'fcm_token_mike_789'),
(5, 'Sarah Williams', 'sarah.williams@example.com', '$2y$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5oi2uHq3k5z2i', '+1234567894', 'manager', 'active', NULL),
(6, 'Robert Brown', 'robert.brown@example.com', '$2y$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewY5oi2uHq3k5z2i', '+1234567895', 'employee', 'active', 'fcm_token_robert_101');

-- ============================================================
-- Sample Shops (San Francisco Bay Area)
-- ============================================================

INSERT INTO shops (id, name, code, latitude, longitude, address, city, state, postal_code, country, geofence_radius, contact_person, contact_phone, status) VALUES
(1, 'Downtown Market', 'SHOP001', 37.7749, -122.4194, '100 Market St', 'San Francisco', 'CA', '94105', 'USA', 100, 'Alice Johnson', '+1415555001', 'active'),
(2, 'Bay View Store', 'SHOP002', 37.8044, -122.2711, '200 Broadway', 'Oakland', 'CA', '94607', 'USA', 100, 'Bob Wilson', '+1510555002', 'active'),
(3, 'Silicon Valley Shop', 'SHOP003', 37.3861, -122.0839, '300 El Camino Real', 'Mountain View', 'CA', '94040', 'USA', 150, 'Carol Martinez', '+1650555003', 'active'),
(4, 'Peninsula Plaza', 'SHOP004', 37.4419, -122.1430, '400 University Ave', 'Palo Alto', 'CA', '94301', 'USA', 100, 'David Lee', '+1650555004', 'active'),
(5, 'Mission District Store', 'SHOP005', 37.7599, -122.4148, '500 Valencia St', 'San Francisco', 'CA', '94110', 'USA', 100, 'Emma Garcia', '+1415555005', 'active'),
(6, 'East Bay Center', 'SHOP006', 37.8715, -122.2730, '600 San Pablo Ave', 'Berkeley', 'CA', '94702', 'USA', 120, 'Frank Chen', '+1510555006', 'active'),
(7, 'South Bay Market', 'SHOP007', 37.3382, -121.8863, '700 Monterey Rd', 'San Jose', 'CA', '95110', 'USA', 100, 'Grace Kim', '+1408555007', 'active'),
(8, 'North Beach Shop', 'SHOP008', 37.8005, -122.4077, '800 Columbus Ave', 'San Francisco', 'CA', '94133', 'USA', 100, 'Henry Wong', '+1415555008', 'active'),
(9, 'Sunset District Store', 'SHOP009', 37.7599, -122.4966, '900 Judah St', 'San Francisco', 'CA', '94122', 'USA', 100, 'Isabel Rodriguez', '+1415555009', 'active'),
(10, 'Fremont Marketplace', 'SHOP010', 37.5485, -121.9886, '1000 Fremont Blvd', 'Fremont', 'CA', '94538', 'USA', 100, 'Jack Thompson', '+1510555010', 'active');

-- ============================================================
-- Sample Routes
-- ============================================================

INSERT INTO routes (id, name, code, description, estimated_duration, status, created_by) VALUES
(1, 'SF Downtown Route', 'ROUTE001', 'Downtown San Francisco area shops', 240, 'active', 1),
(2, 'East Bay Route', 'ROUTE002', 'Oakland and Berkeley area', 300, 'active', 1),
(3, 'Peninsula Route', 'ROUTE003', 'Palo Alto and Mountain View', 270, 'active', 1),
(4, 'SF West Side Route', 'ROUTE004', 'Mission and Sunset districts', 180, 'active', 1),
(5, 'South Bay Route', 'ROUTE005', 'San Jose and Fremont area', 360, 'active', 1);

-- ============================================================
-- Route Shops (Ordered shops in each route)
-- ============================================================

-- Route 1: SF Downtown Route
INSERT INTO route_shops (route_id, shop_id, sequence_order, estimated_time_minutes, is_mandatory) VALUES
(1, 1, 1, 30, TRUE),
(1, 5, 2, 45, TRUE),
(1, 8, 3, 30, TRUE),
(1, 9, 4, 40, FALSE);

-- Route 2: East Bay Route
INSERT INTO route_shops (route_id, shop_id, sequence_order, estimated_time_minutes, is_mandatory) VALUES
(2, 2, 1, 40, TRUE),
(2, 6, 2, 50, TRUE),
(2, 10, 3, 45, TRUE);

-- Route 3: Peninsula Route
INSERT INTO route_shops (route_id, shop_id, sequence_order, estimated_time_minutes, is_mandatory) VALUES
(3, 3, 1, 60, TRUE),
(3, 4, 2, 50, TRUE);

-- Route 4: SF West Side Route
INSERT INTO route_shops (route_id, shop_id, sequence_order, estimated_time_minutes, is_mandatory) VALUES
(4, 5, 1, 35, TRUE),
(4, 9, 2, 40, TRUE);

-- Route 5: South Bay Route
INSERT INTO route_shops (route_id, shop_id, sequence_order, estimated_time_minutes, is_mandatory) VALUES
(5, 7, 1, 50, TRUE),
(5, 10, 2, 60, TRUE),
(5, 3, 3, 45, TRUE);

-- ============================================================
-- Employee Route Assignments (Current week)
-- ============================================================

INSERT INTO employee_routes (employee_id, route_id, assigned_date, status, assigned_by, notes) VALUES
-- Today's assignments
(2, 1, CURDATE(), 'in_progress', 1, 'Regular Monday route'),
(3, 2, CURDATE(), 'pending', 1, 'Start early morning'),
(4, 3, CURDATE(), 'pending', 1, 'Traffic expected'),
(6, 4, CURDATE(), 'in_progress', 1, 'Priority route'),

-- Yesterday's assignments (completed)
(2, 1, DATE_SUB(CURDATE(), INTERVAL 1 DAY), 'completed', 1, 'Completed on time'),
(3, 5, DATE_SUB(CURDATE(), INTERVAL 1 DAY), 'completed', 1, 'All shops visited'),
(4, 2, DATE_SUB(CURDATE(), INTERVAL 1 DAY), 'completed', 1, NULL),

-- Tomorrow's assignments
(2, 2, DATE_ADD(CURDATE(), INTERVAL 1 DAY), 'pending', 1, 'East Bay coverage'),
(3, 3, DATE_ADD(CURDATE(), INTERVAL 1 DAY), 'pending', 1, NULL),
(6, 5, DATE_ADD(CURDATE(), INTERVAL 1 DAY), 'pending', 1, 'New route test');

-- ============================================================
-- Attendance Logs (Last 3 days)
-- ============================================================

-- Today
INSERT INTO attendance_logs (employee_id, login_time, logout_time, login_latitude, login_longitude, logout_latitude, logout_longitude, device_info) VALUES
(2, CONCAT(CURDATE(), ' 08:00:00'), NULL, 37.7749, -122.4194, NULL, NULL, 'iPhone 13 Pro - iOS 16.5'),
(3, CONCAT(CURDATE(), ' 07:45:00'), NULL, 37.8044, -122.2711, NULL, NULL, 'Samsung Galaxy S22 - Android 13'),
(4, CONCAT(CURDATE(), ' 08:15:00'), NULL, 37.3861, -122.0839, NULL, NULL, 'Google Pixel 7 - Android 13'),
(6, CONCAT(CURDATE(), ' 08:30:00'), NULL, 37.7599, -122.4148, NULL, NULL, 'iPhone 14 - iOS 16.6');

-- Yesterday
INSERT INTO attendance_logs (employee_id, login_time, logout_time, login_latitude, login_longitude, logout_latitude, logout_longitude, device_info) VALUES
(2, CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 08:00:00'), CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 17:30:00'), 37.7749, -122.4194, 37.7749, -122.4194, 'iPhone 13 Pro - iOS 16.5'),
(3, CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 07:50:00'), CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 18:00:00'), 37.8044, -122.2711, 37.8044, -122.2711, 'Samsung Galaxy S22 - Android 13'),
(4, CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 08:10:00'), CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 17:45:00'), 37.3861, -122.0839, 37.3861, -122.0839, 'Google Pixel 7 - Android 13');

-- 2 days ago
INSERT INTO attendance_logs (employee_id, login_time, logout_time, login_latitude, login_longitude, logout_latitude, logout_longitude, device_info) VALUES
(2, CONCAT(DATE_SUB(CURDATE(), INTERVAL 2 DAY), ' 08:05:00'), CONCAT(DATE_SUB(CURDATE(), INTERVAL 2 DAY), ' 17:25:00'), 37.7749, -122.4194, 37.7749, -122.4194, 'iPhone 13 Pro - iOS 16.5'),
(3, CONCAT(DATE_SUB(CURDATE(), INTERVAL 2 DAY), ' 08:00:00'), CONCAT(DATE_SUB(CURDATE(), INTERVAL 2 DAY), ' 17:50:00'), 37.8044, -122.2711, 37.8044, -122.2711, 'Samsung Galaxy S22 - Android 13'),
(6, CONCAT(DATE_SUB(CURDATE(), INTERVAL 2 DAY), ' 08:20:00'), CONCAT(DATE_SUB(CURDATE(), INTERVAL 2 DAY), ' 17:35:00'), 37.7599, -122.4148, 37.7599, -122.4148, 'iPhone 14 - iOS 16.6');

-- ============================================================
-- Shop Visits (Yesterday - completed routes)
-- ============================================================

-- John Doe (Employee 2) - Route 1 yesterday
INSERT INTO shop_visits (employee_id, shop_id, route_id, employee_route_id, arrival_time, departure_time, arrival_latitude, arrival_longitude, departure_latitude, departure_longitude, visit_type, status, notes) VALUES
(2, 1, 1, 7, CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 09:00:00'), CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 09:35:00'), 37.7749, -122.4194, 37.7749, -122.4194, 'scheduled', 'checked_out', 'First stop completed'),
(2, 5, 1, 7, CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 10:15:00'), CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 11:00:00'), 37.7599, -122.4148, 37.7599, -122.4148, 'scheduled', 'checked_out', NULL),
(2, 8, 1, 7, CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 11:30:00'), CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 12:05:00'), 37.8005, -122.4077, 37.8005, -122.4077, 'scheduled', 'checked_out', NULL),
(2, 9, 1, 7, CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 13:00:00'), CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 13:40:00'), 37.7599, -122.4966, 37.7599, -122.4966, 'scheduled', 'checked_out', 'All shops completed');

-- Jane Smith (Employee 3) - Route 5 yesterday
INSERT INTO shop_visits (employee_id, shop_id, route_id, employee_route_id, arrival_time, departure_time, arrival_latitude, arrival_longitude, departure_latitude, departure_longitude, visit_type, status) VALUES
(3, 7, 5, 8, CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 09:30:00'), CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 10:25:00'), 37.3382, -121.8863, 37.3382, -121.8863, 'scheduled', 'checked_out'),
(3, 10, 5, 8, CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 11:00:00'), CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 12:10:00'), 37.5485, -121.9886, 37.5485, -121.9886, 'scheduled', 'checked_out'),
(3, 3, 5, 8, CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 13:00:00'), CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 13:50:00'), 37.3861, -122.0839, 37.3861, -122.0839, 'scheduled', 'checked_out');

-- Mike Johnson (Employee 4) - Route 2 yesterday
INSERT INTO shop_visits (employee_id, shop_id, route_id, employee_route_id, arrival_time, departure_time, arrival_latitude, arrival_longitude, departure_latitude, departure_longitude, visit_type, status) VALUES
(4, 2, 2, 9, CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 09:00:00'), CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 09:45:00'), 37.8044, -122.2711, 37.8044, -122.2711, 'scheduled', 'checked_out'),
(4, 6, 2, 9, CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 10:30:00'), CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 11:25:00'), 37.8715, -122.2730, 37.8715, -122.2730, 'scheduled', 'checked_out'),
(4, 10, 2, 9, CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 12:00:00'), CONCAT(DATE_SUB(CURDATE(), INTERVAL 1 DAY), ' 12:50:00'), 37.5485, -121.9886, 37.5485, -121.9886, 'scheduled', 'checked_out');

-- ============================================================
-- Today's Shop Visits (in progress)
-- ============================================================

-- John Doe (Employee 2) - Currently at shop 5
INSERT INTO shop_visits (employee_id, shop_id, route_id, employee_route_id, arrival_time, departure_time, arrival_latitude, arrival_longitude, visit_type, status, notes) VALUES
(2, 1, 1, 1, CONCAT(CURDATE(), ' 09:05:00'), CONCAT(CURDATE(), ' 09:38:00'), 37.7749, -122.4194, 37.7749, -122.4194, 'scheduled', 'checked_out', 'Completed first stop'),
(2, 5, 1, 1, CONCAT(CURDATE(), ' 10:20:00'), NULL, 37.7599, -122.4148, NULL, NULL, 'scheduled', 'checked_in', 'Currently at this location');

-- Robert Brown (Employee 6) - Started route 4
INSERT INTO shop_visits (employee_id, shop_id, route_id, employee_route_id, arrival_time, departure_time, arrival_latitude, arrival_longitude, visit_type, status) VALUES
(6, 5, 4, 4, CONCAT(CURDATE(), ' 09:00:00'), CONCAT(CURDATE(), ' 09:40:00'), 37.7599, -122.4148, 37.7599, -122.4148, 'scheduled', 'checked_out');

-- ============================================================
-- Sample GPS Logs (Today for active employees)
-- ============================================================

-- John Doe GPS trail today
INSERT INTO employee_gps_logs (employee_id, latitude, longitude, accuracy, speed, timestamp, is_synced) VALUES
(2, 37.7749, -122.4194, 10, 0, CONCAT(CURDATE(), ' 08:00:00'), TRUE),
(2, 37.7752, -122.4190, 8, 5.2, CONCAT(CURDATE(), ' 08:05:00'), TRUE),
(2, 37.7755, -122.4185, 12, 8.1, CONCAT(CURDATE(), ' 08:10:00'), TRUE),
(2, 37.7760, -122.4180, 9, 6.5, CONCAT(CURDATE(), ' 08:15:00'), TRUE),
(2, 37.7749, -122.4194, 7, 0, CONCAT(CURDATE(), ' 09:05:00'), TRUE), -- At shop 1
(2, 37.7749, -122.4194, 8, 0, CONCAT(CURDATE(), ' 09:38:00'), TRUE), -- Leaving shop 1
(2, 37.7620, -122.4160, 10, 12.3, CONCAT(CURDATE(), ' 09:50:00'), TRUE), -- In transit
(2, 37.7599, -122.4148, 6, 0, CONCAT(CURDATE(), ' 10:20:00'), TRUE), -- At shop 5
(2, 37.7599, -122.4148, 7, 0, CONCAT(CURDATE(), ' 10:30:00'), TRUE); -- Still at shop 5

-- Jane Smith GPS trail today
INSERT INTO employee_gps_logs (employee_id, latitude, longitude, accuracy, speed, timestamp, is_synced) VALUES
(3, 37.8044, -122.2711, 12, 0, CONCAT(CURDATE(), ' 07:45:00'), TRUE),
(3, 37.8050, -122.2700, 10, 7.8, CONCAT(CURDATE(), ' 08:00:00'), TRUE),
(3, 37.8055, -122.2690, 11, 9.2, CONCAT(CURDATE(), ' 08:15:00'), TRUE);

-- Mike Johnson GPS trail today
INSERT INTO employee_gps_logs (employee_id, latitude, longitude, accuracy, speed, timestamp, is_synced) VALUES
(4, 37.3861, -122.0839, 9, 0, CONCAT(CURDATE(), ' 08:15:00'), TRUE),
(4, 37.3870, -122.0850, 8, 6.3, CONCAT(CURDATE(), ' 08:30:00'), TRUE),
(4, 37.3880, -122.0860, 10, 8.7, CONCAT(CURDATE(), ' 08:45:00'), TRUE);

-- Robert Brown GPS trail today
INSERT INTO employee_gps_logs (employee_id, latitude, longitude, accuracy, speed, timestamp, is_synced) VALUES
(6, 37.7599, -122.4148, 8, 0, CONCAT(CURDATE(), ' 08:30:00'), TRUE),
(6, 37.7599, -122.4148, 7, 0, CONCAT(CURDATE(), ' 09:00:00'), TRUE), -- At shop 5
(6, 37.7599, -122.4148, 9, 0, CONCAT(CURDATE(), ' 09:40:00'), TRUE), -- Leaving shop 5
(6, 37.7620, -122.4320, 10, 11.5, CONCAT(CURDATE(), ' 09:55:00'), TRUE); -- In transit

-- ============================================================
-- Sample Notifications
-- ============================================================

INSERT INTO notifications (employee_id, title, body, type, data, is_read, sent_at) VALUES
(2, 'Route Assigned', 'You have been assigned SF Downtown Route for today', 'route', '{"route_id": 1, "route_name": "SF Downtown Route"}', TRUE, CONCAT(CURDATE(), ' 07:00:00')),
(2, 'Shop Check-in Confirmed', 'Successfully checked in at Downtown Market', 'shop', '{"shop_id": 1, "shop_name": "Downtown Market"}', TRUE, CONCAT(CURDATE(), ' 09:05:00')),
(3, 'Route Assigned', 'You have been assigned East Bay Route for today', 'route', '{"route_id": 2, "route_name": "East Bay Route"}', TRUE, CONCAT(CURDATE(), ' 07:00:00')),
(4, 'Route Assigned', 'You have been assigned Peninsula Route for today', 'route', '{"route_id": 3, "route_name": "Peninsula Route"}', FALSE, CONCAT(CURDATE(), ' 07:00:00')),
(6, 'Route Assigned', 'You have been assigned SF West Side Route for today', 'route', '{"route_id": 4, "route_name": "SF West Side Route"}', TRUE, CONCAT(CURDATE(), ' 07:00:00'));

-- ============================================================
-- Sample Audit Logs
-- ============================================================

INSERT INTO audit_logs (user_id, action, table_name, record_id, old_values, new_values, ip_address, created_at) VALUES
(1, 'CREATE', 'routes', 1, NULL, '{"name": "SF Downtown Route", "code": "ROUTE001"}', '192.168.1.100', DATE_SUB(NOW(), INTERVAL 7 DAY)),
(1, 'CREATE', 'employee_routes', 1, NULL, '{"employee_id": 2, "route_id": 1, "assigned_date": "' || CURDATE() || '"}', '192.168.1.100', CONCAT(CURDATE(), ' 06:00:00')),
(1, 'UPDATE', 'employees', 2, '{"status": "inactive"}', '{"status": "active"}', '192.168.1.100', DATE_SUB(NOW(), INTERVAL 5 DAY)),
(2, 'LOGIN', 'employees', 2, NULL, '{"login_time": "' || CONCAT(CURDATE(), ' 08:00:00') || '"}', '192.168.1.150', CONCAT(CURDATE(), ' 08:00:00'));

-- Re-enable foreign key checks
SET FOREIGN_KEY_CHECKS = 1;

-- ============================================================
-- Verification Queries
-- ============================================================

-- Check employee count
SELECT 'Total Employees' AS metric, COUNT(*) AS count FROM employees WHERE deleted_at IS NULL;

-- Check shop count
SELECT 'Total Shops' AS metric, COUNT(*) AS count FROM shops WHERE deleted_at IS NULL;

-- Check route count
SELECT 'Total Routes' AS metric, COUNT(*) AS count FROM routes WHERE deleted_at IS NULL;

-- Check today's active routes
SELECT 'Today Active Routes' AS metric, COUNT(*) AS count FROM employee_routes 
WHERE assigned_date = CURDATE() AND status IN ('pending', 'in_progress');

-- Check today's attendance
SELECT 'Today Logged In Employees' AS metric, COUNT(*) AS count FROM attendance_logs 
WHERE DATE(login_time) = CURDATE();

-- Sample route progress view
SELECT * FROM v_route_progress WHERE assigned_date = CURDATE();

-- ============================================================
-- End of Sample Data
-- ============================================================
