#include "imu.h"

#include <Arduino.h>
#include <Wire.h>

#include "config.h"

namespace {
// MPU-6050 registers
constexpr uint8_t REG_SMPLRT_DIV   = 0x19;
constexpr uint8_t REG_CONFIG       = 0x1A;
constexpr uint8_t REG_GYRO_CONFIG  = 0x1B;
constexpr uint8_t REG_ACCEL_CONFIG = 0x1C;
constexpr uint8_t REG_ACCEL_XOUT_H = 0x3B;
constexpr uint8_t REG_PWR_MGMT_1   = 0x6B;
constexpr uint8_t REG_WHO_AM_I     = 0x75;

// raw[] layout from a burst read at ACCEL_XOUT_H
enum { AX, AY, AZ, TEMP, GX, GY, GZ };
}  // namespace

bool Imu::writeReg(uint8_t reg, uint8_t value) {
  Wire.beginTransmission(IMU_ADDR);
  Wire.write(reg);
  Wire.write(value);
  return Wire.endTransmission() == 0;
}

bool Imu::begin() {
  Wire.begin();
  Wire.setClock(IMU_I2C_HZ);
#if defined(WIRE_HAS_TIMEOUT)
  Wire.setWireTimeout(3000, true);  // never hang the loop on a bus glitch
#endif

  Wire.beginTransmission(IMU_ADDR);
  Wire.write(REG_WHO_AM_I);
  if (Wire.endTransmission(false) != 0) return false;
  if (Wire.requestFrom((uint8_t)IMU_ADDR, (uint8_t)1) != 1) return false;
  whoAmI = Wire.read();  // 0x68 on a genuine MPU-6050; clones may differ

  if (!writeReg(REG_PWR_MGMT_1, 0x80)) return false;  // reset
  delay(100);
  bool ok = writeReg(REG_PWR_MGMT_1, 0x01)     // wake, clock from gyro X PLL
            && writeReg(REG_CONFIG, 0x03)       // DLPF 42 Hz, 1 kHz gyro rate
            && writeReg(REG_SMPLRT_DIV, 0x00)   // 1 kHz sample rate
            && writeReg(REG_GYRO_CONFIG, 0x08)  // +-500 deg/s
            && writeReg(REG_ACCEL_CONFIG, 0x10);  // +-8 g
  delay(100);  // let the gyro settle before calibration
  return ok;
}

bool Imu::readRaw(int16_t raw[7]) {
  Wire.beginTransmission(IMU_ADDR);
  Wire.write(REG_ACCEL_XOUT_H);
  if (Wire.endTransmission(false) != 0) return false;
  if (Wire.requestFrom((uint8_t)IMU_ADDR, (uint8_t)14) != 14) return false;
  for (uint8_t i = 0; i < 7; i++) {
    uint8_t hi = Wire.read();
    uint8_t lo = Wire.read();
    raw[i] = (int16_t)((hi << 8) | lo);
  }
  return true;
}

bool Imu::calibrate() {
  int32_t sum[3] = {0, 0, 0};
  int16_t lo[3] = {INT16_MAX, INT16_MAX, INT16_MAX};
  int16_t hi[3] = {INT16_MIN, INT16_MIN, INT16_MIN};
  int16_t raw[7];

  for (uint16_t n = 0; n < IMU_CAL_SAMPLES; n++) {
    if (!readRaw(raw)) {
      errors++;
      return false;
    }
    for (uint8_t i = 0; i < 3; i++) {
      int16_t g = raw[GX + i];
      sum[i] += g;
      if (g < lo[i]) lo[i] = g;
      if (g > hi[i]) hi[i] = g;
    }
    delay(2);
  }

  for (uint8_t i = 0; i < 3; i++) {
    if (hi[i] - lo[i] > IMU_CAL_MAX_SPREAD) return false;  // board moved
  }
  for (uint8_t i = 0; i < 3; i++) bias_[i] = sum[i] / IMU_CAL_SAMPLES;
  calibrated_ = true;
  return true;
}

bool Imu::read() {
  int16_t raw[7];
  if (!readRaw(raw)) {
    errors++;
    return false;
  }

  // Board frame, physical units
  float bgx = (raw[GX] - bias_[0]) / IMU_GYRO_LSB;
  float bgy = (raw[GY] - bias_[1]) / IMU_GYRO_LSB;
  float bgz = (raw[GZ] - bias_[2]) / IMU_GYRO_LSB;
  float bax = raw[AX] / IMU_ACCEL_LSB;
  float bay = raw[AY] / IMU_ACCEL_LSB;
  float baz = raw[AZ] / IMU_ACCEL_LSB;

  // Body frame
  gx = IMU_MAP_X(bgx, bgy, bgz);
  gy = IMU_MAP_Y(bgx, bgy, bgz);
  gz = IMU_MAP_Z(bgx, bgy, bgz);
  ax = IMU_MAP_X(bax, bay, baz);
  ay = IMU_MAP_Y(bax, bay, baz);
  az = IMU_MAP_Z(bax, bay, baz);
  return true;
}
