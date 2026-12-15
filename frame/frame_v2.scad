// kriya micro quad frame, v2
//
// X-configuration frame sized around 76 mm (3 in) Tello-style propellers and
// 8520 coreless motors, with a deck that carries the 20 x 80 mm perfboard on
// standoffs. Motor tubes are tall enough that the props spin above the
// electronics, and the frame prints flat with no supports.
//
// Units: mm. +X = nose, +Z = up. Pick what to render with `part`, then
// Render (F6) and Export as STL.
//
// Values marked MEASURE are defaults; replace them with your own before
// printing. The console echoes the resulting clearances.

/* [Output] */
part = "plate"; // [plate, frame, leg, fit_test, assembly]

/* [Propellers and motors] */
prop_d    = 76;   // propeller diameter (Tello 3044P)
prop_gap  = 14;   // gap between neighbouring prop tips
motor_d   = 8.5;  // 8520 motor can diameter
motor_len = 20;   // 8520 motor can length
motor_fit = 0.25; // added to the bore; raise if the motor won't go in, lower if loose
boss_d    = 7;    // hole in the top lip: clears the shaft, bearing boss and prop hub
lip_t     = 0.8;  // top lip that takes the thrust load
tube_wall = 1.2;  // 3 perimeters at 0.4 mm
slit_w    = 0.8;  // clamp slit so the tube grips the motor
prop_hub_h = 1;   // height of the prop blades above the motor's top face (approx.)

/* [Electronics] */
board_l       = 80;  // perfboard length (along X)
board_w       = 20;  // perfboard width
board_stack_h = 15;  // MEASURE: bottom of the perfboard to the top of its tallest part
hole_dx       = 76;  // MEASURE: perfboard mounting holes, centre to centre along X
hole_dy       = 16;  // MEASURE: perfboard mounting holes, centre to centre along Y
standoff_h    = 3;   // gap under the board for solder joints and the battery strap
standoff_od   = 4.6;
screw_hole_d  = 1.8; // for M2 screws threading into the plastic
prop_clear    = 4;   // vertical gap between the top of the electronics and the props
board_mount   = "screws"; // [screws, zipties]
// zipties: the board sits on support bars and is held by zip ties that wrap
// the board and deck at these X positions; keep those board rows free of parts.
zip_x         = [];
zip_w         = 4;   // zip tie width plus clearance

/* [Battery and legs] */
battery_t = 7;   // MEASURE: battery thickness (300 mAh 1S is about 6-7 mm)
strap_w   = 10;  // hook-and-loop battery strap width
strap_x   = 0;   // strap position along X
leg_fit   = 0.3; // added to the leg socket; raise if the legs won't slide on

/* [Frame] */
deck_t     = 2;   // deck plate thickness
deck_rim   = 3;
arm_t      = 2.4; // arm plate thickness
arm_root_w = 8;
arm_tip_w  = 7;
rib_w      = 1.6; // vertical stiffening rib on each arm
rib_h      = 7;
arm_root_inset = 8; // where the arms join the deck, measured in from each end

$fn = 48;

// ---- Derived values --------------------------------------------------------

motor_spacing = prop_d + prop_gap;          // neighbouring motor centres
m = motor_spacing / 2;                      // motor centre offset in X and Y
bore_d  = motor_d + motor_fit;
tube_od = bore_d + 2 * tube_wall;

deck_l = board_l + 2 * deck_rim;
deck_w = board_w + 2 * deck_rim;

electronics_top = deck_t + standoff_h + board_stack_h;
tube_h = max(motor_len + lip_t, electronics_top + prop_clear - prop_hub_h);
prop_z = tube_h + prop_hub_h;               // height of the prop plane
motor_bottom_z = tube_h - lip_t - motor_len;

leg_h  = battery_t + 3;                     // how far the legs reach below the deck
cup_h  = 6;                                 // how far each leg slides over its tube
cup_id = tube_od + leg_fit;
leg_od = cup_id + 1.6;                      // 2 perimeters around the socket

corners = [[1, 1], [1, -1], [-1, 1], [-1, -1]];

