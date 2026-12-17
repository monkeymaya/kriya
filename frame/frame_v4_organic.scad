// kriya micro quad frame, v4: smooth one-piece frame for the ESP32 build
//
// Same layout as v3 (76 mm props, 8520 motors, 90 mm motor spacing, the
// 13 x 30 hole perfboard on zip ties), redrawn from scratch so every part
// blends into the next:
//   - the deck and arms are one outline with rounded fillets where they meet
//   - each arm carries a rounded spine that rises from the deck to the motor
//     tube, stiffening the tall tube from the bottom
//   - the tubes taper out at the base and flare into the arm with a curved
//     fillet; their top edges are rounded
//   - zip ties and the battery strap pass through slots inside the deck edge,
//     so no fillet ever blocks them
//   - legs plug into the bottom of the motor tubes, so they never touch the
//     arms (the v2/v3 legs slid over the tube and hit the arm roots)
//
// Everything rests flat on the bed and only faces upward or vertically, so it
// prints with no supports and no overhangs apart from the motor lip.
//
// Board layout, rows counted from the nose (row 1) to the rear (row 30):
//   rows 1 and 14  free of parts: the zip ties wrap the board here
//   rows 2-12      power stage: + and GND rails, 470 uF cap, 4 AO3400 channels
//   rows 16-30     ESP32 on female headers (columns B and L), USB-C past the
//                  rear edge
//   rows 16-22     MPU-6050 on the UNDERSIDE, on foam tape, over the deck's
//                  rear window
//
// Units: mm. +X = nose, +Z = up. Pick what to render with `part`, then
// Render (F6) and Export as STL, or from the command line:
//   openscad --export-format binstl -o stl/v4/plate.stl -D 'part="plate"' frame_v4_organic.scad

/* [Output] */
part = "plate"; // [plate, frame, leg, fit_test, assembly]

/* [Propellers and motors] */
prop_d     = 76;   // propeller diameter (Tello 3044P)
prop_gap   = 14;   // gap between neighbouring prop tips
motor_d    = 8.5;  // 8520 motor can diameter
motor_len  = 20;   // 8520 motor can length
motor_fit  = 0.35; // added to the bore; raise if the motor won't go in, lower if loose
                   // (0.25 was too tight on the 3DWOX 1)
boss_d     = 7;    // hole in the top lip: clears the shaft, bearing boss and prop hub
lip_t      = 0.8;  // top lip that takes the thrust load
tube_wall  = 1.2;  // 3 perimeters at 0.4 mm
slit_w     = 0.8;  // clamp slit so the tube grips the motor
prop_hub_h = 1;    // height of the prop blades above the motor's top face (approx.)

/* [Electronics] */
board_l       = 76.2;   // 30 holes (along X)
board_w       = 33.02;  // 13 holes
board_stack_h = 17;     // MEASURE: perfboard bottom to the top of the ESP32 stack
standoff_h    = 4;      // board underside above the deck: room for solder joints and the strap
prop_clear    = 4;      // gap between the top of the electronics and the props
zip_x         = [36.83, 3.81];  // centres of rows 1 and 14
zip_w         = 4;      // zip tie width plus clearance
slot_w        = 2.2;    // zip tie and strap slot width (tie or strap thickness plus clearance)

/* [Battery and legs] */
battery_t = 7;    // MEASURE: battery thickness (300 mAh 1S is about 6-7 mm)
strap_w   = 10;   // hook-and-loop battery strap width
strap_x   = 15;   // ahead of the middle zip tie, clear of the MPU-6050
leg_fit   = 0.25; // taken off the leg peg; raise if the peg is too tight, lower if loose

