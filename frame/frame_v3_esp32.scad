// kriya micro quad frame, v3: ESP32 build
//
// The v2 frame (76 mm props, 8520 motors, 90 mm motor spacing) with a deck
// for a 5 x 7 cm perfboard "mainboard":
//   - ELEGOO ESP32 (30-pin, 51.7 x 29 mm) plugged into female headers, with
//     its USB-C port toward the rear edge for the tether
//   - MPU-6050 (GY-521) under the ESP32, between the header rows, so the IMU
//     sits at the frame centre
//   - four AO3400 channels (SOT-23 adapters), diodes, resistors, 470 uF cap
//     and the 3.3 V regulator along the free side and end of the board
//
// Everything else (motor tubes, arms, legs, parts, render commands) comes from
// frame_v2.scad. Values set here override the v2 defaults.

include <frame_v2.scad>

board_l       = 70;  // perfboard length (along X)
board_w       = 50;  // perfboard width
hole_dx       = 65;  // MEASURE: corner mounting holes, centre to centre along X
hole_dy       = 45;  // MEASURE: corner mounting holes, centre to centre along Y
board_stack_h = 17;  // MEASURE: perfboard + female headers + ESP32 + module