echo(str("Motor spacing ", motor_spacing, " mm (diagonal ",
         round(motor_spacing * sqrt(2)), " mm), prop tip gap ", prop_gap, " mm"));
echo(str("Tube height ", tube_h, " mm, prop plane at ", prop_z,
         " mm, electronics top at ", electronics_top, " mm, clearance ",
         prop_z - electronics_top, " mm"));
echo(str("Footprint ", round(2 * m + tube_od), " mm square; legs reach ",
         leg_h, " mm below the deck"));
assert(motor_bottom_z >= 0, "motor would stick out of the bottom of its tube");
assert(2 * m + leg_od < 200, "frame too large for the 3DWOX 1 bed (210 x 200 mm)");

// ---- Helpers ---------------------------------------------------------------

module rounded_rect(l, w, r) {
  offset(r = r) offset(delta = -r) square([l, w], center = true);
}

// Flat bar between two points, width w0 at p0 and w1 at p1.
module bar(p0, p1, w0, w1, h) {
  linear_extrude(h)
    hull() {
      translate(p0) circle(d = w0);
      translate(p1) circle(d = w1);
    }
}

// ---- Frame -----------------------------------------------------------------

module deck_body() {
  linear_extrude(deck_t) rounded_rect(deck_l, deck_w, 3);
  if (board_mount == "screws") {
    // Standoffs on solid pads
    for (c = corners)
      translate([c[0] * hole_dx / 2, c[1] * hole_dy / 2, 0]) {
        cylinder(d = standoff_od + 2.4, h = deck_t);
        cylinder(d = standoff_od, h = deck_t + standoff_h);
      }
  } else {
    // A support bar across the board under each zip tie...
    for (x = zip_x)
      translate([x - 1, -(board_w / 2 - 1.5), 0])  // 2 mm: clears the next row's joints
        cube([2, board_w - 3, deck_t + standoff_h]);
    // ...and two small pads under the rear corners
    for (s = [1, -1])
      translate([-(board_l / 2 - 1.5), s * (board_w / 2 - 1.2), 0])
        cylinder(d = 2.4, h = deck_t + standoff_h);
  }
}

module deck_cuts() {
  win_x0 = 4;                                       // centre bar half-width
  win_x1 = hole_dx / 2 - standoff_od / 2 - 2.5;     // stop short of the pads
  gap = zip_w / 2 + 2;                              // solid deck around each bar
  // Lightening windows [x0, x1], leaving solid deck under every support
  windows = board_mount == "screws"
    ? [[win_x0, win_x1], [-win_x1, -win_x0]]
    : [[zip_x[1] + gap, zip_x[0] - gap], [-(board_l / 2 - 4), zip_x[1] - gap]];
  for (w = windows)
    translate([(w[0] + w[1]) / 2, 0, -1])
      linear_extrude(deck_t + 2)
        rounded_rect(w[1] - w[0], deck_w - 2 * deck_rim, 2);
  if (board_mount == "screws") {
    // Screw holes
    for (c = corners)
      translate([c[0] * hole_dx / 2, c[1] * hole_dy / 2, -1])
        cylinder(d = screw_hole_d, h = deck_t + standoff_h + 2);
    // Nose marker: triangle pointing +X, so the IMU and board go on the right way
    translate([deck_l / 2 - 5, 0, -1])
      linear_extrude(deck_t + 2)
        polygon([[3, 0], [-2, 2.5], [-2, -2.5]]);
  } else {
    // Zip tie notches in both long edges
    for (x = zip_x, s = [1, -1])
      translate([x, s * deck_w / 2, deck_t / 2])
        cube([zip_w, 3, deck_t + 2], center = true);
    // Nose marker: V notch in the front edge
    translate([0, 0, -1])
      linear_extrude(deck_t + 2)
        polygon([[deck_l / 2 + 1, 3], [deck_l / 2 + 1, -3], [deck_l / 2 - 3, 0]]);
  }
  // Strap guides: shallow notches in both long edges
  for (s = [1, -1])
    translate([strap_x, s * deck_w / 2, deck_t / 2])
      cube([strap_w + 1, 2, deck_t + 2], center = true);
}

