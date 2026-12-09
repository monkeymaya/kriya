// Flight controller configuration: pins, rates and tuning constants.
#pragma once

#include <Arduino.h>

// ---- Pins (see the pin map in the design doc) ----------------------------
// Motors are not driven in M0, but these pins are held LOW from the first
// line of setup() so a MOSFET stage can never switch on by accident.
#define PIN_MOTOR_FL 3
#define PIN_MOTOR_FR 9
#define PIN_MOTOR_RR 10  // also SPI SS: must stay an OUTPUT for SPI master mode
#define PIN_MOTOR_RL 6

#define PIN_RADIO_CE  7
#define PIN_RADIO_CSN 8
#define PIN_LED       4   // status LED through 470 ohm

// ---- Loop -----------------------------------------------------------------
#define LOOP_HZ 250
#define LOOP_US (1000000UL / LOOP_HZ)

// ---- IMU (MPU-6050) -------------------------------------------------------
#define IMU_ADDR        0x68     // 0x69 if AD0 is pulled high
#define IMU_I2C_HZ      400000UL
#define IMU_GYRO_LSB    65.5f    // counts per deg/s at +-500 deg/s
#define IMU_ACCEL_LSB   4096.0f  // counts per g at +-8 g
#define IMU_CAL_SAMPLES 500
#define IMU_CAL_MAX_SPREAD 200   // gyro counts (~3 deg/s); more means the board moved

// Board-to-body axis mapping. Body frame is NED: x = nose, y = right, z = down.
// Roll + = right side down, pitch + = nose up, yaw + = nose right.
// Default: GY-521 flat, components up, its printed X arrow pointing at the nose
// (board X = forward, Y = left, Z = up). Edit these if the board is mounted
// another way; check with the 'a' and 'g' debug views.
#define IMU_MAP_X(x, y, z) ( (x))
#define IMU_MAP_Y(x, y, z) (-(y))
#define IMU_MAP_Z(x, y, z) (-(z))

// ---- Attitude filter --------------------------------------------------------
#define ATT_ALPHA      0.98f  // gyro weight; raise toward 0.995 if vibration shakes the angle
#define ATT_ACCEL_MIN_G 0.8f  // only trust the accelerometer when |a| is near 1 g
#define ATT_ACCEL_MAX_G 1.2f

// ---- Radio -----------------------------------------------------------------
#define RADIO_LINK_TIMEOUT_MS 250  // failsafe threshold from the design doc

// ---- Battery -----------------------------------------------------------------
// Nominal 1.1 V bandgap. Calibrate: measure the 5V pin with a multimeter and
// set this to 1100 * (meter mV) / (reported mV).
#define BANDGAP_MV 1100UL
#define BATTERY_PERIOD_MS 100  // 10 Hz

// ---- Debug ---------------------------------------------------------------------
#define DEBUG_BAUD      115200
#define DEBUG_PERIOD_MS 50     // 20 Hz plot output
