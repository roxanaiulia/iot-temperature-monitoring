/*
 * ESP32 Temperature & Humidity Sensor with MQTT
 * 
 * Citește date de la senzorul DHT22 și le transmite prin MQTT
 * către un broker pentru monitorizare în timp real
 * 
 * Hardware:
 * - ESP32 Development Board
 * - DHT22 Temperature & Humidity Sensor
 * 
 * Biblioteci necesare:
 * - WiFi.h (built-in ESP32)
 * - PubSubClient (by Nick O'Leary)
 * - DHT sensor library (by Adafruit)
 * - ArduinoJson (by Benoit Blanchon)
 */

#include <WiFi.h>
#include <PubSubClient.h>
#include <DHT.h>
#include <ArduinoJson.h>

// ==================== CONFIGURARE WiFi ====================
const char* ssid = "NUME_RETEA_WIFI";           // Schimbă cu numele rețelei tale WiFi
const char* password = "PAROLA_WIFI";            // Schimbă cu parola WiFi

// ==================== CONFIGURARE MQTT ====================
const char* mqtt_server = "192.168.1.100";       // IP-ul broker-ului MQTT (Raspberry Pi / PC)
const int mqtt_port = 1883;                      // Portul MQTT standard
const char* mqtt_client_id = "ESP32_Sensor_001"; // ID unic pentru acest client
const char* mqtt_topic_data = "sensors/temperature/data";
const char* mqtt_topic_status = "sensors/temperature/status";

// ==================== CONFIGURARE SENZOR DHT22 ====================
#define DHTPIN 4              // GPIO4 - pinul la care este conectat senzorul DHT22
#define DHTTYPE DHT22         // Tip senzor: DHT22 (AM2302)
DHT dht(DHTPIN, DHTTYPE);

// ==================== CONFIGURARE CITIRI ====================
const unsigned long READ_INTERVAL = 10000;  // Citire la fiecare 10 secunde (10000 ms)
unsigned long lastReadTime = 0;

// ==================== OBIECTE ====================
WiFiClient espClient;
PubSubClient mqttClient(espClient);

// ==================== VARIABILE GLOBALE ====================
float temperature = 0.0;
float humidity = 0.0;
int failedReadings = 0;
unsigned long uptime = 0;

// ==================== FUNCȚIE: CONECTARE LA WiFi ====================
void setup_wifi() {
  delay(10);
  Serial.println();
  Serial.print("Conectare la WiFi: ");
  Serial.println(ssid);

  WiFi.mode(WIFI_STA);
  WiFi.begin(ssid, password);

  // Așteaptă conexiunea WiFi
  int attempts = 0;
  while (WiFi.status() != WL_CONNECTED && attempts < 20) {
    delay(500);
    Serial.print(".");
    attempts++;
  }

  if (WiFi.status() == WL_CONNECTED) {
    Serial.println();
    Serial.println("WiFi conectat!");
    Serial.print("Adresa IP: ");
    Serial.println(WiFi.localIP());
    Serial.print("Signal strength (RSSI): ");
    Serial.print(WiFi.RSSI());
    Serial.println(" dBm");
  } else {
    Serial.println();
    Serial.println("Eroare: Nu s-a putut conecta la WiFi!");
  }
}

// ==================== FUNCȚIE: RECONECTARE LA MQTT ====================
void reconnect_mqtt() {
  // Încearcă reconectarea doar dacă nu este deja conectat
  while (!mqttClient.connected()) {
    Serial.print("Conectare la broker MQTT...");
    
    // Încearcă conectarea
    if (mqttClient.connect(mqtt_client_id)) {
      Serial.println(" conectat!");
      
      // Trimite mesaj de status la conectare
      publishStatus("online");
      
    } else {
      Serial.print(" eșuat, rc=");
      Serial.print(mqttClient.state());
      Serial.println(" - încerc din nou în 5 secunde");
      delay(5000);
    }
  }
}