/* [Frame] */
deck_t      = 1.6;  // deck plate thickness
deck_rim    = 4.5;  // deck margin around the board (the slots sit in it)
window_w    = 28;   // width of the lightening windows
arm_root    = [26, 19];  // where the arm spines start on the deck (+X +Y corner)
arm_root_w  = 9;    // arm outline width at the root
arm_tip_w   = 10;   // arm outline width at the tube
fillet_r    = 5;    // fillet between the deck and the arms
spine_root  = [16, 4, 2.4];  // spine at the root: length, width, height
spine_tip   = [6, 4.4, 9];    // spine at the tube: length, width, height
taper_h     = 14;   // tube thickens toward the base over this height
taper_add   = 1.2;  // extra tube diameter at the base
flare_r     = 3;    // curved fillet where the tube meets the arm, above the deck
round_r     = 0.8;  // rounding on the tube's top edge

$fn = 64;

// ---- Derived values --------------------------------------------------------

motor_spacing = prop_d + prop_gap;          // neighbouring motor centres
m       = motor_spacing / 2;                // motor centre offset in X and Y
bore_d  = motor_d + motor_fit;
tube_od = bore_d + 2 * tube_wall;
base_od = tube_od + taper_add;

deck_l = board_l + 2 * deck_rim;
deck_w = board_w + 2 * deck_rim;
slot_y = board_w / 2 + 1.7;                 // just outside the board's long edges

support_z       = deck_t + standoff_h;      // board underside
electronics_top = support_z + board_stack_h;
tube_h = max(motor_len + lip_t, electronics_top + prop_clear - prop_hub_h);
prop_z = tube_h + prop_hub_h;
motor_bottom_z = tube_h - lip_t - motor_len;

leg_h  = battery_t + 3;                     // how far the legs reach below the deck
peg_h  = 4;                                 // how far each leg plugs into its tube
peg_d  = bore_d - leg_fit;
wire_d = 6;                                 // wire passage through the leg

corners = [[1, 1], [1, -1], [-1, 1], [-1, -1]];

echo(str("Motor spacing ", motor_spacing, " mm (diagonal ",
         round(motor_spacing * sqrt(2)), " mm), prop tip gap ", prop_gap, " mm"));
echo(str("Tube height ", tube_h, " mm, prop plane at ", prop_z,
         " mm, electronics top at ", electronics_top, " mm, clearance ",
         prop_z - electronics_top, " mm"));
echo(str("Deck ", deck_l, " x ", deck_w, " mm; footprint ",
         round(2 * m + base_od + 2 * (flare_r + deck_t)), " mm square"));
assert(motor_bottom_z >= peg_h + 0.5, "leg peg would hit the motor");
assert(2 * m + arm_tip_w < 200, "frame too large for the 3DWOX 1 bed (210 x 200 mm)");

// ---- Helpers ---------------------------------------------------------------

module rounded_rect(l, w, r) {
  offset(r = r) offset(delta = -r) square([l, w], center = true);
}

function root(c) = [c[0] * arm_root[0], c[1] * arm_root[1]];
function tip(c)  = [c[0] * m, c[1] * m];

// Profile for rotate_extrude: a quarter-round fillet of radius r standing on
// z = 0 against a wall at radius x0.
module fillet_profile(x0, r) {
  difference() {
    translate([x0 - 0.01, 0]) square([r + 0.01, r]);
    translate([x0 + r, r]) circle(r = r);
  }
}

// ---- Frame -----------------------------------------------------------------

// Deck and arms as one outline, with fillets where the arms meet the deck
module outline() {
  offset(r = -fillet_r) offset(r = fillet_r)
    union() {
      rounded_rect(deck_l, deck_w, 4);
      for (c = corners)
        hull() {
          translate(root(c)) circle(d = arm_root_w);
          translate(tip(c)) circle(d = arm_tip_w);
        }
    }
}

