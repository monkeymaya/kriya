// MPU-6050 driver: setup, raw reads over I2C, gyro bias calibration.
#pragma once

#include <stdint.h>

class Imu {
 public:
  // Body-frame (NED) readings, bias removed.
  float gx, gy, gz;  // deg/s: roll rate, pitch rate, yaw rate
  float ax, ay, az;  // g, specific force (reads az = -1 when level and still)

  uint16_t errors = 0;  // failed I2C reads since boot
  uint8_t whoAmI = 0;

  // Wakes and configures the sensor. Returns false if it does not answer.
  bool begin();

  // Averages IMU_CAL_SAMPLES gyro readings. Returns false if the board moved;
  // call again until it succeeds. Blocks for about one second.
  bool calibrate();

  bool calibrated() const { return calibrated_; }

  // Reads one sample. On an I2C error the previous sample is kept.
  bool read();

 private:
  bool readRaw(int16_t raw[7]);
  bool writeReg(uint8_t reg, uint8_t value);

  int16_t bias_[3] = {0, 0, 0};  // board-frame gyro bias, counts
  bool calibrated_ = false;
};
