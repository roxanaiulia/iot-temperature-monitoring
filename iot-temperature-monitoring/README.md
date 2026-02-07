# IoT Temperature Monitoring System

Sistem complet de monitorizare a temperaturii și umidității folosind ESP32, protocol MQTT, Node.js și MySQL.

## Descriere

Acest proiect implementează un sistem IoT end-to-end pentru monitorizarea în timp real a parametrilor de mediu (temperatură și umiditate). Sistemul folosește:

- **ESP32** cu senzor DHT22 pentru colectarea datelor
- **MQTT** pentru comunicare lightweight între dispozitive
- **Node.js + Express** pentru procesare backend
- **MySQL** pentru stocare date persistente
- **Chart.js** pentru vizualizare interactivă web

## Caracteristici

- Monitorizare în timp real a temperaturii și umidității
- Transmisie wireless prin WiFi/MQTT
- Dashboard web responsive și modern
- Grafice interactive pentru istoric date
- Statistici automate (medie, min, max)
- Sistem de alerte pentru valori extreme
- API REST pentru integrări
- Stocare persistentă în baza de date
- Suport pentru multiple senzori
- Arhitectură scalabilă

## Arhitectură Sistem

```
┌─────────────┐         MQTT          ┌──────────────┐
│  ESP32 +    │ ──── Publish ─────>   │   Mosquitto  │
│  DHT22      │     (WiFi)            │   Broker     │
└─────────────┘                       └──────┬───────┘
                                             │
                                        Subscribe
                                             │
                                             ▼
                                    ┌─────────────────┐
                                    │   Node.js App   │
                                    │   + Express     │
                                    └────────┬────────┘
                                             │
                                     Save    │    Serve
                                             │
                            ┌────────────────┼────────────────┐
                            ▼                                 ▼
                     ┌─────────────┐                  ┌──────────────┐
                     │    MySQL    │                  │  Web Browser │
                     │   Database  │                  │  Dashboard   │
                     └─────────────┘                  └──────────────┘
```

## Cerințe Preliminare

- ESP32 Development Board
- Senzor DHT22 (AM2302)
- Node.js (versiunea 14 sau mai recentă)
- MySQL (versiunea 5.7 sau mai recentă)
- Mosquitto MQTT Broker

## Instalare

### 1. Clonare Repository

```bash
git clone https://github.com/roxanaiulia/iot-temperature-monitoring.git
cd iot-temperature-monitoring
```

### 2. Configurare Hardware

Conectați DHT22 la ESP32 conform instrucțiunilor din `esp32-sensor/README.md`:

```
DHT22 VCC  → ESP32 3.3V
DHT22 DATA → ESP32 GPIO4 (cu rezistență pull-up 10kΩ)
DHT22 GND  → ESP32 GND
```

Încărcați codul Arduino pe ESP32 și configurați credentialele WiFi.

### 3. Configurare Backend

**Instalare MySQL și Mosquitto:**

```bash
sudo apt-get update
sudo apt-get install mysql-server mosquitto
```

**Importare schemă bază de date:**

```bash
mysql -u root -p < database/schema.sql
```

**Instalare dependențe Node.js:**

```bash
cd web-app
npm install
```

**Configurare și pornire server:**

Editați `server.js` pentru a actualiza credentialele MySQL, apoi:

```bash
npm start
```

### 4. Accesare Dashboard

Deschideți browser-ul la adresa:

```
http://localhost:3000
```

## Structura Proiectului

```
iot-temperature-monitoring/
│
├── esp32-sensor/              # Cod Arduino pentru ESP32
│   ├── esp32_temperature_sensor.ino
│   └── README.md
│
├── web-app/                   # Aplicație web Node.js
│   ├── server.js             # Server Express + MQTT client
│   ├── package.json          # Dependențe npm
│   ├── public/               # Frontend
│   │   └── index.html        # Dashboard web
│   └── README.md
│
├── database/                  # Scripturi SQL
│   ├── schema.sql            # Schema MySQL
│   └── sample_data.sql       # Date de test
│
├── docs/                      # Documentație
│   ├── architecture.png      # Diagramă arhitectură
│   ├── setup-guide.md        # Ghid instalare
│   └── api-reference.md      # Documentație API
│
├── README.md                  # Acest fișier
└── LICENSE                    # Licență MIT
```

## Configurare Detaliată

### ESP32 + DHT22

Editați fișierul `esp32_temperature_sensor.ino`:

```cpp
const char* ssid = "NUME_RETEA";
const char* password = "PAROLA";
const char* mqtt_server = "192.168.1.100";
```

Pentru detalii complete, consultați `esp32-sensor/README.md`.

### MySQL Database

Creați baza de date și tabelele:

```bash
mysql -u root -p
```

```sql
CREATE DATABASE iot_monitoring;
SOURCE database/schema.sql;
```

Schema include tabele pentru senzori, citiri, și alerte cu indexare optimizată.

### Node.js Backend

Configurați conexiunea la baza de date în `server.js`:

```javascript
const DB_CONFIG = {
  host: 'localhost',
  user: 'root',
  password: 'parola_mysql',
  database: 'iot_monitoring'
};
```

Porniți serverul:

```bash
cd web-app
npm start
```

Pentru detalii complete, consultați `web-app/README.md`.

