// Serial output for bench work. Lines are formatted for the Arduino IDE
// Serial Plotter ("label:value,label:value") and are skipped, never blocked
// on, when the serial buffer is full, so printing can't stretch the loop.
//
// Commands (type a letter and press Enter):
//   a  plot roll and pitch angles (default)
//   g  plot gyro rates
//   r  plot received sticks
//   s  status line once per second
//   c  recalibrate the gyro (keep the board still)
//   h  help
#pragma once

#include <stdint.h>

#include "attitude.h"
#include "battery.h"
#include "imu.h"
#include "radio.h"

struct LoopStats {
  uint16_t workMaxUs;  // worst loop work time over the last full second
  uint16_t overruns;   // loops that missed their 4 ms slot, since boot
};

class Debug {
 public:
  void begin();
  void update(const Imu& imu, const Attitude& att, const Radio& radio,
              const Battery& battery, const LoopStats& loop);

  // True once after the user sends 'c'.
  bool takeCalibrateRequest();

  void printHelp();

 private:
  enum Mode : uint8_t { ANGLES, GYRO, STICKS, STATUS };
  void readCommands();
  bool send(const char* line);

  Mode mode_ = ANGLES;
  bool calibrateRequested_ = false;
  uint32_t lastMs_ = 0;
  uint32_t lastStatusMs_ = 0;
};
