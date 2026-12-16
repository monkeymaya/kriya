// Retraction test: two thin towers 40 mm apart, so every layer has a long
// travel over open air. retraction_bands.py then gives each band of
// height its own retraction length (1, 2, 3, 4, 5, 6 mm from the bottom, 4 mm
// per band).
$fn = 48;
for (x = [-20, 20]) translate([x, 0, 0]) cylinder(d = 8, h = 24);