module deck_holes() {
  gap = zip_w / 2 + 2;  // solid deck either side of each support bar
  windows = [[zip_x[1] + gap, zip_x[0] - gap], [-(board_l / 2 - 4), zip_x[1] - gap]];
  for (w = windows)
    translate([(w[0] + w[1]) / 2, 0]) rounded_rect(w[1] - w[0], window_w, 3);
  // zip tie and strap slots, just outside the board edges
  for (s = [1, -1]) {
    for (x = zip_x) translate([x, s * slot_y]) rounded_rect(zip_w, slot_w, 1);
    translate([strap_x, s * slot_y]) rounded_rect(strap_w + 1, slot_w, 1);
  }
  // nose marker: V notch in the front edge
  polygon([[deck_l / 2 + 1, 3], [deck_l / 2 + 1, -3], [deck_l / 2 - 3, 0]]);
}

// Deck plate with its top edges (outside and around every hole) rounded off
module deck_plate() {
  steps = [[0, 0], [deck_t - 0.6, 0.15], [deck_t - 0.3, 0.45]];
  for (i = [0 : len(steps) - 1]) {
    z0 = steps[i][0];
    z1 = i < len(steps) - 1 ? steps[i + 1][0] : deck_t;
    translate([0, 0, z0]) linear_extrude(z1 - z0)
      offset(delta = -steps[i][1]) difference() { outline(); deck_holes(); }
  }
}

// Rounded spine rising along the arm from the deck to the tube: the hull of
// two half-ellipsoids, so every surface faces up or sideways. Trimmed to the
// deck so its tail never reaches into a window or slot.
module spine(c) {
  r = root(c);
  t = tip(c);
  a = atan2(t[1] - r[1], t[0] - r[0]);
  intersection() {
    hull() {
      translate(r) rotate(a) scale(spine_root / 2 + [0, 0, spine_root[2] / 2]) sphere(1);
      translate(t) rotate(a) scale(spine_tip / 2 + [0, 0, spine_tip[2] / 2]) sphere(1);
    }
    linear_extrude(100) difference() { outline(); deck_holes(); }
  }
}

module tube_body(p) {
  translate([p[0], p[1], 0]) {
    difference() {
      union() {
        cylinder(d = tube_od, h = tube_h);
        cylinder(d1 = base_od, d2 = tube_od, h = taper_h);
      }
      // round the top outer edge
      translate([0, 0, tube_h - round_r])
        rotate_extrude()
          difference() {
            translate([tube_od / 2 - round_r, 0]) square([round_r + 1, round_r + 1]);
            translate([tube_od / 2 - round_r, 0]) circle(r = round_r);
          }
    }
    // curved fillet from the bed, so it blends into the deck and never
    // overhangs past the arm's edge
    rotate_extrude() fillet_profile(base_od / 2 - 0.2, flare_r + deck_t);
  }
}

module tube_cuts(p, out) {
  translate([p[0], p[1], 0]) {
    translate([0, 0, -1]) cylinder(d = bore_d, h = tube_h - lip_t + 1);
    translate([0, 0, -1]) cylinder(d = boss_d, h = tube_h + 2);
    // clamp slit on the outer side, full height
    rotate(out) translate([base_od / 2 + flare_r / 2, 0, tube_h / 2])
      cube([base_od + flare_r, slit_w, tube_h + 4], center = true);
  }
}

// Board supports: a bar across the board under each zip tie, with a sloped
// base, and two small posts under the rear corners.
module supports() {
  len = board_w - 3;  // stops 1.5 mm in from each edge
  for (x = zip_x)
    translate([x, 0, deck_t - 0.01])
      hull() {
        translate([-1, -len / 2, 0]) cube([2, len, standoff_h + 0.01]);
        translate([-2, -len / 2, 0]) cube([4, len, 0.01]);
      }
  for (s = [1, -1])
    translate([-(board_l / 2 - 1.5), s * (board_w / 2 - 1.2), deck_t - 0.01]) {
      cylinder(d = 2.4, h = standoff_h + 0.01);
      cylinder(d1 = 4.4, d2 = 2.4, h = 1);
    }
}

