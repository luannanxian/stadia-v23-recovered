#include "stadia_xinput.h"

enum {
    STADIA_INPUT_REPORT = 3,
    STADIA_RUMBLE_REPORT = 5,
};

/*
 * Cold-boot defaults used by the v2.3 USB poll-period callback.  The byte
 * order is the same as the public v1 table; this is also the first object in
 * the v2.3 fixed-address rodata block.
 */
const StadiaReportRate stadia_report_rates[STADIA_RATE_COUNT] = {
    {4, 6, 4, 38},   // 250 Hz
    {2, 5, 2, 82},   // 500 Hz
    {1, 4, 1, 145},  // 1000 Hz
};

/*
 * Convert Stadia 8-bit unsigned stick axis (1..255, center 128) to signed
 * 16-bit XUSB axis (-32768..32767).  Clamps raw == 0 to 1 so an abnormal
 * sample cannot wrap -128 * 32768 / 127 = -33026 to +32510 on uint16_t cast.
 */
static void encode_axis(uint8_t *output, uint8_t raw, bool invert)
{
    if (raw == 0) raw = 1;

    int offset = invert ? (128 - (int)raw) : ((int)raw - 128);
    int scale = offset < 0 ? 32768 : 32767;
    int16_t val = (int16_t)((offset * scale) / 127);
    uint16_t word = (uint16_t)val;
    output[0] = (uint8_t)word;
    output[1] = (uint8_t)(word >> 8);
}

static void encode_report(const uint8_t *hid, uint8_t *xusb)
{
    enum { UP = 1, DOWN = 2, LEFT = 4, RIGHT = 8 };
    static const uint8_t dpad[8] = {
        UP, UP | RIGHT, RIGHT, DOWN | RIGHT,
        DOWN, DOWN | LEFT, LEFT, UP | LEFT,
    };
    uint8_t hat = hid[1] & 0x0f;
    uint8_t system = hid[2];
    uint8_t buttons = hid[3];

    xusb[0] = 0;
    xusb[1] = STADIA_XUSB_INPUT_SIZE;
    xusb[2] = (hat < sizeof dpad ? dpad[hat] : 0)
              | ((system & 0x60) >> 1)   // Menu and View
              | ((buttons & 0x01) << 6)  // Left stick click
              | (system & 0x80);        // Right stick click
    xusb[3] = ((buttons & 0x04) >> 2)    // Left bumper
              | (buttons & 0x02)         // Right bumper
              | ((system & 0x10) >> 2)  // Guide
              | ((buttons & 0x40) >> 2) // A
              | (buttons & 0x20)        // B
              | ((buttons & 0x10) << 2) // X
              | ((buttons & 0x08) << 4); // Y
    xusb[4] = hid[8];
    xusb[5] = hid[9];
    encode_axis(xusb + 6, hid[4], false);
    encode_axis(xusb + 8, hid[5], true);
    encode_axis(xusb + 10, hid[6], false);
    encode_axis(xusb + 12, hid[7], true);
    for (size_t i = 14; i < STADIA_XUSB_INPUT_SIZE; ++i) xusb[i] = 0;
}

bool stadia_xusb_encode_input(const uint8_t *hid, size_t size,
                              uint8_t xusb[STADIA_XUSB_INPUT_SIZE])
{
    if (size < STADIA_HID_INPUT_MIN_SIZE || hid[0] != STADIA_INPUT_REPORT) return false;
    encode_report(hid, xusb);
    return true;
}

bool stadia_xinput_to_hid_rumble(const uint8_t *xusb, size_t size,
                                 uint8_t hid[STADIA_HID_RUMBLE_SIZE])
{
    if (size != 8 || xusb[0] != 0 || xusb[1] != 8) return false;

    hid[0] = STADIA_RUMBLE_REPORT;
    // Repeating each byte multiplies the amplitude by 257.
    hid[1] = hid[2] = xusb[3];
    hid[3] = hid[4] = xusb[4];
    return true;
}
