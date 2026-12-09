// kriya transmitter, milestone M0: radio link test.
//
// Sends a ControlPacket at 50 Hz with throttle 0, arm off, and roll/pitch
// sweeping slowly so the quad's 'r' debug view shows moving values. Prints
// link statistics and the quad's telemetry once per second.
//
// M1 replaces the sweep with joysticks, an arm switch and a kill button.

#include <Arduino.h>
#include <RF24.h>
#include <math.h>

#include "protocol.h"

#define PIN_RADIO_CE  7
#define PIN_RADIO_CSN 8

namespace {
RF24 rf(PIN_RADIO_CE, PIN_RADIO_CSN);
const uint8_t kAddress[6] = RADIO_ADDRESS;

ControlPacket pkt = {};
Telemetry telem = {};
bool haveTelem = false;

uint8_t sent = 0, acked = 0;
uint32_t lastSendMs = 0, lastReportMs = 0;
}  // namespace

void setup() {
  Serial.begin(115200);
  Serial.println(F("kriya tx M0 link test"));

  if (!rf.begin() || !rf.isChipConnected()) {
    Serial.println(F("nRF24 not responding: check CE=D7, CSN=D8, SPI pins, 3.3 V"));
    for (;;) {}
  }
  rf.setChannel(RADIO_CHANNEL);
  rf.setDataRate(RF24_250KBPS);
  rf.setPALevel(RF24_PA_LOW);
  rf.setCRCLength(RF24_CRC_16);
  rf.setAutoAck(true);
  rf.enableDynamicPayloads();
  rf.enableAckPayload();
  rf.setRetries(RADIO_RETRY_DELAY, RADIO_RETRY_COUNT);
  rf.openWritingPipe(kAddress);
  rf.stopListening();

  pkt.version = PROTOCOL_VERSION;
  Serial.println(F("Sending at 50 Hz"));
}

void loop() {
  uint32_t now = millis();

  if (now - lastSendMs >= RADIO_SEND_PERIOD_MS) {
    lastSendMs += RADIO_SEND_PERIOD_MS;
    if (now - lastSendMs > RADIO_SEND_PERIOD_MS) lastSendMs = now;  // fell behind

    float phase = now * (2.0f * PI / 4000.0f);  // 4 s sweep
    pkt.seq++;
    pkt.flags = 0;     // never arm from the test sender
    pkt.throttle = 0;
    pkt.roll = (int16_t)(300 * sinf(phase));
    pkt.pitch = (int16_t)(300 * cosf(phase));
    pkt.yaw = 0;

    sent++;
    if (rf.write(&pkt, sizeof(pkt))) {
      acked++;
      while (rf.available()) {
        uint8_t size = rf.getDynamicPayloadSize();
        if (size == sizeof(Telemetry)) {
          rf.read(&telem, sizeof(telem));
          haveTelem = true;
        } else if (size > 0) {
          uint8_t junk[32];
          rf.read(junk, size > sizeof(junk) ? sizeof(junk) : size);
        }
      }
    }
  }

  if (now - lastReportMs >= 1000) {
    lastReportMs = now;
    Serial.print(F("sent "));
    Serial.print(sent);
    Serial.print(F(" acked "));
    Serial.print(acked);
    Serial.print(F(" ("));
    Serial.print(sent ? 100 * acked / sent : 0);
    Serial.print(F("%)"));
    if (haveTelem) {
      Serial.print(F(" | quad "));
      Serial.print(telem.battery_mv);
      Serial.print(F(" mV, state "));
      Serial.print(telem.state);
      Serial.print(F(", loop max "));
      Serial.print(telem.loop_max / 10.0f, 1);
      Serial.print(F(" ms"));
    }
    Serial.println();
    sent = acked = 0;
  }
}
