#pragma once

// ============================================================
//            MULTI-NETWORK Wi-Fi + BACKEND DISCOVERY
// ============================================================
//
// Lets the device work on any Wi-Fi the laptop is on, without reflashing.
//
// Boot order:
//   1. The network in secrets.h (WIFI_SSID / WIFI_PASSWORD) is always tried
//      first, exactly as before.
//   2. Then up to MAX_SAVED networks saved on the device (strongest first).
//   3. If none of them connects, or the BOOT button (GPIO0) is held while
//      the board starts, the ESP32 opens its own Wi-Fi access point
//      "HealthMate-Setup-XXXX" (password: healthmate). Join it from a phone;
//      a setup page opens (or browse to http://192.168.4.1) where you pick
//      the laptop's Wi-Fi and type its password once. It is remembered.
//   4. If nobody uses the setup page before it times out, the device falls
//      back to the legacy behaviour: keep retrying the secrets.h network.
//
// Backend host (the laptop's IP changes on every network):
//   candidates are tried in this order and the first one that accepts a TCP
//   connection on the backend port wins:
//     a. mDNS lookup of WS_MDNS_HOSTNAME (the laptop's Windows computer
//        name, e.g. "LAPTOP-G4HTU076"), if defined in secrets.h
//     b. the optional backend IP typed for this network on the setup page
//     c. WS_HOST from secrets.h (legacy)
//   If none is reachable yet, the previous / first non-empty one is used and
//   re-checked periodically while the WebSocket stays disconnected.

#include <Arduino.h>
#include <WiFi.h>
#include <Preferences.h>
#include <WebServer.h>
#include <DNSServer.h>
#include <ESPmDNS.h>

#ifndef WS_MDNS_HOSTNAME
#define WS_MDNS_HOSTNAME ""
#endif

// v5.3 disables station power save for predictable 10 Hz latency; re-apply
// it after every mode change made here.
#ifndef NETPROV_WIFI_SLEEP
#define NETPROV_WIFI_SLEEP false
#endif

