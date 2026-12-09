// Radio protocol shared by the flight controller (fc/) and the transmitter (tx/).
// Both sides must be built from the same copy of this file.
#pragma once

#include <stdint.h>

#define PROTOCOL_VERSION 1

// nRF24 link settings. Channel 76 = 2.476 GHz; channels above 83 are outside
// the 2.4 GHz licence-free band.
#define RADIO_CHANNEL        76
#define RADIO_ADDRESS        "KRYA1"  // 5 bytes, unique to this TX/quad pair
#define RADIO_RETRY_DELAY    2        // (n + 1) * 250 us; >= 500 us needed for ack payloads at 250 kbps
#define RADIO_RETRY_COUNT    1
#define RADIO_SEND_PERIOD_MS 20       // 50 Hz

// Stick ranges
#define THROTTLE_MAX 1000
#define AXIS_MAX     500

// ControlPacket.flags bits
#define FLAG_ARM  0x01  // arm switch on
#define FLAG_RATE 0x02  // 0 = angle mode, 1 = rate mode
#define FLAG_KILL 0x04  // kill button held

// Transmitter -> quad, 11 bytes, sent every RADIO_SEND_PERIOD_MS.
struct __attribute__((packed)) ControlPacket {
  uint8_t  version;   // PROTOCOL_VERSION; other versions are dropped
  uint8_t  seq;       // +1 every packet, used to count lost packets
  uint8_t  flags;     // FLAG_*
  uint16_t throttle;  // 0..THROTTLE_MAX
  int16_t  roll;      // -AXIS_MAX..AXIS_MAX, positive = roll right
  int16_t  pitch;     // -AXIS_MAX..AXIS_MAX, positive = nose up
  int16_t  yaw;       // -AXIS_MAX..AXIS_MAX, positive = clockwise from above
};

enum QuadState : uint8_t {
  STATE_DISARMED    = 0,
  STATE_ARMED       = 1,
  STATE_FAILSAFE    = 2,
  STATE_LOW_BATTERY = 3,
};

// Quad -> transmitter, 4 bytes, returned in the ack of the next packet.
struct __attribute__((packed)) Telemetry {
  uint16_t battery_mv;  // supply voltage in millivolts
  uint8_t  state;       // QuadState
  uint8_t  loop_max;    // worst loop time since last packet, 0.1 ms units
};

static_assert(sizeof(ControlPacket) == 11, "ControlPacket must be 11 bytes");
static_assert(sizeof(Telemetry) == 4, "Telemetry must be 4 bytes");