module frame() {
  difference() {
    union() {
      deck_plate();
      supports();
      for (c = corners) {
        spine(c);
        tube_body(tip(c));
      }
    }
    for (c = corners) tube_cuts(tip(c), atan2(c[1], c[0]));
  }
}

// ---- Leg -------------------------------------------------------------------
// Plugs into the bottom of a motor tube and lifts the frame clear of the
// battery strapped under the deck. Printed standing, foot down. The motor
// wires run down through the peg and out of the notch just under the frame;
// turn the notch toward the frame centre when fitting.

module leg() {
  foot = 2;  // fillet radius at the foot
  difference() {
    union() {
      cylinder(d = tube_od, h = leg_h);
      cylinder(d = tube_od + 2 * foot, h = 1);
      translate([0, 0, 1 - 0.01]) rotate_extrude() fillet_profile(tube_od / 2 - 0.2, foot);
      // peg, with a lead-in at the top
      translate([0, 0, leg_h - 0.01]) {
        cylinder(d = peg_d, h = peg_h - 0.5 + 0.01);
        translate([0, 0, peg_h - 0.5]) cylinder(d1 = peg_d, d2 = peg_d - 1, h = 0.5);
      }
    }
    // hollow shaft with 1.6 mm walls, narrowing to the wire passage in the peg
    translate([0, 0, -1]) cylinder(d = tube_od - 3.2, h = leg_h - 1 + 0.01);
    translate([0, 0, leg_h - 2]) cylinder(d1 = tube_od - 3.2, d2 = wire_d, h = (tube_od - 3.2 - wire_d) / 2);
    translate([0, 0, -1]) cylinder(d = wire_d, h = leg_h + peg_h + 2);
    // wire exit: open from just under the frame up through the peg, which
    // also lets the peg flex as it goes in
    translate([0, -1.5, leg_h - 3]) cube([tube_od, 3, peg_h + 4]);
  }
}

// ---- Fit test --------------------------------------------------------------
// One tube on a small pad and one leg, to check motor_fit and leg_fit before
// printing the whole frame (about 2 g of PLA).

module fit_test() {
  difference() {
    union() {
      linear_extrude(deck_t) circle(d = base_od + 2 * flare_r + 4);
      tube_body([0, 0]);
    }
    tube_cuts([0, 0], 0);  // the slit faces +X
  }
  translate([base_od / 2 + flare_r + 2 + tube_od / 2 + 6, 0, 0]) leg();
}

// ---- Layouts ---------------------------------------------------------------

module plate() {
  frame();
  // Four legs in the open space beside the deck, between each arm pair
  for (x = [-1, 1], y = [-1, 1])
    translate([x * 8, y * (deck_w / 2 + tube_od / 2 + 6), 0]) leg();
}

// Preview only: ghost motors, props, board, ESP32, MPU-6050 and battery.
module assembly() {
  frame();
  for (c = corners) {
    translate([c[0] * m, c[1] * m, 0]) {
      %translate([0, 0, motor_bottom_z]) cylinder(d = motor_d, h = motor_len);
      %translate([0, 0, prop_z]) cylinder(d = prop_d, h = 0.6);
      translate([0, 0, -leg_h]) rotate(atan2(-c[1], -c[0])) leg();
    }
  }
  %translate([0, 0, support_z]) {
    translate([-board_l / 2, -board_w / 2, 0]) cube([board_l, board_w, 1.6]);
    translate([-board_l / 2 - 2, -14, 1.6]) cube([52, 28, board_stack_h - 1.6]);  // ESP32 on headers
    translate([-17.5, -8, -3.5]) cube([21, 16, 3.5]);                             // MPU-6050 underneath
  }
  %translate([-22, -10, -battery_t]) cube([44, 20, battery_t]);  // 1S LiPo
}

if (part == "plate") plate();
else if (part == "frame") frame();
else if (part == "leg") leg();
else if (part == "fit_test") fit_test();
else if (part == "assembly") assembly();