## API Documentation

### Endpoints Disponibile

| Endpoint | Metodă | Descriere |
|----------|--------|-----------|
| `/api/latest` | GET | Ultimele date de la senzori |
| `/api/readings` | GET | Istoric citiri (cu paginare) |
| `/api/readings/24h` | GET | Date ultimele 24 ore |
| `/api/stats` | GET | Statistici (avg, min, max) |
| `/api/hourly` | GET | Medie pe ore (7 zile) |
| `/api/test` | POST | Generare date de test |

### Exemple de Utilizare

**Obținere ultimele date:**

```bash
curl http://localhost:3000/api/latest
```

Răspuns:

```json
{
  "success": true,
  "data": {
    "device_id": "ESP32_001",
    "temperature": 23.5,
    "humidity": 55.2,
    "timestamp": "2025-02-04T12:30:45Z"
  }
}
```

**Statistici pentru ultimele 24 ore:**

```bash
curl http://localhost:3000/api/stats?hours=24
```

Pentru documentație API completă, consultați `docs/api-reference.md`.

## Dashboard Web

Interfața web oferă următoarele funcționalități:

- Afișare în timp real a temperaturii și umidității curente
- Grafice interactive pentru istoricul ultimelor 24 ore
- Statistici agregate (medie, minim, maxim)
- Alerte vizuale pentru valori care depășesc pragurile configurate
- Design responsive compatibil cu dispozitive mobile

## Testare

### Generare Date de Test

Pentru testare fără hardware ESP32:

```bash
mysql -u root -p iot_monitoring < database/sample_data.sql
```

Sau prin API:

```bash
curl -X POST http://localhost:3000/api/test
```

### Testare MQTT

Verificați funcționarea broker-ului MQTT:

```bash
# Terminal 1 - Subscribe
mosquitto_sub -h localhost -t sensors/temperature/data

# Terminal 2 - Publish
mosquitto_pub -h localhost -t sensors/temperature/data -m '{"device_id":"TEST","temperature":23.5,"humidity":55.2}'
```

## Securitate

Pentru deployare în producție, este recomandat să implementați următoarele măsuri de securitate:

### Autentificare MQTT

```bash
mosquitto_passwd -c /etc/mosquitto/passwd username
```

Configurați broker-ul pentru a solicita autentificare.

### Variabile de Mediu

Utilizați variabile de mediu pentru credențiale sensibile:

```bash
export DB_PASSWORD="parola_securizata"
export MQTT_USER="user"
export MQTT_PASS="pass"
```

### Criptare TLS/SSL

Configurați TLS/SSL pentru:
- Comunicare MQTT (port 8883)
- Server web (HTTPS)

### Măsuri Adiționale

- Implementați rate limiting pe endpoint-urile API
- Validați toate input-urile pentru a preveni SQL injection
- Utilizați prepared statements pentru query-uri SQL
- Implementați logging pentru monitorizare și audit

## Depanare

### ESP32 nu se conectează la WiFi

- Verificați corectitudinea SSID-ului și parolei
- Asigurați-vă că rețeaua WiFi este 2.4GHz (ESP32 nu suportă 5GHz)
- Verificați puterea semnalului WiFi în locația ESP32

### Nu se primesc date MQTT

Testați broker-ul:

```bash
mosquitto_pub -h localhost -t test -m "hello"
mosquitto_sub -h localhost -t test
```

Verificați firewall-ul:

```bash
sudo ufw allow 1883
```

### Erori la conectare MySQL

Verificați statusul serviciului:

```bash
sudo systemctl status mysql
```

Verificați credențialele și permisiunile utilizatorului:

```sql
SHOW GRANTS FOR 'root'@'localhost';
```

## Dezvoltări Viitoare

- Aplicație mobilă nativă (iOS/Android)
- Sistem de notificări push
- Machine Learning pentru predicții și detecție anomalii
- Suport pentru senzori adiționali (CO2, presiune atmosferică, lumină)
- Deployment cloud (AWS/Azure/Google Cloud)
- Dashboard avansat cu capacități de analytics
- Export date în formate CSV/Excel
- Integrare cu sisteme Home Assistant

## Contribuții

Contribuțiile sunt binevenite. Pentru modificări majore:

1. Fork repository-ul
2. Creați un branch pentru feature (`git checkout -b feature/NovaFunctionalitate`)
3. Commit modificările (`git commit -m 'Adaugă NovaFunctionalitate'`)
4. Push pe branch (`git push origin feature/NovaFunctionalitate`)
5. Deschideți un Pull Request

## Licență

Acest proiect este licențiat sub MIT License. Consultați fișierul `LICENSE` pentru detalii.

## Contact

Pentru întrebări, sugestii sau raportare probleme:
- GitHub Issues: https://github.com/roxanaiulia/iot-temperature-monitoring/issues

## Referințe

- [Espressif ESP32 Documentation](https://www.espressif.com/en/products/socs/esp32)
- [Eclipse Mosquitto](https://mosquitto.org/)
- [MQTT Protocol Specification](http://docs.oasis-open.org/mqtt/mqtt/v5.0/)
- [Node.js Documentation](https://nodejs.org/en/docs/)
- [MySQL Documentation](https://dev.mysql.com/doc/)
- [Chart.js](https://www.chartjs.org/)
