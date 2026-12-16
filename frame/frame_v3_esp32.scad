// kriya micro quad frame, v3: ESP32 build
//
// The v2 frame (76 mm props, 8520 motors, 90 mm motor spacing) with a deck
// for the mainboard: perfboard cut to 13 x 30 holes (33 x 76 mm), held down
// by two zip ties.
//
// Board layout, rows counted from the nose (row 1) to the rear (row 30):
//   rows 1 and 14  free of parts: the zip ties wrap the board here
//   rows 2-12      power stage: + and GND rails, 470 uF cap, 4 AO3400 channels
//   rows 16-30     ESP32 on female headers (columns B and L), USB-C past the
//                  rear edge
//   rows 16-22     MPU-6050 on the UNDERSIDE, on foam tape, over the deck's
//                  rear window (open space below it)
//
// Everything else (motor tubes, arms, legs, parts, render commands) comes from
// frame_v2.scad. Values set here override the v2 defaults.

include <frame_v2.scad>

// Overrides take effect where frame_v2.scad first defines each variable, so
// use plain numbers here (2.54 mm hole pitch).
board_l       = 76.2;   // 30 holes (along X)
board_w       = 33.02;  // 13 holes
board_mount   = "zipties";
zip_x         = [36.83, 3.81];  // centres of rows 1 and 14
standoff_h    = 4;   // room under the board for solder joints and the strap
board_stack_h = 17;  // MEASURE: perfboard + female headers + ESP32 + module
strap_x       = 15;  // battery strap ahead of the middle zip tie, clear of
                     // the MPU-6050 on the board's underside (rows 16-22)
arm_root_inset = 16; // keep the arm roots clear of the front zip tie
