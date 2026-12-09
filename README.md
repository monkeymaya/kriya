# kriya
Microcontroller Movement Engine

Flight firmware for a 3D-printed micro quadcopter: Arduino Nano (ATmega328P),
nRF24L01+ radio, MPU-6050 IMU and four 7 mm coreless brushed motors on a 1S LiPo.
Written from scratch; the only external library is [RF24](https://github.com/nRF24/RF24).

## Layout

| Path | What it is |
| --- | --- |
| `fc/` | Flight controller firmware (PlatformIO project) |
| `tx/` | Transmitter firmware (PlatformIO project) |
| `shared/protocol.h` | Radio packet formats and link settings used by both |

## System Architecture

```mermaid
flowchart TB
    subgraph TX["Transmitter (tx/): Nano + nRF24, 9V"]
        sticks["Sticks, arm switch, kill button<br/>(M0: test sweep)"]
        sender["sender<br/>ControlPacket every 20 ms"]
        txrf["nRF24<br/>250 kbps, channel 76"]
        txser["USB serial<br/>ack rate, quad telemetry"]
        sticks --> sender --> txrf --> txser
    end

    subgraph FC["Flight controller (fc/): Nano, 250 Hz loop, 1S LiPo"]
        mpu["MPU-6050<br/>I2C 400 kHz"]
        imu["imu<br/>gyro bias, axes to NED"]
        attitude["attitude<br/>complementary filter"]
        control["control<br/>angle loop, rate PID"]
        mixer["mixer<br/>X-quad mix, desaturate"]
        motors["motors<br/>4 x PWM, 976 Hz"]
        rxrf["nRF24"]
        radio["radio<br/>validate, link age, telemetry ack"]
        safety["safety<br/>arm, failsafe, cutoffs"]
        battery["battery<br/>supply mV via bandgap"]
        debug["debug<br/>serial plot of all modules"]

        mpu --> imu --> attitude
        imu -- "gyro rates" --> control
        attitude -- "roll, pitch" --> control
        control --> mixer --> motors
        rxrf --> radio
        radio -- "sticks" --> control
        radio -- "link age, arm" --> safety
        attitude -- "tilt" --> safety
        battery -- "mV" --> safety
        safety -- "armed or off" --> motors
    end

    mosfets["4 x MOSFET + diode"]
    props["4 x coreless motor"]
    pc["PC<br/>serial monitor / plotter"]

    txrf == "ControlPacket, 11 bytes, 50 Hz" ==> rxrf
    rxrf -. "Telemetry, 4 bytes, in the ack" .-> txrf
    motors --> mosfets --> props
    debug -- "USB serial 115200" --> pc

    classDef planned stroke-dasharray: 5 5
    class control,mixer,safety,motors,mosfets,props planned
```

Solid boxes are built (M0). Dashed boxes are planned: motors and their MOSFET
stage in M2, control, mixer and safety in M4. The telemetry ack carries the
battery voltage and worst loop time back to the transmitter.

Each 4 ms loop on the flight controller runs in this order:

1. `imu` reads one sample and converts it to the body frame
2. `attitude` updates roll and pitch
3. `radio` drains received packets and queues the next telemetry ack
4. `battery` samples the supply voltage (every 100 ms)
5. `safety`, `control`, `mixer` and `motors` (from M4; motors stay off until then)
6. `debug` prints if the serial buffer has room

## Status: milestone M0, bench electronics

The flight controller reads the IMU, estimates roll and pitch with a
complementary filter, receives 50 Hz control packets and streams it all over
serial. **Motors are never driven in M0**; their pins are held low.

The transmitter is a link-test sender: it transmits a slow roll/pitch sweep with
throttle 0 and arm off, and prints link statistics and the quad's telemetry.

## M0 wiring

| Nano pin | Flight controller | Transmitter |
| --- | --- | --- |
| D7 | nRF24 CE | nRF24 CE |
| D8 | nRF24 CSN | nRF24 CSN |
| D11 / D12 / D13 | nRF24 MOSI / MISO / SCK | nRF24 MOSI / MISO / SCK |
| A4 / A5 | MPU-6050 SDA / SCL | |
| D4 | Status LED through 470 ohm | |

- Power each nRF24 from a 3.3 V low-dropout regulator (MCP1700-3302 or HT7333)
  with a 10 uF capacitor at the module, not from the Nano's 3V3 pin.
- MPU-6050 (GY-521) VCC to 5V, GND to GND. Mount it flat, components up, with its
  printed X arrow toward the nose, or change `IMU_MAP_*` in `fc/include/config.h`.
- D3, D6, D9 and D10 are reserved for the motor MOSFETs (M2).

## Build and upload

Install [PlatformIO](https://platformio.org/install) (the VS Code extension or
`pip install platformio`), then:

```bash
cd fc
pio run -t upload
pio device monitor
```

Same for `tx/`. If upload fails with "not in sync", switch `board` in that
project's `platformio.ini` to `nanoatmega328new`.

## Flight controller serial commands

Open the monitor at 115200 baud (or the Arduino IDE Serial Plotter for graphs).
Type a letter and press Enter:

| Key | Shows |
| --- | --- |
| `a` | Roll and pitch angles in degrees (default) |
| `g` | Gyro rates in deg/s: p roll, q pitch, r yaw |
| `r` | Received sticks and link state |
| `s` | Once a second: packets/s, lost/s, link age ms, loop work us, overruns, supply mV, I2C errors |
| `c` | Recalibrate the gyro (keep the board still) |
| `h` | Help |

Status LED: solid = radio link up, slow blink = no link, fast blink = IMU not found.

## M0 exit checks

- [ ] Board flat: roll and pitch read within a degree or two of 0
- [ ] Right side down gives positive roll; nose up gives positive pitch
- [ ] Gyro view: roll right gives positive p, nose up positive q, nose right (clockwise from above) positive r
- [ ] Angles follow hand tilt smoothly and settle back after you stop
- [ ] Status view with the transmitter running: about 50 packets/s, near 0 lost, at 10 m
- [ ] Loop work stays well under 4000 us; overruns stay at 0
- [ ] Transmitter prints ~100% acked and the quad's supply voltage

## Conventions

Body frame is NED: x = nose, y = right, z = down. Roll + = right side down,
pitch + = nose up, yaw + = nose right. Stick signs in `ControlPacket` match.
