/*
 * IoT Temperature Monitoring - Node.js Backend Server
 * 
 * Acest server:
 * - Se conectează la broker-ul MQTT și primește date de la senzori
 * - Salvează datele în baza de date MySQL
 * - Oferă un API REST pentru acces la date
 * - Servește interfața web pentru vizualizare
 * 
 * Rulare: node server.js
 */

const express = require('express');
const mqtt = require('mqtt');
const mysql = require('mysql2/promise');
const cors = require('cors');
const path = require('path');

// ==================== CONFIGURARE ====================

const PORT = 3000;                              // Portul serverului web
const MQTT_BROKER = 'mqtt://localhost:1883';    // Adresa broker MQTT
const MQTT_TOPIC_DATA = 'sensors/temperature/data';
const MQTT_TOPIC_STATUS = 'sensors/temperature/status';

// Configurare bază de date MySQL
const DB_CONFIG = {
  host: 'localhost',
  user: 'root',
  password: 'password',        // Schimbă cu parola ta MySQL
  database: 'iot_monitoring',
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0
};

// ==================== INIȚIALIZARE EXPRESS ====================

const app = express();

// Middleware
app.use(cors());
app.use(express.json());
app.use(express.static('public'));  // Servește fișiere statice din folderul 'public'

// ==================== INIȚIALIZARE BAZĂ DE DATE ====================

let db;

async function initDatabase() {
  try {
    db = await mysql.createPool(DB_CONFIG);
    console.log('✓ Conectat la baza de date MySQL');
    
    // Testează conexiunea
    const connection = await db.getConnection();
    await connection.ping();
    connection.release();
    
  } catch (error) {
    console.error('✗ Eroare la conectarea la baza de date:', error.message);
    process.exit(1);
  }
}

// ==================== INIȚIALIZARE MQTT CLIENT ====================

let mqttClient;
let latestReading = null;  // Ultimele date primite

function initMQTT() {
  mqttClient = mqtt.connect(MQTT_BROKER);
  
  mqttClient.on('connect', () => {
    console.log('✓ Conectat la broker-ul MQTT');
    
    // Abonare la topicuri
    mqttClient.subscribe(MQTT_TOPIC_DATA, (err) => {
      if (!err) {
        console.log(`✓ Abonat la topic: ${MQTT_TOPIC_DATA}`);
      } else {
        console.error('✗ Eroare la abonare:', err);
      }
    });
    
    mqttClient.subscribe(MQTT_TOPIC_STATUS, (err) => {
      if (!err) {
        console.log(`✓ Abonat la topic: ${MQTT_TOPIC_STATUS}`);
      }
    });
  });
  
  mqttClient.on('message', async (topic, message) => {
    try {
      const data = JSON.parse(message.toString());
      
      if (topic === MQTT_TOPIC_DATA) {
        console.log('📊 Date primite de la senzor:', data);
        
        // Salvează în baza de date
        await saveReading(data);
        
        // Păstrează ultima citire pentru /api/latest
        latestReading = {
          ...data,
          received_at: new Date().toISOString()
        };
      }
      
      if (topic === MQTT_TOPIC_STATUS) {
        console.log('📡 Status primit:', data);
      }
      
    } catch (error) {
      console.error('✗ Eroare la procesarea mesajului MQTT:', error.message);
    }
  });
  
  mqttClient.on('error', (error) => {
    console.error('✗ Eroare MQTT:', error.message);
  });
  
  mqttClient.on('offline', () => {
    console.log('⚠ MQTT offline - se încearcă reconectarea...');
  });
  
  mqttClient.on('reconnect', () => {
    console.log('🔄 Reconectare la MQTT...');
  });
}

// ==================== FUNCȚII BAZĂ DE DATE ====================

async function saveReading(data) {
  try {
    const query = `
      INSERT INTO temperature_readings (sensor_id, temperature, humidity)
      VALUES (1, ?, ?)
    `;
    
    await db.execute(query, [data.temperature, data.humidity]);
    console.log('✓ Date salvate în baza de date');
    
  } catch (error) {
    console.error('✗ Eroare la salvarea datelor:', error.message);
  }
}

// ==================== API ENDPOINTS ====================

// GET /api/latest - Ultimele date primite
app.get('/api/latest', (req, res) => {
  if (latestReading) {
    res.json({
      success: true,
      data: latestReading
    });
  } else {
    res.status(404).json({
      success: false,
      message: 'Nu există date disponibile'
    });
  }
});