// ==================== FUNCȚIE: CITIRE SENZOR ====================
bool readSensor() {
  // Citește umiditatea
  humidity = dht.readHumidity();
  
  // Citește temperatura în Celsius
  temperature = dht.readTemperature();
  
  // Verifică dacă citirea a eșuat
  if (isnan(humidity) || isnan(temperature)) {
    Serial.println("Eroare la citirea senzorului DHT22!");
    failedReadings++;
    return false;
  }
  
  // Citire reușită
  failedReadings = 0;
  return true;
}

// ==================== FUNCȚIE: PUBLICARE DATE MQTT ====================
void publishData() {
  // Creează document JSON
  StaticJsonDocument<200> doc;
  
  doc["device_id"] = mqtt_client_id;
  doc["temperature"] = round(temperature * 100) / 100.0;  // Rotunjire la 2 zecimale
  doc["humidity"] = round(humidity * 100) / 100.0;
  doc["unit"] = "celsius";
  doc["timestamp"] = millis();
  
  // Serializare JSON
  char jsonBuffer[200];
  serializeJson(doc, jsonBuffer);
  
  // Publică mesajul
  if (mqttClient.publish(mqtt_topic_data, jsonBuffer, true)) {  // retained = true
    Serial.print("Date publicate: ");
    Serial.println(jsonBuffer);
  } else {
    Serial.println("Eroare la publicarea datelor!");
  }
}

// ==================== FUNCȚIE: PUBLICARE STATUS ====================
void publishStatus(const char* status) {
  StaticJsonDocument<200> doc;
  
  doc["device_id"] = mqtt_client_id;
  doc["status"] = status;
  doc["battery"] = 100;  // Placeholder (ESP32 pe USB)
  doc["signal_strength"] = WiFi.RSSI();
  doc["uptime"] = millis() / 1000;  // Uptime în secunde
  doc["failed_readings"] = failedReadings;
  
  char jsonBuffer[200];
  serializeJson(doc, jsonBuffer);
  
  mqttClient.publish(mqtt_topic_status, jsonBuffer, true);
  
  Serial.print("Status publicat: ");
  Serial.println(jsonBuffer);
}

// ==================== SETUP ====================
void setup() {
  // Inițializare Serial pentru debugging
  Serial.begin(115200);
  delay(100);
  
  Serial.println();
  Serial.println("========================================");
  Serial.println("ESP32 Temperature Monitoring System");
  Serial.println("========================================");
  
  // Inițializare senzor DHT22
  dht.begin();
  Serial.println("Senzor DHT22 inițializat");
  
  // Conectare la WiFi
  setup_wifi();
  
  // Configurare client MQTT
  mqttClient.setServer(mqtt_server, mqtt_port);
  
  Serial.println("Setup complet!");
  Serial.println("========================================");
}

// ==================== LOOP PRINCIPAL ====================
void loop() {
  // Verifică conexiunea WiFi
  if (WiFi.status() != WL_CONNECTED) {
    Serial.println("WiFi deconectat! Reconectare...");
    setup_wifi();
  }
  
  // Verifică și menține conexiunea MQTT
  if (!mqttClient.connected()) {
    reconnect_mqtt();
  }
  mqttClient.loop();
  
  // Citire periodică a senzorului
  unsigned long currentTime = millis();
  
  if (currentTime - lastReadTime >= READ_INTERVAL) {
    lastReadTime = currentTime;
    
    Serial.println();
    Serial.println("--- Citire nouă ---");
    
    // Citește senzorul
    if (readSensor()) {
      // Afișează valorile
      Serial.print("Temperatură: ");
      Serial.print(temperature);
      Serial.println(" °C");
      
      Serial.print("Umiditate: ");
      Serial.print(humidity);
      Serial.println(" %");
      
      // Publică datele prin MQTT
      publishData();
      
      // Publică status la fiecare 10 citiri (100 secunde)
      static int readingCount = 0;
      readingCount++;
      if (readingCount >= 10) {
        publishStatus("online");
        readingCount = 0;
      }
      
    } else {
      Serial.println("Citirea a eșuat - se încearcă din nou la următorul interval");
      
      // Dacă sunt prea multe erori consecutive, resetează ESP32
      if (failedReadings > 5) {
        Serial.println("Prea multe erori consecutive! Restart ESP32...");
        delay(1000);
        ESP.restart();
      }
    }
  }
  
  // Small delay pentru stabilitate
  delay(10);
}
