-- ================================================
-- IoT Temperature Monitoring System
-- Database Schema - MySQL
-- ================================================

-- Creează baza de date
CREATE DATABASE IF NOT EXISTS iot_monitoring
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE iot_monitoring;

-- ================================================
-- Tabel: sensors
-- Stochează informațiile despre senzori
-- ================================================

CREATE TABLE IF NOT EXISTS sensors (
    sensor_id INT PRIMARY KEY AUTO_INCREMENT COMMENT 'ID unic al senzorului',
    sensor_name VARCHAR(100) NOT NULL COMMENT 'Nume identificare senzor',
    location VARCHAR(200) COMMENT 'Locația fizică a senzorului',
    device_id VARCHAR(50) UNIQUE NOT NULL COMMENT 'MAC address sau ID hardware',
    sensor_type VARCHAR(50) DEFAULT 'DHT22' COMMENT 'Tipul senzorului',
    status ENUM('active', 'inactive', 'maintenance') DEFAULT 'active' COMMENT 'Status senzor',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT 'Data înregistrării',
    last_seen TIMESTAMP NULL DEFAULT NULL COMMENT 'Ultima dată când a trimis date',
    INDEX idx_device_id (device_id),
    INDEX idx_status (status)
) ENGINE=InnoDB COMMENT='Informații despre senzorii IoT';

-- ================================================
-- Tabel: temperature_readings
-- Stochează citirile de temperatură și umiditate
-- ================================================

CREATE TABLE IF NOT EXISTS temperature_readings (
    reading_id BIGINT PRIMARY KEY AUTO_INCREMENT COMMENT 'ID unic al citiri',
    sensor_id INT NOT NULL COMMENT 'Referință către senzor',
    temperature DECIMAL(5,2) NOT NULL COMMENT 'Temperatură în grade Celsius',
    humidity DECIMAL(5,2) NOT NULL COMMENT 'Umiditate relativă (%)',
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT 'Momentul citirii',
    quality ENUM('good', 'fair', 'poor') DEFAULT 'good' COMMENT 'Calitatea citirii',
    
    FOREIGN KEY (sensor_id) REFERENCES sensors(sensor_id) ON DELETE CASCADE,
    
    -- Indexuri pentru performanță
    INDEX idx_timestamp (timestamp),
    INDEX idx_sensor_time (sensor_id, timestamp),
    INDEX idx_quality (quality)
) ENGINE=InnoDB COMMENT='Citiri temperatură și umiditate';

-- ================================================
-- Tabel: alerts (opțional)
-- Stochează alertele generate
-- ================================================

CREATE TABLE IF NOT EXISTS alerts (
    alert_id BIGINT PRIMARY KEY AUTO_INCREMENT,
    sensor_id INT NOT NULL,
    alert_type ENUM('high_temp', 'low_temp', 'high_humidity', 'sensor_offline') NOT NULL,
    severity ENUM('info', 'warning', 'critical') DEFAULT 'warning',
    message TEXT,
    value DECIMAL(5,2),
    threshold DECIMAL(5,2),
    triggered_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    acknowledged BOOLEAN DEFAULT FALSE,
    acknowledged_at TIMESTAMP NULL DEFAULT NULL,
    
    FOREIGN KEY (sensor_id) REFERENCES sensors(sensor_id) ON DELETE CASCADE,
    INDEX idx_triggered (triggered_at),
    INDEX idx_acknowledged (acknowledged)
) ENGINE=InnoDB COMMENT='Alerte și notificări';

-- ================================================
-- Inserare date de test
-- ================================================

-- Inserează un senzor de test
INSERT INTO sensors (sensor_name, location, device_id, sensor_type)
VALUES 
    ('ESP32 Senzor Principal', 'Living Room', 'ESP32_001', 'DHT22'),
    ('ESP32 Senzor Dormitor', 'Bedroom', 'ESP32_002', 'DHT22')
ON DUPLICATE KEY UPDATE sensor_name = VALUES(sensor_name);

-- ================================================
-- View-uri utile
-- ================================================

-- View pentru citirile recente cu informații senzor
CREATE OR REPLACE VIEW recent_readings AS
SELECT 
    r.reading_id,
    r.temperature,
    r.humidity,
    r.timestamp,
    r.quality,
    s.sensor_name,
    s.location,
    s.device_id
FROM temperature_readings r
INNER JOIN sensors s ON r.sensor_id = s.sensor_id
WHERE r.timestamp >= NOW() - INTERVAL 24 HOUR
ORDER BY r.timestamp DESC;

