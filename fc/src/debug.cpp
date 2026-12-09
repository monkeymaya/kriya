#include "debug.h"

#include <Arduino.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "config.h"

namespace {
// Appends "label:value" (comma-separated) to buf. AVR printf has no %f.
void addFloat(char* buf, const char* label, float value) {
  char num[10];
  dtostrf(value, 1, 1, num);
  if (buf[0]) strcat(buf, ",");
  strcat(buf, label);
  strcat(buf, ":");
  strcat(buf, num);
}

void addInt(char* buf, const char* label, long value) {
  char num[12];
  ltoa(value, num, 10);
  if (buf[0]) strcat(buf, ",");
  strcat(buf, label);
  strcat(buf, ":");
  strcat(buf, num);
}
}  // namespace

void Debug::begin() {
  Serial.begin(DEBUG_BAUD);
}

void Debug::printHelp() {
  Serial.println(F("kriya fc M0 | a angles  g gyro  r sticks  s status  c calibrate  h help"));
  Serial.println(F("status: pkt,lost per s | age ms since last packet | loop us | ovr | mv | i2c errors"));
}

bool Debug::takeCalibrateRequest() {
  bool r = calibrateRequested_;
  calibrateRequested_ = false;
  return r;
}

void Debug::readCommands() {
  while (Serial.available()) {
    switch (Serial.read()) {
      case 'a': mode_ = ANGLES; break;
      case 'g': mode_ = GYRO; break;
      case 'r': mode_ = STICKS; break;
      case 's': mode_ = STATUS; lastStatusMs_ = 0; break;
      case 'c': calibrateRequested_ = true; break;
      case 'h': printHelp(); break;
      default: break;  // ignore newlines and anything else
    }
  }
}

bool Debug::send(const char* line) {
  size_t len = strlen(line) + 2;  // + "\r\n"
  // A line longer than the whole buffer can never fit; send it anyway (blocks
  // briefly) rather than never.
  if (len < SERIAL_TX_BUFFER_SIZE && (size_t)Serial.availableForWrite() < len) return false;
  Serial.println(line);
  return true;
}

void Debug::update(const Imu& imu, const Attitude& att, const Radio& radio,
                   const Battery& battery, const LoopStats& loop) {
  readCommands();

  uint32_t now = millis();
  if (now - lastMs_ < DEBUG_PERIOD_MS) return;
  lastMs_ = now;

  char line[64];
  line[0] = '\0';

  switch (mode_) {
    case ANGLES:
      addFloat(line, "roll", att.roll);
      addFloat(line, "pitch", att.pitch);
      break;
    case GYRO:
      addFloat(line, "p", imu.gx);
      addFloat(line, "q", imu.gy);
      addFloat(line, "r", imu.gz);
      break;
    case STICKS: {
      const ControlPacket& s = radio.sticks();
      addInt(line, "thr", s.throttle);
      addInt(line, "roll", s.roll);
      addInt(line, "pitch", s.pitch);
      addInt(line, "yaw", s.yaw);
      addInt(line, "link", radio.linkUp() ? 1 : 0);
      break;
    }
    case STATUS: {
      if (now - lastStatusMs_ < 1000) return;
      // Plain text; ints only so it fits the 63-byte serial buffer.
      // pkt/lost per second, link age ms (-1 = never), loop work us, mV.
      uint32_t age = radio.linkAgeMs();
      long ageShown = age == UINT32_MAX ? -1L : (long)(age > 9999 ? 9999 : age);
      snprintf(line, sizeof(line), "pkt %u lost %u age %ld loop %u ovr %u mv %u i2c %u",
               radio.packetsPerSec(), radio.lostPerSec(), ageShown, loop.workMaxUs,
               loop.overruns, battery.millivolts(), imu.errors);
      if (send(line)) lastStatusMs_ = now;
      return;
    }
  }
  send(line);
}
