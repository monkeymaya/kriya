#include "battery.h"

#include <Arduino.h>

#include "config.h"

void Battery::begin() {
  // Reference = AVcc, input = 1.1 V bandgap (MUX 0b1110). Nothing else in the
  // firmware uses the ADC, so the mux is set once.
  ADMUX = _BV(REFS0) | _BV(MUX3) | _BV(MUX2) | _BV(MUX1);
  delay(2);  // bandgap settling
  sample();  // first conversion after a mux change is inaccurate
  mv_ = sample();
  lastMs_ = millis();
}

uint16_t Battery::sample() {
  ADCSRA |= _BV(ADSC);  // ~104 us at the default ADC clock
  while (ADCSRA & _BV(ADSC)) {}
  uint16_t adc = ADC;
  if (adc == 0) return 0;
  return (uint16_t)(BANDGAP_MV * 1023UL / adc);
}

void Battery::update() {
  uint32_t now = millis();
  if (now - lastMs_ < BATTERY_PERIOD_MS) return;
  lastMs_ = now;
  // Light smoothing: 3/4 old + 1/4 new
  mv_ = (uint16_t)(((uint32_t)mv_ * 3 + sample()) / 4);
}