-- View pentru statistici zilnice
CREATE OR REPLACE VIEW daily_statistics AS
SELECT 
    DATE(timestamp) as date,
    sensor_id,
    COUNT(*) as reading_count,
    AVG(temperature) as avg_temperature,
    MIN(temperature) as min_temperature,
    MAX(temperature) as max_temperature,
    AVG(humidity) as avg_humidity,
    MIN(humidity) as min_humidity,
    MAX(humidity) as max_humidity
FROM temperature_readings
GROUP BY DATE(timestamp), sensor_id
ORDER BY date DESC;

-- ================================================
-- Stored Procedures
-- ================================================

-- Procedură pentru ștergerea datelor vechi (cleanup)
DELIMITER //

CREATE PROCEDURE cleanup_old_readings(IN days_to_keep INT)
BEGIN
    DELETE FROM temperature_readings
    WHERE timestamp < NOW() - INTERVAL days_to_keep DAY;
    
    SELECT ROW_COUNT() as deleted_rows;
END //

DELIMITER ;

-- Procedură pentru obținerea statisticilor pe interval
DELIMITER //

CREATE PROCEDURE get_period_stats(
    IN p_sensor_id INT,
    IN p_hours INT
)
BEGIN
    SELECT 
        COUNT(*) as total_readings,
        AVG(temperature) as avg_temp,
        MIN(temperature) as min_temp,
        MAX(temperature) as max_temp,
        STDDEV(temperature) as stddev_temp,
        AVG(humidity) as avg_humidity,
        MIN(humidity) as min_humidity,
        MAX(humidity) as max_humidity,
        STDDEV(humidity) as stddev_humidity
    FROM temperature_readings
    WHERE sensor_id = p_sensor_id
    AND timestamp >= NOW() - INTERVAL p_hours HOUR;
END //

DELIMITER ;

-- ================================================
-- Events pentru mentenanță automată (opțional)
-- ================================================

-- Activează event scheduler
SET GLOBAL event_scheduler = ON;

-- Event pentru ștergerea datelor mai vechi de 90 zile
CREATE EVENT IF NOT EXISTS cleanup_old_data
ON SCHEDULE EVERY 1 DAY
STARTS CURRENT_TIMESTAMP
DO
    DELETE FROM temperature_readings 
    WHERE timestamp < NOW() - INTERVAL 90 DAY;

-- Event pentru actualizarea last_seen pe senzori
CREATE EVENT IF NOT EXISTS update_sensor_last_seen
ON SCHEDULE EVERY 1 HOUR
STARTS CURRENT_TIMESTAMP
DO
    UPDATE sensors s
    SET last_seen = (
        SELECT MAX(timestamp)
        FROM temperature_readings r
        WHERE r.sensor_id = s.sensor_id
    );

-- ================================================
-- Trigger pentru detectare senzori offline
-- ================================================

DELIMITER //

CREATE TRIGGER after_reading_insert
AFTER INSERT ON temperature_readings
FOR EACH ROW
BEGIN
    -- Actualizează last_seen pentru senzor
    UPDATE sensors
    SET last_seen = NEW.timestamp
    WHERE sensor_id = NEW.sensor_id;
    
    -- Verifică praguri pentru alerte
    IF NEW.temperature > 30 THEN
        INSERT INTO alerts (sensor_id, alert_type, severity, message, value, threshold)
        VALUES (NEW.sensor_id, 'high_temp', 'warning', 
                'Temperatură ridicată detectată', NEW.temperature, 30.00);
    END IF;
    
    IF NEW.temperature < 15 THEN
        INSERT INTO alerts (sensor_id, alert_type, severity, message, value, threshold)
        VALUES (NEW.sensor_id, 'low_temp', 'warning', 
                'Temperatură scăzută detectată', NEW.temperature, 15.00);
    END IF;
    
    IF NEW.humidity > 70 THEN
        INSERT INTO alerts (sensor_id, alert_type, severity, message, value, threshold)
        VALUES (NEW.sensor_id, 'high_humidity', 'info', 
                'Umiditate ridicată detectată', NEW.humidity, 70.00);
    END IF;
END //

DELIMITER ;

-- ================================================
-- Comentarii finale
-- ================================================

-- Schema completă pentru IoT Temperature Monitoring System
-- 
-- Caracteristici:
-- - Suport pentru multiple senzori
-- - Indexare optimizată pentru query-uri rapide
-- - View-uri pentru accesare ușoară a datelor
-- - Stored procedures pentru operațiuni comune
-- - Events pentru mentenanță automată
-- - Triggers pentru alerte automate
--
-- Utilizare:
-- 1. Importă acest fișier: mysql -u root -p < schema.sql
-- 2. Verifică tabelele: SHOW TABLES;
-- 3. Testează cu date: SELECT * FROM sensors;
