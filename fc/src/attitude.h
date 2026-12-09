// Complementary filter: roll and pitch angles from gyro + accelerometer.
#pragma once

#include "imu.h"

class Attitude {
 public:
  float roll = 0;   // deg, + = right side down
  float pitch = 0;  // deg, + = nose up

  // dt in seconds. The first call starts from the accelerometer angles.
  void update(const Imu& imu, float dt);

  // Tilt from level in degrees, for arming and crash checks.
  float tilt() const;

 private:
  bool started_ = false;
};
