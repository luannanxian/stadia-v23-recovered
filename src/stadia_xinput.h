#ifndef STADIA_XINPUT_H
#define STADIA_XINPUT_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

/*
 * Public-facing half of the Stadia input path in the v2.3 extension draft.
 *
 * The APK/controller-facing report layout and the 3-rate/3-mode helpers from
 * the experimental v1 work are deliberately not present here: the v2.3 image
 * has no references to them.  Only the two conversions that actually exist in
 * the v2.3 fixed-address region are declared.
 */

enum {
    STADIA_HID_INPUT_MIN_SIZE = 10,
    STADIA_HID_RUMBLE_SIZE = 5,
    STADIA_XUSB_INPUT_SIZE = 20,
    STADIA_RATE_COUNT = 3,
};

typedef struct {
    uint8_t period_ms;
    uint8_t high_speed_interval;
    uint8_t full_speed_interval;
    uint8_t feedback_intensity;
} StadiaReportRate;

extern const StadiaReportRate stadia_report_rates[STADIA_RATE_COUNT];

bool stadia_xusb_encode_input(const uint8_t *hid, size_t size,
                              uint8_t xusb[STADIA_XUSB_INPUT_SIZE]);
bool stadia_xinput_to_hid_rumble(const uint8_t *xusb, size_t size,
                                 uint8_t hid[STADIA_HID_RUMBLE_SIZE]);

#endif