namespace netprov {

constexpr uint8_t MAX_SAVED = 5;
constexpr uint8_t BOOT_BUTTON_PIN = 0;
constexpr uint32_t CONNECT_TIMEOUT_MS = 12000;
constexpr uint32_t PORTAL_TIMEOUT_MS = 180000;  // 3 minutes per portal session
constexpr uint8_t PORTAL_ROUNDS = 3;
constexpr uint32_t HOST_PROBE_TIMEOUT_MS = 1500;
constexpr uint32_t MDNS_QUERY_TIMEOUT_MS = 1500;
static const char AP_PASSWORD[] = "healthmate";  // WPA2 needs >= 8 chars
static const char PREFS_NAMESPACE[] = "hmnet";

struct SavedNetwork {
  char ssid[33];
  char pass[65];
  char host[64];
};

static SavedNetwork savedNetworks[MAX_SAVED];
static uint8_t savedCount = 0;

// Backend host hint attached to the network we are currently joined to.
static char networkHostHint[64] = "";
// Last host handed to the WebSocket client.
static char resolvedHost[64] = "";
static bool mdnsStarted = false;

// ------------------------------------------------------------
// Persistent storage
// ------------------------------------------------------------

inline void copyString(char *dst, size_t dstSize, const char *src) {
  if (dstSize == 0) return;
  if (src == nullptr) src = "";
  strncpy(dst, src, dstSize - 1);
  dst[dstSize - 1] = '\0';
}

inline void loadSaved() {
  memset(savedNetworks, 0, sizeof(savedNetworks));
  savedCount = 0;

  Preferences prefs;
  // Read-write open creates the namespace on first boot instead of logging
  // a "not found" error for a read-only open.
  if (!prefs.begin(PREFS_NAMESPACE, false)) return;

  uint8_t n = prefs.getUChar("n", 0);
  if (n > MAX_SAVED) n = MAX_SAVED;

  char key[8];
  for (uint8_t i = 0; i < n; i++) {
    snprintf(key, sizeof(key), "s%u", i);
    prefs.getString(key, savedNetworks[savedCount].ssid, sizeof(savedNetworks[0].ssid));
    snprintf(key, sizeof(key), "p%u", i);
    prefs.getString(key, savedNetworks[savedCount].pass, sizeof(savedNetworks[0].pass));
    snprintf(key, sizeof(key), "h%u", i);
    prefs.getString(key, savedNetworks[savedCount].host, sizeof(savedNetworks[0].host));

    if (savedNetworks[savedCount].ssid[0] != '\0') savedCount++;
  }
  prefs.end();
}

inline void writeSaved() {
  Preferences prefs;
  if (!prefs.begin(PREFS_NAMESPACE, false)) return;
  prefs.clear();
  prefs.putUChar("n", savedCount);

  char key[8];
  for (uint8_t i = 0; i < savedCount; i++) {
    snprintf(key, sizeof(key), "s%u", i);
    prefs.putString(key, savedNetworks[i].ssid);
    snprintf(key, sizeof(key), "p%u", i);
    prefs.putString(key, savedNetworks[i].pass);
    snprintf(key, sizeof(key), "h%u", i);
    prefs.putString(key, savedNetworks[i].host);
  }
  prefs.end();
}

// Most recently saved network goes first; an existing entry with the same
// SSID is replaced; the oldest entry is dropped when the list is full.
inline void saveNetwork(const char *ssid, const char *pass, const char *host) {
  SavedNetwork entry;
  copyString(entry.ssid, sizeof(entry.ssid), ssid);
  copyString(entry.pass, sizeof(entry.pass), pass);
  copyString(entry.host, sizeof(entry.host), host);

  SavedNetwork next[MAX_SAVED];
  uint8_t nextCount = 0;
  next[nextCount++] = entry;

  for (uint8_t i = 0; i < savedCount && nextCount < MAX_SAVED; i++) {
    if (strcmp(savedNetworks[i].ssid, entry.ssid) == 0) continue;
    next[nextCount++] = savedNetworks[i];
  }

  memcpy(savedNetworks, next, sizeof(SavedNetwork) * nextCount);
  savedCount = nextCount;
  writeSaved();
}

inline void forgetAll() {
  memset(savedNetworks, 0, sizeof(savedNetworks));
  savedCount = 0;
  writeSaved();
}

// ------------------------------------------------------------
// Station connection
// ------------------------------------------------------------

inline bool primaryConfigured() {
  return WIFI_SSID[0] != '\0' && strcmp(WIFI_SSID, "YOUR_WIFI_SSID") != 0;
}

inline bool connectTo(const char *ssid, const char *pass) {
  Serial.print("Wi-Fi trying: ");
  Serial.println(ssid);

  WiFi.disconnect(false, false);
  delay(50);
  WiFi.begin(ssid, pass);

  uint32_t start = millis();
  while (millis() - start < CONNECT_TIMEOUT_MS) {
    if (WiFi.status() == WL_CONNECTED) {
      Serial.print("Wi-Fi connected: ");
      Serial.print(ssid);
      Serial.print(" IP ");
      Serial.println(WiFi.localIP());
      return true;
    }
    delay(100);
  }

  Serial.println("Wi-Fi attempt timed out");
  return false;
}

struct Candidate {
  const char *ssid;
  const char *pass;
  const char *host;
  int32_t rssi;
};

// Scans, then tries the secrets.h network first (if visible), then saved
// networks by signal strength. Blocking; returns true when connected.
inline bool tryKnownNetworks() {
  WiFi.mode(WIFI_STA);
  WiFi.setSleep(NETPROV_WIFI_SLEEP);
  WiFi.disconnect(false, false);
  delay(50);

  int16_t found = WiFi.scanNetworks(false, true);

  Candidate candidates[MAX_SAVED + 1];
  uint8_t count = 0;

  auto visibleRssi = [&](const char *ssid) -> int32_t {
    for (int16_t i = 0; i < found; i++) {
      if (WiFi.SSID(i) == ssid) return WiFi.RSSI(i);
    }
    return INT32_MIN;
  };

  bool scanUsable = found > 0;

  // Legacy network always first when it is visible (or when the scan gave
  // nothing usable, e.g. hidden SSID) so existing behaviour is unchanged.
  if (primaryConfigured()) {
    int32_t rssi = scanUsable ? visibleRssi(WIFI_SSID) : 0;
    if (!scanUsable || rssi != INT32_MIN) {
      candidates[count++] = {WIFI_SSID, WIFI_PASSWORD, WS_HOST, INT32_MAX};
    }
  }

  uint8_t savedStart = count;
  for (uint8_t i = 0; i < savedCount; i++) {
    if (primaryConfigured() && strcmp(savedNetworks[i].ssid, WIFI_SSID) == 0) {
      // Same SSID as secrets.h: already a candidate; keep its saved host hint.
      if (savedStart > 0 && savedNetworks[i].host[0] != '\0') {
        candidates[0].host = savedNetworks[i].host;
      }
      continue;
    }
    int32_t rssi = scanUsable ? visibleRssi(savedNetworks[i].ssid) : 0;
    if (scanUsable && rssi == INT32_MIN) continue;
    candidates[count++] = {savedNetworks[i].ssid, savedNetworks[i].pass, savedNetworks[i].host, rssi};
  }

  // Strongest saved network first (simple insertion sort, at most 5 items).
  for (uint8_t i = savedStart + 1; i < count; i++) {
    Candidate key = candidates[i];
    int8_t j = (int8_t)i - 1;
    while (j >= (int8_t)savedStart && candidates[j].rssi < key.rssi) {
      candidates[j + 1] = candidates[j];
      j--;
    }
    candidates[j + 1] = key;
  }

  WiFi.scanDelete();

  for (uint8_t i = 0; i < count; i++) {
    if (connectTo(candidates[i].ssid, candidates[i].pass)) {
      copyString(networkHostHint, sizeof(networkHostHint), candidates[i].host);
      return true;
    }
  }
  return false;
}

// ------------------------------------------------------------
// Setup portal (soft AP + captive page)
// ------------------------------------------------------------

inline String htmlEscape(const String &in) {
  String out;
  out.reserve(in.length() + 8);
  for (size_t i = 0; i < in.length(); i++) {
    char c = in[i];
    switch (c) {
      case '&': out += "&amp;"; break;
      case '<': out += "&lt;"; break;
      case '>': out += "&gt;"; break;
      case '"': out += "&quot;"; break;
      case '\'': out += "&#39;"; break;
      default: out += c;
    }
  }
  return out;
}

inline String portalPage(const String &networkOptions, const String &message) {
  String page;
  page.reserve(3000 + networkOptions.length());
  page += F("<!doctype html><html><head><meta charset='utf-8'>"
            "<meta name='viewport' content='width=device-width,initial-scale=1'>"
            "<title>HealthMate device setup</title><style>"
            "body{font-family:sans-serif;max-width:420px;margin:24px auto;padding:0 16px;color:#222}"
            "h1{font-size:20px}label{display:block;margin-top:14px;font-weight:600}"
            "input{width:100%;padding:10px;margin-top:4px;box-sizing:border-box;font-size:16px}"
            "button{margin-top:18px;width:100%;padding:12px;font-size:16px;background:#2e7d6b;color:#fff;border:0;border-radius:6px}"
            ".muted{color:#666;font-size:13px}.msg{background:#eef7f4;padding:10px;border-radius:6px}"
            ".danger{background:#b23b3b}</style></head><body>"
            "<h1>HealthMate sensor &ndash; Wi-Fi setup</h1>");
  if (message.length() > 0) {
    page += "<p class='msg'>" + message + "</p>";
  }
  page += F("<form method='POST' action='/save'>"
            "<label>Wi-Fi name (the network your laptop is on)</label>"
            "<input name='ssid' list='nets' maxlength='32' required autocomplete='off'>"
            "<datalist id='nets'>");
  page += networkOptions;
  page += F("</datalist>"
            "<label>Wi-Fi password</label>"
            "<input name='pass' type='password' maxlength='64'>"
            "<label>Laptop IP (optional)</label>"
            "<input name='host' maxlength='63' placeholder='leave empty to find it automatically'>"
            "<p class='muted'>Only needed if automatic discovery fails. On the laptop run "
            "<b>ipconfig</b> and use the Wi-Fi IPv4 address.</p>"
            "<button type='submit'>Save and connect</button></form>"
            "<form method='POST' action='/forget' onsubmit=\"return confirm('Forget all saved networks?')\">"
            "<button class='danger' type='submit'>Forget saved networks</button></form>"
            "<p class='muted'>Must be a 2.4 GHz network. The network in the firmware is always kept.</p>"
            "</body></html>");
  return page;
}

// Runs the portal until a network is saved (returns true) or it times out
// (returns false).
inline bool runPortal() {
  WiFi.disconnect(false, false);
  delay(50);
  WiFi.mode(WIFI_AP_STA);

  char apName[32];
  uint64_t mac = ESP.getEfuseMac();
  snprintf(apName, sizeof(apName), "HealthMate-Setup-%04X", (unsigned)((mac >> 32) & 0xFFFF));
  WiFi.softAP(apName, AP_PASSWORD);
  delay(100);
  IPAddress apIP = WiFi.softAPIP();

  Serial.println();
  Serial.println("------------------------------------------");
  Serial.println("Wi-Fi SETUP MODE");
  Serial.print("Join Wi-Fi \"");
  Serial.print(apName);
  Serial.print("\" password \"");
  Serial.print(AP_PASSWORD);
  Serial.println("\"");
  Serial.print("then open http://");
  Serial.println(apIP);
  Serial.println("------------------------------------------");

  String networkOptions;
  int16_t found = WiFi.scanNetworks(false, false);
  for (int16_t i = 0; i < found; i++) {
    String ssid = WiFi.SSID(i);
    if (ssid.length() == 0) continue;
    networkOptions += "<option value=\"" + htmlEscape(ssid) + "\">";
  }
  WiFi.scanDelete();

  DNSServer dns;
  dns.start(53, "*", apIP);

  WebServer server(80);
  bool saved = false;
  String rootUrl = "http://" + apIP.toString() + "/";

  server.on("/", HTTP_GET, [&]() {
    server.send(200, "text/html", portalPage(networkOptions, ""));
  });

  server.on("/save", HTTP_POST, [&]() {
    String ssid = server.arg("ssid");
    String pass = server.arg("pass");
    String host = server.arg("host");
    ssid.trim();
    host.trim();

    String error;
    if (ssid.length() == 0 || ssid.length() > 32) error = "Wi-Fi name must be 1-32 characters.";
    else if (pass.length() > 64) error = "Password is too long.";
    else if (pass.length() > 0 && pass.length() < 8) error = "Wi-Fi passwords are at least 8 characters (leave empty for open networks).";
    else if (host.length() > 63) error = "Laptop IP is too long.";

    if (error.length() > 0) {
      server.send(400, "text/html", portalPage(networkOptions, htmlEscape(error)));
      return;
    }

    saveNetwork(ssid.c_str(), pass.c_str(), host.c_str());
    server.send(200, "text/html",
                portalPage(networkOptions,
                           "Saved <b>" + htmlEscape(ssid) +
                               "</b>. The device is connecting now; this setup Wi-Fi will "
                               "disappear. If it comes back, the password was wrong."));
    saved = true;
  });

  server.on("/forget", HTTP_POST, [&]() {
    forgetAll();
    server.send(200, "text/html", portalPage(networkOptions, "All saved networks were removed."));
  });

  // Captive-portal detection URLs on phones land here.
  server.onNotFound([&]() {
    server.sendHeader("Location", rootUrl, true);
    server.send(302, "text/plain", "");
  });

  server.begin();

  uint32_t start = millis();
  uint32_t savedAt = 0;
  while (millis() - start < PORTAL_TIMEOUT_MS) {
    dns.processNextRequest();
    server.handleClient();
    if (saved) {
      if (savedAt == 0) savedAt = millis();
      // Give the phone time to receive the confirmation page.
      if (millis() - savedAt > 1500) break;
    }
    delay(2);
  }

  server.stop();
  dns.stop();
  WiFi.softAPdisconnect(true);
  WiFi.mode(WIFI_STA);
  WiFi.setSleep(NETPROV_WIFI_SLEEP);

  if (!saved) Serial.println("Wi-Fi setup timed out");
  return saved;
}

// ------------------------------------------------------------
// Boot entry point (call once from setup(), before tasks start)
// ------------------------------------------------------------

inline bool bootButtonHeld() {
  pinMode(BOOT_BUTTON_PIN, INPUT_PULLUP);
  delay(20);
  if (digitalRead(BOOT_BUTTON_PIN) != LOW) return false;
  delay(300);
  return digitalRead(BOOT_BUTTON_PIN) == LOW;
}

inline void connectAtBoot() {
  loadSaved();

  WiFi.mode(WIFI_STA);
  WiFi.setSleep(NETPROV_WIFI_SLEEP);
  WiFi.setAutoReconnect(true);

  bool forcePortal = bootButtonHeld();
  if (forcePortal) Serial.println("BOOT button held: opening Wi-Fi setup");

  Serial.print("Saved Wi-Fi networks: ");
  Serial.println(savedCount);

  bool connected = !forcePortal && tryKnownNetworks();

  for (uint8_t round = 0; !connected && round < PORTAL_ROUNDS; round++) {
    if (!runPortal()) break;
    connected = tryKnownNetworks();
  }

  if (!connected) {
    // Legacy behaviour: keep retrying the compiled-in network; the network
    // task's reconnect / roaming logic takes over from here.
    Serial.println("No known Wi-Fi yet; continuing to retry in background");
    WiFi.mode(WIFI_STA);
    WiFi.setSleep(NETPROV_WIFI_SLEEP);
    if (primaryConfigured()) WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
    copyString(networkHostHint, sizeof(networkHostHint), WS_HOST);
  }
}

// ------------------------------------------------------------
// Backend host resolution
// ------------------------------------------------------------

inline bool hostReachable(const char *host, uint16_t port) {
  WiFiClient probe;
  bool ok = probe.connect(host, port, HOST_PROBE_TIMEOUT_MS);
  probe.stop();
  return ok;
}

// Returns the host string to give to webSocket.begin(). Blocking for up to
// a few seconds; call only from the network task while disconnected.
inline const char *resolveBackendHost(uint16_t port) {
  char mdnsHost[20] = "";

  if (WS_MDNS_HOSTNAME[0] != '\0' && WiFi.status() == WL_CONNECTED) {
    if (!mdnsStarted) mdnsStarted = MDNS.begin("healthmate-esp32");
    if (mdnsStarted) {
      char name[64];
      copyString(name, sizeof(name), WS_MDNS_HOSTNAME);
      char *dot = strstr(name, ".local");
      if (dot != nullptr) *dot = '\0';

      IPAddress ip = MDNS.queryHost(name, MDNS_QUERY_TIMEOUT_MS);
      if (ip != IPAddress((uint32_t)0)) {
        copyString(mdnsHost, sizeof(mdnsHost), ip.toString().c_str());
      }
    }
  }

  const char *candidates[3] = {mdnsHost, networkHostHint, WS_HOST};

  if (WiFi.status() == WL_CONNECTED) {
    for (const char *candidate : candidates) {
      if (candidate[0] == '\0') continue;
      if (hostReachable(candidate, port)) {
        copyString(resolvedHost, sizeof(resolvedHost), candidate);
        return resolvedHost;
      }
    }
  }

  // Nothing answered yet (backend not started?). Keep the previous choice,
  // otherwise take the first non-empty candidate; re-checked later.
  if (resolvedHost[0] == '\0') {
    for (const char *candidate : candidates) {
      if (candidate[0] != '\0') {
        copyString(resolvedHost, sizeof(resolvedHost), candidate);
        break;
      }
    }
  }
  return resolvedHost;
}

}  // namespace netprov
