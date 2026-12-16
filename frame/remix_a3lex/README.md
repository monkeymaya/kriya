# Remix: a3lex's 10 cm quad, fitted with the kriya ESP32 mainboard

Based on [small quadrocopter drone INAV cleanflight betaflight](https://www.thingiverse.com/thing:3347632)
by **a3lex** on Thingiverse, licensed
[Creative Commons Attribution](https://creativecommons.org/licenses/by/4.0/).
The original files are kept here unmodified: `quad10cm-with-rx.stl`,
`ORIGINAL_README.txt` and `ORIGINAL_LICENSE.txt`.

## Changes

- `quad10cm-body.stl`: the original body with its two internal centre-line
  caps removed so the mirrored halves form one closed solid that OpenSCAD can
  process, and without the separate receiver-shelf piece. Shape otherwise
  unchanged.
- `quad10cm_esp32.scad` adds, for the 33 x 76 mm mainboard tied down at rows 1
  and 14:
  - motor towers on the four cups, growing out of them on cone-shaped bases
    (8520 motors push in from below and stop against a top lip), raising the
    76 mm props 4 mm above the ESP32 stack
  - board supports 4 mm above the arms: full-width walls under rows 1 and 30
    on cross-beams that run 5 mm into the arms, with sloped fillets, and a bar
    across the centre pocket under row 14; the rear wall is notched to clear
    the ESP32 header joints on row 30
  - zip-tie grooves under the front beam and the centre body
  - the original's underside recess filled in: its flat 42 x 26 mm ceiling
    needed support material

The result is one closed solid that prints flat with no supports. Render with
`openscad --export-format binstl -o quad10cm_esp32.stl quad10cm_esp32.scad`.

## Compared with frame_v3_esp32

Sliced with the kriya 3DWOX profile at 2 walls and 15% infill: about 3 h 12 min
and 32.5 g of PLA, against 1 h 45 min and 14.5 g for `../frame_v3_esp32.scad`.
Wider motor spacing (about 98 mm) and a body shape that has flown are the
advantages; the extra 18 g is the cost.
