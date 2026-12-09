// nRF24 receiver: control packets in, telemetry out in the ack payload.
#pragma once

#include <stdint.h>

#include "protocol.h"

class Radio {
 public:
  // Returns false if the nRF24 does not answer over SPI.
  bool begin();

  // Drains the receive FIFO. Call every loop.
  void poll();

  // Queued for the ack of the next packet received.
  void setTelemetry(const Telemetry& t) { telemetry_ = t; }

  bool chipOk() const { return chipOk_; }
  bool linkUp() const;
  uint32_t linkAgeMs() const;

  // Last valid packet, values clamped to their ranges.
  const ControlPacket& sticks() const { return last_; }

  // Link statistics, updated once per second.
  uint8_t packetsPerSec() const { return pps_; }
  uint8_t lostPerSec() const { return lostPs_; }
  uint32_t rejected = 0;  // wrong size or version, since boot

 private:
  void accept(const ControlPacket& p);

  ControlPacket last_ = {};
  Telemetry telemetry_ = {};
  bool chipOk_ = false;
  bool havePacket_ = false;
  uint32_t lastMs_ = 0;

  uint32_t windowStartMs_ = 0;
  uint8_t windowPackets_ = 0, windowLost_ = 0;
  uint8_t pps_ = 0, lostPs_ = 0;
};
