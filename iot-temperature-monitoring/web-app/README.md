# Web Application - IoT Temperature Monitoring

Aplicație web Node.js cu Express care primește date MQTT de la senzori, le salvează în MySQL și oferă o interfață de vizualizare.

## Cerințe

- **Node.js** (versiunea 14 sau mai recentă)
- **MySQL** (versiunea 5.7 sau mai recentă)
- **Broker MQTT** (Mosquitto)

## Instalare

### 1. Instalează Node.js

**Windows:**
- Download de pe https://nodejs.org/
- Instalează versiunea LTS (Long Term Support)

**Linux (Ubuntu/Debian):**
```bash
curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
sudo apt-get install -y nodejs
```

**macOS:**
```bash
brew install node
```

Verifică instalarea:
```bash
node --version
npm --version
```

### 2. Instalează MySQL

**Windows:**
- Download MySQL Installer de pe https://dev.mysql.com/downloads/installer/
- Instalează MySQL Server

**Linux (Ubuntu/Debian):**
```bash
sudo apt-get update
sudo apt-get install mysql-server
sudo mysql_secure_installation
```

**macOS:**
```bash
brew install mysql
brew services start mysql
```

### 3. Instalează Mosquitto MQTT Broker

**Windows:**
- Download de pe https://mosquitto.org/download/
- Instalează și pornește serviciul

**Linux (Ubuntu/Debian):**
```bash
sudo apt-get install mosquitto mosquitto-clients
sudo systemctl enable mosquitto
sudo systemctl start mosquitto
```

**macOS:**
```bash
brew install mosquitto
brew services start mosquitto
```

Verifică că Mosquitto rulează:
```bash
mosquitto -v
```

## Configurare Bază de Date

1. **Conectează-te la MySQL:**
```bash
mysql -u root -p
```

2. **Creează baza de date și tabelele:**
```sql
-- Creează baza de date
CREATE DATABASE iot_monitoring;
USE iot_monitoring;

-- Tabel pentru senzori
CREATE TABLE sensors (
    sensor_id INT PRIMARY KEY AUTO_INCREMENT,
    sensor_name VARCHAR(100) NOT NULL,
    location VARCHAR(200),
    device_id VARCHAR(50) UNIQUE NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Tabel pentru citiri
CREATE TABLE temperature_readings (
    reading_id BIGINT PRIMARY KEY AUTO_INCREMENT,
    sensor_id INT NOT NULL,
    temperature DECIMAL(5,2) NOT NULL,
    humidity DECIMAL(5,2) NOT NULL,
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    quality ENUM('good', 'fair', 'poor') DEFAULT 'good',
    FOREIGN KEY (sensor_id) REFERENCES sensors(sensor_id)
);

-- Indexuri pentru performanță
CREATE INDEX idx_timestamp ON temperature_readings(timestamp);
CREATE INDEX idx_sensor_time ON temperature_readings(sensor_id, timestamp);

-- Inserează un senzor implicit
INSERT INTO sensors (sensor_name, location, device_id)
VALUES ('ESP32 Senzor Principal', 'Living Room', 'ESP32_001');
```

3. **Ieși din MySQL:**
```sql
EXIT;
```

## Configurare Aplicație

1. **Navighează în folderul web-app:**
```bash
cd web-app
```

2. **Instalează dependențele:**
```bash
npm install
```

3. **Editează configurarea în server.js:**

Deschide `server.js` și modifică:

```javascript
// Configurare MQTT Broker
const MQTT_BROKER = 'mqtt://localhost:1883';  // Schimbă cu IP-ul dacă e pe alt PC

// Configurare bază de date MySQL
const DB_CONFIG = {
  host: 'localhost',
  user: 'root',
  password: 'parola_ta_mysql',  // IMPORTANT: SCHIMBĂ CU PAROLA TA
  database: 'iot_monitoring'
};
```

## Rulare

### Pornire server:

```bash
npm start
```

Sau cu auto-restart la modificări (development):
```bash
npm run dev
```

Ar trebui să vezi:
```
========================================
IoT Temperature Monitoring Server
========================================
✓ Conectat la baza de date MySQL
✓ Conectat la broker-ul MQTT
✓ Abonat la topic: sensors/temperature/data
✓ Abonat la topic: sensors/temperature/status
✓ Server web pornit pe http://localhost:3000
========================================
```

### Acces la interfața web:

Deschide browser-ul la:
```
http://localhost:3000
```

## Testare Fără ESP32

Dacă nu ai încă ESP32 conectat, poți testa cu date simulate:

### Opțiunea 1: API Test Endpoint
```bash
curl -X POST http://localhost:3000/api/test
```

### Opțiunea 2: Mosquitto Publish Manual
```bash
mosquitto_pub -h localhost -t sensors/temperature/data -m '{"device_id":"TEST","temperature":23.5,"humidity":55.2,"timestamp":1234567890}'
```

## API Endpoints

| Endpoint | Metodă | Descriere |
|----------|--------|-----------|
| `/` | GET | Interfață web (dashboard) |
| `/api/latest` | GET | Ultimele date primite |
| `/api/readings` | GET | Toate citirile (cu paginare) |
| `/api/readings/24h` | GET | Date din ultimele 24 ore |
| `/api/stats` | GET | Statistici (medie, min, max) |
| `/api/hourly` | GET | Date agregate pe ore |
| `/api/test` | POST | Generează date de test |

### Exemple API:

**Ultimele date:**
```bash
curl http://localhost:3000/api/latest
```

**Statistici 24h:**
```bash
curl http://localhost:3000/api/stats
```

**Date pe ore (ultimele 7 zile):**
```bash
curl http://localhost:3000/api/hourly?days=7
```

## Structura Proiectului

```
web-app/
├── server.js           # Server Express + MQTT client
├── package.json        # Dependențe npm
├── public/             # Frontend
│   └── index.html      # Dashboard web
└── README.md          # Acest fișier
```

## Troubleshooting

**Server nu pornește:**
- Verifică dacă MySQL rulează: `sudo systemctl status mysql`
- Verifică username/password MySQL în `server.js`
- Verifică dacă portul 3000 e liber: `lsof -i :3000`

**Nu primește date MQTT:**
- Verifică dacă Mosquitto rulează: `sudo systemctl status mosquitto`
- Testează cu: `mosquitto_pub -t test -m "hello"`
- Verifică firewall-ul (portul 1883)

**Erori la salvare în MySQL:**
- Verifică dacă tabelele există: `SHOW TABLES;`
- Verifică dacă există sensor cu ID 1: `SELECT * FROM sensors;`
- Verifică permissions MySQL user

**Interfața web nu se încarcă:**
- Verifică console-ul browser (F12) pentru erori
- Verifică dacă serverul rulează pe portul 3000
- Clear cache browser (Ctrl+Shift+R)

## Dependențe

Instalate automat cu `npm install`:

- **express** - Framework web pentru Node.js
- **mqtt** - Client MQTT pentru comunicare cu broker
- **mysql2** - Driver MySQL cu suport pentru promises
- **cors** - Cross-Origin Resource Sharing

## Securitate

IMPORTANT pentru producție:

1. **Nu folosi parole în clar** - folosește variabile de mediu:
   ```bash
   export DB_PASSWORD="parola_ta"
   ```

2. **Activează autentificare MQTT:**
   ```bash
   mosquitto_passwd -c /etc/mosquitto/passwd username
   ```

3. **Folosește HTTPS** pentru interfața web

4. **Limitează accesul la API** (rate limiting, authentication)

## Licență

MIT License - folosește și modifică liber!