// GET /api/readings - Toate citirile (cu paginare)
app.get('/api/readings', async (req, res) => {
  try {
    const limit = parseInt(req.query.limit) || 100;
    const offset = parseInt(req.query.offset) || 0;
    
    const query = `
      SELECT 
        reading_id,
        temperature,
        humidity,
        timestamp,
        quality
      FROM temperature_readings
      ORDER BY timestamp DESC
      LIMIT ? OFFSET ?
    `;
    
    const [rows] = await db.execute(query, [limit, offset]);
    
    res.json({
      success: true,
      count: rows.length,
      data: rows
    });
    
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message
    });
  }
});

// GET /api/readings/24h - Date din ultimele 24 ore
app.get('/api/readings/24h', async (req, res) => {
  try {
    const query = `
      SELECT 
        reading_id,
        temperature,
        humidity,
        timestamp
      FROM temperature_readings
      WHERE timestamp >= NOW() - INTERVAL 24 HOUR
      ORDER BY timestamp ASC
    `;
    
    const [rows] = await db.execute(query);
    
    res.json({
      success: true,
      count: rows.length,
      data: rows
    });
    
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message
    });
  }
});

// GET /api/stats - Statistici
app.get('/api/stats', async (req, res) => {
  try {
    const hours = parseInt(req.query.hours) || 24;
    
    const query = `
      SELECT 
        COUNT(*) as total_readings,
        AVG(temperature) as avg_temp,
        MIN(temperature) as min_temp,
        MAX(temperature) as max_temp,
        AVG(humidity) as avg_humidity,
        MIN(humidity) as min_humidity,
        MAX(humidity) as max_humidity
      FROM temperature_readings
      WHERE timestamp >= NOW() - INTERVAL ? HOUR
    `;
    
    const [rows] = await db.execute(query, [hours]);
    
    res.json({
      success: true,
      period: `${hours} hours`,
      data: rows[0]
    });
    
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message
    });
  }
});

// GET /api/hourly - Date agregate pe ore
app.get('/api/hourly', async (req, res) => {
  try {
    const days = parseInt(req.query.days) || 7;
    
    const query = `
      SELECT 
        DATE_FORMAT(timestamp, '%Y-%m-%d %H:00:00') as hour,
        AVG(temperature) as avg_temp,
        AVG(humidity) as avg_humidity,
        COUNT(*) as reading_count
      FROM temperature_readings
      WHERE timestamp >= NOW() - INTERVAL ? DAY
      GROUP BY DATE_FORMAT(timestamp, '%Y-%m-%d %H:00:00')
      ORDER BY hour ASC
    `;
    
    const [rows] = await db.execute(query, [days]);
    
    res.json({
      success: true,
      count: rows.length,
      data: rows
    });
    
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message
    });
  }
});

// POST /api/test - Endpoint de test pentru simulare date
app.post('/api/test', async (req, res) => {
  try {
    const testData = {
      device_id: 'TEST_DEVICE',
      temperature: (Math.random() * 10 + 20).toFixed(2),  // 20-30°C
      humidity: (Math.random() * 20 + 40).toFixed(2),      // 40-60%
      timestamp: Date.now()
    };
    
    await saveReading(testData);
    latestReading = testData;
    
    res.json({
      success: true,
      message: 'Date de test salvate',
      data: testData
    });
    
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message
    });
  }
});

// GET / - Servește pagina principală
app.get('/', (req, res) => {
  res.sendFile(path.join(__dirname, 'public', 'index.html'));
});

// ==================== ERROR HANDLING ====================

app.use((err, req, res, next) => {
  console.error('Server error:', err);
  res.status(500).json({
    success: false,
    message: 'Internal server error'
  });
});

// ==================== PORNIRE SERVER ====================

async function startServer() {
  console.log('========================================');
  console.log('IoT Temperature Monitoring Server');
  console.log('========================================');
  
  // Inițializează baza de date
  await initDatabase();
  
  // Inițializează client MQTT
  initMQTT();
  
  // Pornește serverul Express
  app.listen(PORT, () => {
    console.log(`✓ Server web pornit pe http://localhost:${PORT}`);
    console.log('========================================');
    console.log('Endpoints disponibile:');
    console.log(`  GET  /                  - Interfață web`);
    console.log(`  GET  /api/latest        - Ultimele date`);
    console.log(`  GET  /api/readings      - Toate citirile`);
    console.log(`  GET  /api/readings/24h  - Date 24h`);
    console.log(`  GET  /api/stats         - Statistici`);
    console.log(`  GET  /api/hourly        - Medie pe ore`);
    console.log(`  POST /api/test          - Simulare date`);
    console.log('========================================');
  });
}

// Pornește serverul
startServer().catch(error => {
  console.error('✗ Eroare la pornirea serverului:', error);
  process.exit(1);
});

// Oprire grațioasă
process.on('SIGINT', async () => {
  console.log('\n⚠ Oprire server...');
  
  if (mqttClient) {
    mqttClient.end();
  }
  
  if (db) {
    await db.end();
  }
  
  process.exit(0);
});
