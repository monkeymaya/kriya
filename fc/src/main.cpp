// kriya flight controller, milestone M0: bench electronics.
//
// Reads the MPU-6050, estimates roll and pitch, receives control packets over
// the nRF24 and streams everything to the serial port. Motors are held off.
//
// M0 exit gate: angles track hand tilt; packets arrive at 50 Hz.

#include <Arduino.h>

#include "attitude.h"
#include "battery.h"
#include "config.h"
#include "debug.h"
#include "imu.h"
#include "radio.h"

namespace {
Imu imu;
Attitude attitude;
Radio radio;
Battery battery;
Debug debug;
LoopStats loopStats = {0, 0};

uint16_t windowWorkMaxUs = 0;  // worst loop work time in the current second
uint32_t windowStartMs = 0;

void motorsOff() {
  const uint8_t pins[] = {PIN_MOTOR_FL, PIN_MOTOR_FR, PIN_MOTOR_RR, PIN_MOTOR_RL};
  for (uint8_t pin : pins) {
    digitalWrite(pin, LOW);
    pinMode(pin, OUTPUT);
  }
}

// Fast blink forever: the board can't continue without the IMU.
void halt(const __FlashStringHelper* why) {
  motorsOff();
  for (;;) {
    Serial.println(why);
    for (uint8_t i = 0; i < 20; i++) {
      digitalWrite(PIN_LED, !digitalRead(PIN_LED));
      delay(50);
    }
  }
}

void calibrateGyro() {
  Serial.println(F("Calibrating gyro, keep the board still..."));
  digitalWrite(PIN_LED, HIGH);
  while (!imu.calibrate()) {
    Serial.println(F("Board moved (or I2C error), retrying"));
  }
  digitalWrite(PIN_LED, LOW);
  Serial.println(F("Gyro calibrated"));
}

// Solid = radio link up, slow blink = no link.
void updateLed() {
  bool on = radio.linkUp() || (millis() / 500) % 2;
  digitalWrite(PIN_LED, on);
}
}  // namespace

void setup() {
  motorsOff();  // first, before anything can glitch a gate
  pinMode(PIN_LED, OUTPUT);

  debug.begin();
  debug.printHelp();

  if (!imu.begin()) halt(F("MPU-6050 not found: check SDA=A4, SCL=A5, VCC, GND"));
  Serial.print(F("MPU-6050 WHO_AM_I = 0x"));
  Serial.println(imu.whoAmI, HEX);
  calibrateGyro();

  // A missing radio is reported but not fatal, so the IMU can still be tested.
  if (radio.begin()) {
    Serial.println(F("nRF24 OK, listening"));
  } else {
    Serial.println(F("nRF24 not responding: check CE=D7, CSN=D8, SPI pins, 3.3 V"));
  }

  battery.begin();
  windowStartMs = millis();
}

void loop() {
  static uint32_t next = micros();
  while ((int32_t)(micros() - next) < 0) {}  // wait for the 4 ms tick
  uint32_t start = micros();
  next += LOOP_US;
  if ((int32_t)(start - next) >= 0) {
    next = start + LOOP_US;  // already late for the next slot: resync
    loopStats.overruns++;
  }

  static uint32_t lastUs = start;
  float dt = (start - lastUs) * 1e-6f;
  lastUs = start;
  if (dt <= 0 || dt > 0.02f) dt = LOOP_US * 1e-6f;

  imu.read();
  attitude.update(imu, dt);
  radio.poll();
  battery.update();

  Telemetry t;
  t.battery_mv = battery.millivolts();
  t.state = STATE_DISARMED;  // M0 never arms
  uint16_t tenths = windowWorkMaxUs / 100;
  t.loop_max = tenths > 255 ? 255 : tenths;
  radio.setTelemetry(t);

  // Work time covers the control path only; serial printing is excluded.
  uint16_t work = (uint16_t)(micros() - start);
  if (work > windowWorkMaxUs) windowWorkMaxUs = work;
  if (millis() - windowStartMs >= 1000) {
    loopStats.workMaxUs = windowWorkMaxUs;
    windowWorkMaxUs = 0;
    windowStartMs = millis();
  }

  debug.update(imu, attitude, radio, battery, loopStats);
  updateLed();

  if (debug.takeCalibrateRequest()) {
    calibrateGyro();
    next = micros();  // calibration blocked for ~1 s
    lastUs = next;
  }
}
