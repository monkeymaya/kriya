#include "radio.h"

#include <Arduino.h>
#include <RF24.h>

#include "config.h"

namespace {
RF24 rf(PIN_RADIO_CE, PIN_RADIO_CSN);
const uint8_t kAddress[6] = RADIO_ADDRESS;

int16_t clampAxis(int16_t v) {
  if (v > AXIS_MAX) return AXIS_MAX;
  if (v < -AXIS_MAX) return -AXIS_MAX;
  return v;
}
}  // namespace

bool Radio::begin() {
  chipOk_ = rf.begin() && rf.isChipConnected();

  // SPI.begin() inside rf.begin() drives SS (D10) HIGH, and D10 is the
  // rear-right motor pin. Force it back LOW so that motor can't start.
  digitalWrite(PIN_MOTOR_RR, LOW);

  if (!chipOk_) return false;

  rf.setChannel(RADIO_CHANNEL);
  rf.setDataRate(RF24_250KBPS);
  rf.setPALevel(RF24_PA_LOW);  // bench; HIGH for flight
  rf.setCRCLength(RF24_CRC_16);
  rf.setAutoAck(true);
  rf.enableDynamicPayloads();
  rf.enableAckPayload();
  rf.openReadingPipe(1, kAddress);
  rf.startListening();
  rf.writeAckPayload(1, &telemetry_, sizeof(telemetry_));

  windowStartMs_ = millis();
  return true;
}

void Radio::poll() {
  if (chipOk_) {
    uint8_t pipe;
    while (rf.available(&pipe)) {
      uint8_t size = rf.getDynamicPayloadSize();
      if (size == 0) continue;  // corrupt payload; the library already flushed it
      if (size != sizeof(ControlPacket)) {
        uint8_t junk[32];
        rf.read(junk, size > sizeof(junk) ? sizeof(junk) : size);
        rejected++;
        continue;
      }
      ControlPacket p;
      rf.read(&p, sizeof(p));
      if (p.version != PROTOCOL_VERSION) {
        rejected++;
        continue;
      }
      accept(p);

      // Queue fresh telemetry for the next ack. If the FIFO is full of stale
      // payloads (the TX went quiet), drop them first.
      if (!rf.writeAckPayload(1, &telemetry_, sizeof(telemetry_))) {
        rf.flush_tx();
        rf.writeAckPayload(1, &telemetry_, sizeof(telemetry_));
      }
    }
  }

  uint32_t now = millis();
  if (now - windowStartMs_ >= 1000) {
    pps_ = windowPackets_;
    lostPs_ = windowLost_;
    windowPackets_ = windowLost_ = 0;
    windowStartMs_ = now;
  }
}

void Radio::accept(const ControlPacket& p) {
  if (havePacket_) {
    uint8_t gap = (uint8_t)(p.seq - last_.seq - 1);  // wraps at 255
    if (gap < 100 && windowLost_ < 255 - gap) windowLost_ += gap;  // >=100 = TX restarted
  }
  last_ = p;
  if (last_.throttle > THROTTLE_MAX) last_.throttle = THROTTLE_MAX;
  last_.roll = clampAxis(last_.roll);
  last_.pitch = clampAxis(last_.pitch);
  last_.yaw = clampAxis(last_.yaw);

  havePacket_ = true;
  lastMs_ = millis();
  if (windowPackets_ < 255) windowPackets_++;
}

bool Radio::linkUp() const {
  return havePacket_ && linkAgeMs() < RADIO_LINK_TIMEOUT_MS;
}

uint32_t Radio::linkAgeMs() const {
  return havePacket_ ? millis() - lastMs_ : UINT32_MAX;
}
