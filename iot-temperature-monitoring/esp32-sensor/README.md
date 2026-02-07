# ESP32 Temperature Sensor

Cod Arduino pentru ESP32 care citește date de la senzorul DHT22 și le transmite prin MQTT.

## Hardware necesar

- **ESP32 Development Board** (orice model cu WiFi)
- **Senzor DHT22** (AM2302)
- **Cabluri jumper**
- **Breadboard** (opțional)

## Conexiuni hardware

```
DHT22 Pin 1 (VCC)  →  ESP32 3.3V
DHT22 Pin 2 (DATA) →  ESP32 GPIO4
DHT22 Pin 3 (NC)   →  Nu se conectează
DHT22 Pin 4 (GND)  →  ESP32 GND
```

**Notă:** Adaugă o rezistență pull-up de 10kΩ între pinul DATA și VCC pentru stabilitate (opțional, dar recomandat).

## Biblioteci necesare

Instalează următoarele biblioteci prin Arduino IDE Library Manager:

1. **PubSubClient** (by Nick O'Leary)
   - Sketch → Include Library → Manage Libraries
   - Caută "PubSubClient"
   - Instalează

2. **DHT sensor library** (by Adafruit)
   - Caută "DHT sensor library"
   - Instalează
   - Instalează și "Adafruit Unified Sensor" când îți cere

3. **ArduinoJson** (by Benoit Blanchon)
   - Caută "ArduinoJson"
   - Instalează versiunea 6.x

## Configurare

Editează fișierul `esp32_temperature_sensor.ino` și modifică:

```cpp
// WiFi
const char* ssid = "NUME_RETEA_WIFI";      // Numele rețelei tale WiFi
const char* password = "PAROLA_WIFI";       // Parola WiFi

// MQTT Broker
const char* mqtt_server = "192.168.1.100";  // IP-ul calculatorului/Raspberry Pi cu broker MQTT
```

## Instalare și Upload

1. **Instalează Arduino IDE** (versiunea 2.x recomandată)
   - Download de pe https://www.arduino.cc/en/software

2. **Adaugă suport pentru ESP32**
   - File → Preferences
   - În "Additional Boards Manager URLs" adaugă:
     ```
     https://raw.githubusercontent.com/espressif/arduino-esp32/gh-pages/package_esp32_index.json
     ```
   - Tools → Board → Boards Manager
   - Caută "esp32" și instalează "esp32 by Espressif Systems"

3. **Selectează placa**
   - Tools → Board → ESP32 Arduino → ESP32 Dev Module

4. **Configurează portul**
   - Tools → Port → Selectează portul COM al ESP32

5. **Upload cod**
   - Apasă butonul "Upload" (săgeată)
   - Așteaptă compilarea și upload-ul

## Testare

1. Deschide Serial Monitor (Tools → Serial Monitor)
2. Setează baud rate la **115200**
3. Resetează ESP32 (buton RESET pe placă)
4. Ar trebui să vezi:
   ```
   ========================================
   ESP32 Temperature Monitoring System
   ========================================
   Senzor DHT22 inițializat
   Conectare la WiFi: NUME_RETEA
   WiFi conectat!
   Adresa IP: 192.168.1.XX
   Conectare la broker MQTT... conectat!
   
   --- Citire nouă ---
   Temperatură: 23.50 °C
   Umiditate: 55.20 %
   Date publicate: {"device_id":"ESP32_Sensor_001",...}
   ```

## Parametri configurabili

```cpp
READ_INTERVAL = 10000    // Interval citire (10 secunde)
DHTPIN = 4               // Pin GPIO pentru DHT22
mqtt_port = 1883         // Port MQTT broker
```

## Topicuri MQTT folosite

- `sensors/temperature/data` - Date de temperatură/umiditate
- `sensors/temperature/status` - Status senzor (online/offline)

## Troubleshooting

**Nu se conectează la WiFi:**
- Verifică SSID și parola
- Asigură-te că ESP32 este în raza WiFi
- Verifică dacă rețeaua este 2.4GHz (ESP32 nu suportă 5GHz)

**Nu se conectează la MQTT:**
- Verifică dacă broker-ul MQTT rulează
- Verifică IP-ul broker-ului
- Verifică dacă firewall-ul blochează portul 1883

**Citiri NaN (Not a Number):**
- Verifică conexiunile hardware
- Adaugă rezistență pull-up de 10kΩ
- Înlocuiește senzorul DHT22 (ar putea fi defect)

**ESP32 se resetează continuu:**
- Verifică alimentarea (cablu USB de calitate)
- Reduce intervalul de citire
- Verifică consumul total de curent

## Diagrama circuitului

```
           ESP32                    DHT22
         +-------+                 +-----+
         |       |                 |     |
    3.3V |       |---------------->| VCC |
         |       |                 |     |
    GPIO4|       |<--------------->| DATA| (cu rezistență 10kΩ la VCC)
         |       |                 |     |
     GND |       |---------------->| GND |
         |       |                 |     |
         +-------+                 +-----+
```

## Licență

MIT License - Folosește și modifică liber pentru proiectele tale!
