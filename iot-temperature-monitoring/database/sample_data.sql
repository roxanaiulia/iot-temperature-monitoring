-- ================================================
-- IoT Temperature Monitoring System
-- Sample Data for Testing
-- ================================================

USE iot_monitoring;

-- ================================================
-- Date de test pentru senzori
-- ================================================

-- Inserează câțiva senzori de test
INSERT INTO sensors (sensor_name, location, device_id, sensor_type, status) VALUES
('ESP32 Living Room', 'Apartament 2, Living', 'AA:BB:CC:DD:EE:01', 'DHT22', 'active'),
('ESP32 Bedroom', 'Apartament 2, Dormitor', 'AA:BB:CC:DD:EE:02', 'DHT22', 'active'),
('ESP32 Kitchen', 'Apartament 2, Bucătărie', 'AA:BB:CC:DD:EE:03', 'DHT22', 'active'),
('ESP32 Bathroom', 'Apartament 2, Baie', 'AA:BB:CC:DD:EE:04', 'DHT22', 'inactive')
ON DUPLICATE KEY UPDATE 
    sensor_name = VALUES(sensor_name),
    location = VALUES(location);

-- ================================================
-- Generare date de test pentru ultimele 7 zile
-- ================================================

-- Procedură pentru generarea datelor random
DELIMITER //

CREATE PROCEDURE IF NOT EXISTS generate_sample_data(
    IN p_sensor_id INT,
    IN p_days INT
)
BEGIN
    DECLARE i INT DEFAULT 0;
    DECLARE total_records INT DEFAULT p_days * 24 * 6; -- 6 citiri pe oră
    DECLARE temp DECIMAL(5,2);
    DECLARE hum DECIMAL(5,2);
    DECLARE ts TIMESTAMP;
    
    WHILE i < total_records DO
        -- Generează temperatură random între 18-28°C cu variație ciclică zilnică
        SET temp = 23.0 + 
                   (RAND() * 4 - 2) +  -- Variație random ±2°C
                   SIN(i * 0.26) * 3;   -- Variație ciclică zilnică ±3°C
        
        -- Generează umiditate random între 40-70%
        SET hum = 55.0 + 
                  (RAND() * 20 - 10) +  -- Variație random ±10%
                  COS(i * 0.13) * 5;    -- Variație ciclică ±5%
        
        -- Calculează timestamp (acum - interval)
        SET ts = NOW() - INTERVAL (total_records - i) * 10 MINUTE;
        
        -- Inserează citirea
        INSERT INTO temperature_readings (sensor_id, temperature, humidity, timestamp, quality)
        VALUES (
            p_sensor_id,
            ROUND(temp, 2),
            ROUND(hum, 2),
            ts,
            CASE 
                WHEN RAND() > 0.9 THEN 'fair'
                WHEN RAND() > 0.95 THEN 'poor'
                ELSE 'good'
            END
        );
        
        SET i = i + 1;
    END WHILE;
    
    SELECT CONCAT('Generated ', total_records, ' sample readings') as result;
END //

DELIMITER ;

-- Generează date de test pentru fiecare senzor activ
-- Atenție: Acest pas poate dura câteva minute!

-- Senzor 1: Ultimele 7 zile
CALL generate_sample_data(1, 7);

-- Senzor 2: Ultimele 3 zile
CALL generate_sample_data(2, 3);

-- Senzor 3: Ultimele 24 ore
CALL generate_sample_data(3, 1);

-- ================================================
-- Date manuale de test (citiri specifice)
-- ================================================

-- Citiri normale
INSERT INTO temperature_readings (sensor_id, temperature, humidity, timestamp) VALUES
(1, 22.5, 55.0, NOW() - INTERVAL 30 MINUTE),
(1, 22.8, 54.5, NOW() - INTERVAL 20 MINUTE),
(1, 23.1, 54.0, NOW() - INTERVAL 10 MINUTE);

-- Citiri cu temperatură ridicată (pentru testare alerte)
INSERT INTO temperature_readings (sensor_id, temperature, humidity, timestamp) VALUES
(2, 31.5, 58.0, NOW() - INTERVAL 5 MINUTE),
(2, 32.0, 59.0, NOW() - INTERVAL 2 MINUTE);

-- Citiri cu temperatură scăzută
INSERT INTO temperature_readings (sensor_id, temperature, humidity, timestamp) VALUES
(3, 14.5, 65.0, NOW() - INTERVAL 15 MINUTE),
(3, 13.8, 66.0, NOW() - INTERVAL 8 MINUTE);

-- Citiri cu umiditate ridicată
INSERT INTO temperature_readings (sensor_id, temperature, humidity, timestamp) VALUES
(1, 24.0, 72.0, NOW() - INTERVAL 3 MINUTE),
(1, 24.2, 73.5, NOW() - INTERVAL 1 MINUTE);

-- ================================================
-- Verificare date inserate
-- ================================================

-- Număr total de citiri per senzor
SELECT 
    s.sensor_name,
    s.location,
    COUNT(r.reading_id) as total_readings,
    MIN(r.timestamp) as first_reading,
    MAX(r.timestamp) as last_reading
FROM sensors s
LEFT JOIN temperature_readings r ON s.sensor_id = r.sensor_id
GROUP BY s.sensor_id, s.sensor_name, s.location;

-- Ultimele 10 citiri
SELECT 
    s.sensor_name,
    r.temperature,
    r.humidity,
    r.timestamp,
    r.quality
FROM temperature_readings r
INNER JOIN sensors s ON r.sensor_id = s.sensor_id
ORDER BY r.timestamp DESC
LIMIT 10;

-- Statistici generale
SELECT 
    COUNT(*) as total_readings,
    AVG(temperature) as avg_temperature,
    MIN(temperature) as min_temperature,
    MAX(temperature) as max_temperature,
    AVG(humidity) as avg_humidity
FROM temperature_readings;

-- ================================================
-- Curățare date de test (dacă este necesar)
-- ================================================

-- ATENȚIE: Decomentează doar dacă vrei să ștergi toate datele de test!
-- DELETE FROM temperature_readings;
-- DELETE FROM alerts;
-- DELETE FROM sensors WHERE device_id LIKE 'AA:BB:CC:DD:EE:%';

-- Reset auto-increment
-- ALTER TABLE temperature_readings AUTO_INCREMENT = 1;
-- ALTER TABLE sensors AUTO_INCREMENT = 1;
-- ALTER TABLE alerts AUTO_INCREMENT = 1;
