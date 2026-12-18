# Mainboard schematic (KiCad)

[`kriya_mainboard.kicad_sch`](kriya_mainboard.kicad_sch) is the circuit from the
Kriya Mainboard Build Guide: four AO3400 low-side motor channels (10 kΩ gate
pulldown, 1N4007 across each motor), the 470 µF bulk capacitor on the bench
supply input, the ESP32 DevKit on USB power and the MPU-6050 (GY-521) on I2C.
[`kriya_mainboard.pdf`](kriya_mainboard.pdf) is a printable copy.

Open it in KiCad 7 or later:

```bash
kicad hardware/kicad/kriya_mainboard.kicad_pro
```

then double-click the schematic. Run Inspect > Electrical Rules Checker after
any change.

## Files

| File | What it is |
| --- | --- |
| `kriya_mainboard.kicad_sch` | The schematic |
| `kriya_mainboard.kicad_pro` | KiCad project |
| `kriya.kicad_sym` | Custom symbols: `ESP32_DevKit_30pin` (pins in header order) and `GY-521_MPU6050`. Usable in other projects via Preferences > Manage Symbol Libraries |
| `sym-lib-table` | Adds the `kriya` library to this project |
| `gen_mainboard.py` | Generates all of the above |

The schematic is generated, so you can either edit it in KiCad (and stop
regenerating it), or change `gen_mainboard.py` and run it again, which
overwrites the schematic:

```bash
python3 hardware/kicad/gen_mainboard.py
```

## Nets

| Net | Connects |
| --- | --- |
| +BATT | Bench supply +, C1 +, every motor +, every diode cathode (band) |
| GND | Bench supply −, C1 −, every MOSFET source and pulldown, ESP32 GND (both), MPU GND |
| GATE_FL / FR / RL / RR | ESP32 GPIO 25 / 26 / 32 / 27 to Q1–Q4 gate and R1–R4 |
| Drain (per channel) | Motor −, diode anode, MOSFET drain |
| SDA / SCL | ESP32 GPIO 21 / 22 to MPU SDA / SCL |
| +3V3 | ESP32 3V3 to MPU VCC |

The ESP32's VIN stays unconnected: it runs from USB, and the bench supply only
feeds the motors.
