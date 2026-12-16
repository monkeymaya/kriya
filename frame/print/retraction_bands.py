#!/usr/bin/env python3
"""Give each height band of a sliced retraction test its own retraction length.

Slice retraction_test.stl with 3dwox1_pla.ini plus retraction_test.ini (no
wipe, so every retraction is a plain "G1 E-<len> F<speed>" / "G1 E<len>
F<speed>" pair), then:

    python3 retraction_bands.py in.gcode out.gcode

Bands are 4 mm tall: 1 mm retraction for the bottom band, then 2, 3, 4, 5 and
6 mm. Pick the band with the least stringing and set retract_length to it.
"""
import re
import sys

BAND_MM = 4.0
LENGTHS = [1, 2, 3, 4, 5, 6]

src, dst = sys.argv[1], sys.argv[2]
text = open(src).read()
base = re.search(r"^; retract_length = ([\d.]+)", text, re.M)
if not base:
    sys.exit("no '; retract_length' in the G-code footer; was it sliced with PrusaSlicer?")
base = float(base.group(1))
pat = re.compile(r"^G1 E(-?)" + re.escape(f"{base:g}") + r" F(\d+)$")

out, z, band, changed = [], 0.0, -1, 0
for line in text.split("\n"):
    m = re.match(r"^;Z:([\d.]+)", line)
    if m:
        z = float(m.group(1))
        b = min(int((z - 1e-6) // BAND_MM), len(LENGTHS) - 1)
        if b != band:
            band = b
            out.append(f";RETRACTION TEST: {LENGTHS[band]} mm from z {z:.2f}")
    m = pat.match(line)
    if m and band >= 0:
        line = f"G1 E{m.group(1)}{LENGTHS[band]} F{m.group(2)}"
        changed += 1
    out.append(line)

open(dst, "w").write("\n".join(out))
print(f"rescaled {changed} retraction moves into {len(LENGTHS)} bands of {BAND_MM:g} mm")
