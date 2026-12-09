#include "attitude.h"

#include <math.h>

#include "config.h"

void Attitude::update(const Imu& imu, float dt) {
  // Angles from gravity alone. In NED the accelerometer reads (0, 0, -1 g)
  // when level, so both terms are negated.
  float accRoll = atan2f(-imu.ay, -imu.az) * RAD_TO_DEG;
  float accPitch = atan2f(imu.ax, sqrtf(imu.ay * imu.ay + imu.az * imu.az)) * RAD_TO_DEG;

  if (!started_) {
    roll = accRoll;
    pitch = accPitch;
    started_ = true;
    return;
  }

  // Integrate the gyro; small-angle approximation is fine up to ~30 deg.
  roll += imu.gx * dt;
  pitch += imu.gy * dt;

  // Pull toward the accelerometer only while it is measuring mostly gravity.
  float g2 = imu.ax * imu.ax + imu.ay * imu.ay + imu.az * imu.az;
  if (g2 > ATT_ACCEL_MIN_G * ATT_ACCEL_MIN_G && g2 < ATT_ACCEL_MAX_G * ATT_ACCEL_MAX_G) {
    roll = ATT_ALPHA * roll + (1.0f - ATT_ALPHA) * accRoll;
    pitch = ATT_ALPHA * pitch + (1.0f - ATT_ALPHA) * accPitch;
  }
}

float Attitude::tilt() const {
  float r = fabsf(roll), p = fabsf(pitch);
  return r > p ? r : p;
}