module arm(c) {
  root = [c[0] * (deck_l / 2 - arm_root_inset), c[1] * (deck_w / 2 - 3)];
  tip  = [c[0] * m, c[1] * m];
  rib0 = root + 0.25 * (tip - root);  // start outside the board's footprint
  bar(root, tip, arm_root_w, arm_tip_w, arm_t);
  bar(rib0, tip, rib_w, rib_w, rib_h);
}

module tube_body(c) {
  translate([c[0] * m, c[1] * m, 0]) cylinder(d = tube_od, h = tube_h);
}

module tube_cuts(c) {
  out = atan2(c[1], c[0]);  // outward direction, away from the frame centre
  translate([c[0] * m, c[1] * m, 0]) {
    translate([0, 0, -1]) cylinder(d = bore_d, h = tube_h - lip_t + 1);
    translate([0, 0, -1]) cylinder(d = boss_d, h = tube_h + 2);
    // Clamp slit on the outer side, full height
    rotate(out) translate([tube_od / 2, 0, tube_h / 2])
      cube([tube_od, slit_w, tube_h + 2], center = true);
  }
}

module frame() {
  difference() {
    union() {
      deck_body();
      for (c = corners) {
        arm(c);
        tube_body(c);
      }
    }
    deck_cuts();
    for (c = corners) tube_cuts(c);
  }
}

// ---- Leg -------------------------------------------------------------------
// Slides onto the bottom of a motor tube and lifts the frame clear of the
// battery strapped under the deck. Printed standing, foot down. The motor
// wires run down through the leg and out of the notch at the foot; turn the
// notch toward the frame centre when fitting.

module leg() {
  flare = (leg_od - tube_od) / 2;  // 45-degree step out to the socket
  difference() {
    union() {
      cylinder(d = tube_od, h = leg_h - flare);
      translate([0, 0, leg_h - flare]) cylinder(d1 = tube_od, d2 = leg_od, h = flare);
      translate([0, 0, leg_h]) cylinder(d = leg_od, h = cup_h);
    }
    // Socket for the tube
    translate([0, 0, leg_h]) cylinder(d = cup_id, h = cup_h + 1);
    // Wire passage; leaves a ledge the tube rests on
    translate([0, 0, -1]) cylinder(d = bore_d, h = leg_h + 2);
    // Wire exit notch at the foot
    translate([tube_od / 2, 0, 2.5]) cube([tube_od, 3, 5], center = true);
  }
}

// ---- Fit test --------------------------------------------------------------
// One motor tube and one leg, to check motor_fit and leg_fit before printing
// the whole frame (under 2 g of PLA).

module fit_test() {
  difference() {
    cylinder(d = tube_od, h = tube_h);
    tube_cuts([0, 0]);  // at the origin; the slit faces +X
  }
  translate([tube_od + 6, 0, 0]) leg();
}

// ---- Layouts ---------------------------------------------------------------

module plate() {
  frame();
  // Four legs in the open space between the left and right arm pairs
  for (x = [-1, 1], y = [-1, 1])
    translate([x * (leg_od / 2 + 2), y * (deck_w / 2 + leg_od / 2 + 8), 0]) leg();
}

// Preview only: ghost motors, props, board and battery to check clearances.
module assembly() {
  frame();
  for (c = corners) {
    translate([c[0] * m, c[1] * m, 0]) {
      %translate([0, 0, motor_bottom_z]) cylinder(d = motor_d, h = motor_len);
      %translate([0, 0, prop_z]) cylinder(d = prop_d, h = 0.6);
      translate([0, 0, -leg_h]) leg();
    }
  }
  %translate([0, 0, deck_t + standoff_h]) {
    translate([-board_l / 2, -board_w / 2, 0]) cube([board_l, board_w, 1.6]);
    translate([-board_l / 2 + 8, -board_w / 2 + 1, 1.6])
      cube([45, 18, board_stack_h - 1.6]);  // Nano on headers
  }
  %translate([-22, -10, -battery_t]) cube([44, 20, battery_t]);  // 1S LiPo
}

if (part == "plate") plate();
else if (part == "frame") frame();
else if (part == "leg") leg();
else if (part == "fit_test") fit_test();
else if (part == "assembly") assembly();
