# Frame v2

X-configuration frame for 76 mm (3 in) Tello-style propellers and 8520 coreless
motors. The deck carries the 20 x 80 mm perfboard on standoffs, and the motor
tubes are tall enough that the props spin above the electronics. Everything
prints flat with no supports.

Source: [`frame_v2.scad`](frame_v2.scad) (OpenSCAD). All sizes are parameters
at the top of the file. Ready-to-print STLs at the default sizes are in
[`stl/`](stl); regenerate them after setting your measurements.

| Item | Default |
| --- | --- |
| Motor spacing, neighbouring motors | 90 mm (127 mm diagonal) |
| Gap between prop tips | 14 mm |
| Prop height, from the underside of the deck | 24 mm |
| Clearance above the electronics | 4 mm |
| Footprint | about 101 mm square |
| Deck | 86 x 26 mm, M2 standoffs 3 mm tall |

## ESP32 version

[`frame_v3_esp32.scad`](frame_v3_esp32.scad) reuses this frame with a deck for
a perfboard cut to 13 x 30 holes (33 x 76 mm), held down by two zip ties that
wrap the board and deck at rows 1 and 14 (count rows from the nose; keep those
two rows free of parts). The board sits on 4 mm support bars, so solder joints
and the battery strap fit underneath.

Board layout: power stage (rails, 470 µF cap, four AO3400 channels with their
motor wire pads at the corners) in rows 2-12; ESP32 on female headers in
columns B and L, rows 16-30, USB-C past the rear edge; MPU-6050 under the
ESP32 on row 17. The motor tubes grow to 26 mm so the props clear the stack
by 4 mm. STLs are in [`stl/esp32/`](stl/esp32). Measure the stack height with
the ESP32 plugged in (`board_stack_h`, default 17 mm) before printing.

## Smooth frame (v4)

[`frame_v4_organic.scad`](frame_v4_organic.scad) is the ESP32 frame redrawn
from scratch with the same board, motor and prop layout as v3, but with every
part blended into the next:

- the deck and arms are one outline, with rounded fillets where they meet
- a rounded spine runs along each arm, rising from the deck to the motor tube
- the tubes thicken toward the base and flare into the arm with a curved fillet
- zip ties and the battery strap go through slots just inside the deck edge
- the legs plug into the bottom of the motor tubes instead of sliding over
  them (the v2/v3 legs hit the arm roots and can't slide fully on)

Everything faces up or sideways, so nothing overhangs except the small motor
lip at the top of each tube. STLs are in [`stl/v4/`](stl/v4). With
`print/3dwox1_pla.ini` the plate (frame and four legs) is 2 h 20 min and about
18.5 g of PLA, against 2 h 08 min and 15 g for v3; the extra goes into the
stiffer tube bases and spines. The fit test is 25 min (3.2 g) and checks both
the motor fit and the leg peg (`leg_fit`).

Assembly differences from v3:

1. **Board:** thread each zip tie down through a slot on one side of the deck,
   under the deck, up through the slot on the other side and over the board.
2. **Battery:** the strap goes through the two long slots at the front window,
   over the deck under the board, and around the battery underneath.
3. **Legs:** push each leg's peg into the bottom of a motor tube after fitting
   the motor, with the open side of the peg facing the frame centre. The motor
   wires come down through the peg and out of that opening, just under the arm.

## Measure first

Set these at the top of `frame_v2.scad`; the console prints the resulting
clearances when you render.

| Parameter | What to measure |
| --- | --- |
| `board_stack_h` | Bottom of the perfboard to the top of its tallest part (Nano, headers, nRF24, capacitor) |
| `hole_dx`, `hole_dy` | Perfboard mounting holes, centre to centre, along the length and width |
| `battery_t` | Battery thickness |

## Parts

Set `part` at the top of the file (or in the Customizer), render with F6, then
File > Export > STL. Or render from the command line, which doesn't need the
OpenSCAD window:

```bash
cd frame
for p in fit_test frame leg plate; do
  openscad --export-format binstl -o stl/$p.stl -D "part=\"$p\"" frame_v2.scad
done
```

Any measurement can be overridden the same way, for example
`-D board_stack_h=13`.

| `part` | What it renders |
| --- | --- |
| `fit_test` | One motor tube and one leg, under 2 g of PLA. Print this first. |
| `plate` | The frame plus four legs, ready to print together |
| `frame` | The frame only |
| `leg` | One leg |
| `assembly` | Preview only: frame with ghost motors, props, board and battery |

## Printing on the Sindoh 3DWOX 1

Either import the STL into 3DWOX Desktop, or slice it with PrusaSlicer using
[`print/3dwox1_pla.ini`](print/3dwox1_pla.ini) and send it over the network
with the `3dwox` tool, which adds the header the Sindoh firmware expects:

```bash
flatpak run --command=prusa-slicer com.prusa3d.PrusaSlicer \
  --export-gcode --load print/3dwox1_pla.ini -o gcode/fit_test.gcode stl/esp32/fit_test.stl
3dwox send gcode/fit_test.gcode
```

At these settings the fit test takes about 16 minutes (1.9 g) and the ESP32
plate about 1 h 45 min (14.3 g).

Settings (the same in either slicer):

- Material: PLA
- Layer height: 0.2 mm
- Walls / shells: 3 (1.2 mm); the tubes are sized for this
- Infill: 30%
- Supports: none
- Bed adhesion: 3 mm brim (set in the profile), which helps the tall tubes and legs stay put
- Orientation: as exported, flat side down; legs stand foot down

The plate is 101 x 101 x 23 mm, well inside the 210 x 200 mm bed. At the
default sizes the frame is about 8.4 cm³ and each leg 0.6 cm³, about 13 g of
PLA for the frame and four legs if printed solid; 3DWOX Desktop's estimate
will be a little lower with 30% infill.

## Fit test

1. Print `fit_test`.
2. Push a motor in from the bottom of the tube, wires down, until its top face
   touches the lip. It should need a firm push and not wobble.
   - Too tight: raise `motor_fit` by 0.1.
   - Loose: lower `motor_fit` by 0.1.
3. Slide the leg onto the bottom of the tube. It should hold by friction.
   Adjust `leg_fit` the same way.

## Assembly

1. **Motors:** push each motor in from below until it seats against the lip.
   Prop thrust pushes the motor up into the lip, so it can't pull out in
   flight. A drop of CA glue at the slit is optional. Put each motor in its
   corner according to the rotation plan in the design doc, and check its spin
   direction on the bench before fitting props.
2. **Board:** screw the perfboard onto the four standoffs with M2 x 6 mm
   screws. The triangle cut into the front of the deck marks the nose (+X),
   so mount the board and IMU facing that way.
3. **Battery:** strap it under the deck. The strap goes round the deck at the
   two notches in the middle, passing over the deck under the board.
4. **Legs:** slide one onto the bottom of each motor tube, with the wire notch
   facing the frame centre. Run the motor wires down through the leg and out
   of the notch.
5. **Props:** press them onto the motor shafts, matching each prop's direction
   to its motor.
