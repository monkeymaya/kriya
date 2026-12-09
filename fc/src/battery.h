// Supply voltage via the ATmega328P's internal 1.1 V bandgap. With the LiPo
// wired to the 5V pin the supply is also the ADC reference, so a divider can't
// measure it; reading the fixed bandgap against the supply can.
#pragma once

#include <stdint.h>

class Battery {
 public:
  void begin();
  void update();  // call every loop; samples at 1000 / BATTERY_PERIOD_MS Hz
  uint16_t millivolts() const { return mv_; }

 private:
  uint16_t sample();
  uint16_t mv_ = 0;
  uint32_t lastMs_ = 0;
};
