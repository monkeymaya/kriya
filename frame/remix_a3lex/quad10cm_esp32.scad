// Remix of "small quadrocopter drone INAV cleanflight betaflight" by a3lex
// (https://www.thingiverse.com/thing:3347632), licensed CC BY. The original
// mesh, quad10cm-with-rx.stl, is in this folder unmodified. It was exported as
// two mirrored halves with internal caps on the centre line, which OpenSCAD
// can't process; quad10cm-body.stl is the same body with those internal caps
// removed (so the halves join into one closed solid) and without the separate
// receiver-shelf piece.
//
// Changes for the kriya ESP32 mainboard (perfboard cut to 13 x 30 holes,
// 33 x 76 mm, tied down with zip ties at rows 1 and 14):
//   - motor towers on the four cups, so the 76 mm props spin above the
//     ESP32 stack instead of through it; motors push in from below and stop
//     against a lip that takes the thrust
//   - board supports 4 mm above the arms (room for underside solder joints):
//     a bar across the centre pocket under row 14, and posts on new front and
//     rear cross-beams under rows 1 and 30
//   - grooves under the centre body and the front beam that locate the two
//     zip ties
//   - the original receiver shelf is left off (it sat where the board goes)
//
// Units: mm. +X = nose. Render (F6) and export STL, or from the command line:
//   openscad --export-format binstl -o quad10cm_esp32.stl quad10cm_esp32.scad

/* [Board] */
board_l       = 76.2;  // along X
board_w       = 33.02;
board_stack_h = 17;    // MEASURE: perfboard bottom to top of the ESP32 stack
support_gap   = 4;     // board underside above the arm tops
zip_x         = [36.83, 3.81];  // rows 1 and 14
zip_w         = 4;

/* [Motors] */
motor_d   = 8.5;
motor_len = 20;
motor_fit = 0.25;
tube_wall = 1.2;
lip_t     = 0.8;
boss_d    = 7;
slit_w    = 0.8;
prop_hub_h = 1;
prop_clear = 4;

$fn = 48;

// ---- Measured from the original mesh --------------------------------------
cups      = [[50.4, 48.24], [50.4, -48.24], [-50.4, 48.24], [-50.4, -48.24]];
cup_top   = 12;    // cup and arm tops
pocket_z  = 9;     // floor of the centre pocket
arm_y_front = 30.5;  // inner edge of the arms at x = +-36.8

// ---- Derived ---------------------------------------------------------------
support_z = cup_top + support_gap;           // board underside
electronics_top = support_z + board_stack_h;
tube_top  = electronics_top + prop_clear - prop_hub_h;
prop_z    = tube_top + prop_hub_h;
bore_d    = motor_d + motor_fit;
tube_od   = bore_d + 2 * tube_wall;
motor_bottom = tube_top - lip_t - motor_len;
post_y    = [board_w / 2 - 2.3, board_w / 2];  // clears header joints at y 12.7

echo(str("Board underside at z ", support_z, ", electronics top ", electronics_top,
         ", prop plane ", prop_z, " (clearance ", prop_z - electronics_top, " mm)"));
echo(str("Motor towers ", tube_top - cup_top, " mm above the cups; motor bottom at z ",
         motor_bottom));
assert(motor_bottom > cup_top - 4, "motor would sit too low in the original cup");

module tower(c) {
  translate([c[0], c[1], cup_top - 2]) cylinder(d = tube_od, h = tube_top - cup_top + 2);
}

module tower_cuts(c) {
  out = atan2(c[1], c[0]);
  translate([c[0], c[1], 0]) {
    translate([0, 0, -1]) cylinder(d = bore_d, h = tube_top - lip_t + 1);
    translate([0, 0, -1]) cylinder(d = boss_d, h = tube_top + 2);
    // clamp slit, outer side, tower only
    rotate(out) translate([tube_od / 2, 0, (cup_top + tube_top) / 2])
      cube([tube_od, slit_w, tube_top - cup_top + 0.2], center = true);
  }
}

// Cross-beam between two arms on the bed, with board posts on top.
module beam(x) {
  translate([x - 3, -(arm_y_front + 1), 0]) cube([6, 2 * (arm_y_front + 1), 3]);
  for (s = [1, -1])
    translate([x - 1, s > 0 ? post_y[0] : -post_y[1], 0])
      cube([2, post_y[1] - post_y[0], support_z]);
}

module additions() {
  for (c = cups) tower(c);
  beam(zip_x[0]);              // front, under row 1
  beam(-(board_l / 2 - 1.27)); // rear, under row 30
  // bar across the centre pocket under row 14
  translate([zip_x[1] - 1, -(board_w / 2 - 1.5), pocket_z - 0.5])
    cube([2, board_w - 3, support_z - pocket_z + 0.5]);
}

module removals() {
  for (c = cups) tower_cuts(c);
  // zip tie grooves underneath the front beam and the centre body
  for (x = zip_x)
    translate([x - 1.75, -40, -1]) cube([3.5, 80, 2.2]);
}

difference() {
  union() {
    import("quad10cm-body.stl", convexity = 6);
    additions();
  }
  removals();
}

// Preview only (F5): ghost board, ESP32 stack and prop discs
%translate([-board_l / 2, -board_w / 2, support_z]) cube([board_l, board_w, 1.6]);
%translate([-board_l / 2 + 22, -14.5, support_z + 1.6]) cube([52, 29, board_stack_h - 1.6]);
for (c = cups) %translate([c[0], c[1], prop_z]) cylinder(d = 76, h = 0.6);
