#include "stadia_xinput.h"
#include "series_report_map.h"

enum {
    USB_DEVICE_DESCRIPTOR = 0x0b,
    USB_CONFIGURATION_DESCRIPTOR = 0x0c,
    USB_HID_REPORT_DESCRIPTOR = 0x0f,
    USB_BOS_DESCRIPTOR = 0x11,
    USB_VENDOR_DESCRIPTOR = 0x13,
    USB_INVALID_REQUEST = 1,
    USB_BUSY = 2,
    USB_INVALID_HANDLE = 3,
    USB_GAMEPAD_ENDPOINT = 3,
    USB_CONFIG_SIZE = 49,
    USB_IN_INTERVAL = 41,
    USB_OUT_INTERVAL = 48,
    SERIES_INPUT_ID = 1,
    SERIES_INPUT_SIZE = 16,
    SERIES_OUTPUT_SIZE = 8,
    STATE_MAGIC = 0x53544441u,
    STATE_RATE_INDEX_ADDRESS = 2,
};

typedef struct {
    const uint8_t *data;
    uint32_t size;
} ByteSpan;

typedef const uint8_t *(*ReportGetter)(const void *, uint32_t *);

typedef struct {
    const ReportGetter *methods;
    uint8_t bytes[1 + SERIES_INPUT_SIZE];
} BlePacket;

typedef struct {
    uint8_t xusb[20];
    uint8_t reserved1[0x0c];
    BlePacket ble;
    uint8_t usb_config[0x120];
    uint8_t rate_index;
    uint8_t reserved2[3];
    uint32_t magic;
} RecoveryState;

_Static_assert(sizeof(RecoveryState) == 0x160, "active state size");

#define STATE ((RecoveryState *)0x2002a860u)
#define USB_HANDLE (*(void **)0x2002a840u)
#define STATE_START ((volatile uint8_t *)0x2002a840u)

static uint32_t (*const init_usb)(uint32_t, void *, void **) =
    (uint32_t (*)(uint32_t, void *, void **))0x600550e5;
static uint32_t (*const set_poll_period)(void *, uint32_t) =
    (uint32_t (*)(void *, uint32_t))0x60076439;
static void (*const copy_bytes)(void *, const void *, uint32_t) =
    (void (*)(void *, const void *, uint32_t))0x0000b573;
static uint32_t (*const usb_send)(void *, uint32_t, const uint8_t *, uint32_t) =
    (uint32_t (*)(void *, uint32_t, const uint8_t *, uint32_t))0x600d0e17;
static uint32_t (*const usb_device_event)(void *, uint32_t, void *) =
    (uint32_t (*)(void *, uint32_t, void *))0x60060d55;
static void (*const usb_rumble)(const uint8_t *, uint32_t) =
    (void (*)(const uint8_t *, uint32_t))0x60058b65;
static uint32_t (*const ble_send)(void *, const void *) =
    (uint32_t (*)(void *, const void *))0x60081551;
static void (*const rumble_payload)(const uint8_t *, uint32_t) =
    (void (*)(const uint8_t *, uint32_t))0x60058aa9;
static uint32_t (*const set_gatt_value)(void *, const ByteSpan *) =
    (uint32_t (*)(void *, const ByteSpan *))0x600df4c5;

static const uint8_t usb_device[] = {
    0x12, 0x01, 0x01, 0x02, 0x00, 0x00, 0x00, 0x40, 0x5e, 0x04, 0xb2, 0x02,
    0x15, 0x01, 0x01, 0x02, 0x03, 0x01,
};
_Static_assert(sizeof usb_device == 18, "device descriptor length");

static const uint8_t bos_descriptor[] = {
    0x05, 0x0f, 0x21, 0x00, 0x01, 0x1c, 0x10, 0x05, 0x00, 0xdf, 0x60, 0xdd,
    0xd8, 0x89, 0x45, 0xc7, 0x4c, 0x9c, 0xd2, 0x65, 0x9d, 0x9e, 0x64, 0x8a,
    0x9f, 0x00, 0x00, 0x03, 0x06, 0x4a, 0x00, 0x02, 0x00,
};
_Static_assert(sizeof bos_descriptor == 33, "BOS descriptor length");

static const uint8_t usb_configuration_0[] __attribute__((section(".usb_config_0"), used)) = {
    0x09, 0x02, 0x3a, 0x00, 0x02, 0x01, 0x00, 0x80, 0xfa, 0x09, 0x04, 0x00,
    0x00, 0x02, 0xff, 0x5d, 0x01, 0x00, 0x11, 0x21, 0x00, 0x01, 0x01, 0x25,
    0x83, 0x14, 0x00, 0x00, 0x00, 0x00, 0x13, 0x03, 0x08, 0x00, 0x00, 0x07,
    0x05, 0x83, 0x03, 0x20, 0x00, 0x04, 0x07, 0x05, 0x03, 0x03, 0x20, 0x00,
    0x06, 0x09, 0x04, 0x01, 0x00, 0x00, 0xff, 0x00, 0x00, 0x00,
};
_Static_assert(sizeof usb_configuration_0 == 0x3a, "configuration 0 length");

static const uint8_t usb_configuration_1[] __attribute__((section(".usb_config_1"), used)) = {
    0x09, 0x02, 0xb6, 0x00, 0x04, 0x01, 0x00, 0x80, 0xfa, 0x09, 0x04, 0x00,
    0x00, 0x02, 0xff, 0x5d, 0x01, 0x00, 0x11, 0x21, 0x00, 0x01, 0x01, 0x25,
    0x83, 0x14, 0x00, 0x00, 0x00, 0x00, 0x13, 0x03, 0x08, 0x00, 0x00, 0x07,
    0x05, 0x83, 0x03, 0x20, 0x00, 0x04, 0x07, 0x05, 0x03, 0x03, 0x20, 0x00,
    0x06, 0x09, 0x04, 0x01, 0x00, 0x00, 0xff, 0x00, 0x00, 0x00, 0x08, 0x0b,
    0x02, 0x02, 0x01, 0x00, 0x00, 0x00, 0x09, 0x04, 0x02, 0x00, 0x01, 0x01,
    0x01, 0x00, 0x00, 0x09, 0x24, 0x01, 0x00, 0x01, 0x2b, 0x00, 0x01, 0x03,
    0x0c, 0x24, 0x02, 0x01, 0x01, 0x01, 0x00, 0x02, 0x00, 0x00, 0x00, 0x00,
    0x0d, 0x24, 0x06, 0x02, 0x01, 0x02, 0x03, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x09, 0x24, 0x03, 0x03, 0x02, 0x03, 0x00, 0x02, 0x00, 0x07, 0x05,
    0x04, 0x03, 0x40, 0x00, 0x08, 0x09, 0x04, 0x03, 0x00, 0x00, 0x01, 0x02,
    0x00, 0x00, 0x09, 0x04, 0x03, 0x01, 0x02, 0x01, 0x02, 0x00, 0x00, 0x07,
    0x24, 0x01, 0x01, 0x00, 0x01, 0x00, 0x0b, 0x24, 0x02, 0x01, 0x02, 0x02,
    0x10, 0x01, 0x80, 0xbb, 0x00, 0x07, 0x05, 0x05, 0x05, 0x00, 0x02, 0x04,
    0x07, 0x25, 0x01, 0x00, 0x00, 0x00, 0x00, 0x07, 0x05, 0x85, 0x11, 0x04,
    0x00, 0x0d,
};
_Static_assert(sizeof usb_configuration_1 == 0xb6, "configuration 1 length");

static const uint8_t usb_configuration_2[] __attribute__((section(".usb_config_2"), used)) = {
    0x09, 0x02, 0x09, 0x01, 0x05, 0x01, 0x00, 0x80, 0xfa, 0x09, 0x04, 0x00,
    0x00, 0x02, 0xff, 0x5d, 0x01, 0x00, 0x11, 0x21, 0x00, 0x01, 0x01, 0x25,
    0x83, 0x14, 0x00, 0x00, 0x00, 0x00, 0x13, 0x03, 0x08, 0x00, 0x00, 0x07,
    0x05, 0x83, 0x03, 0x20, 0x00, 0x04, 0x07, 0x05, 0x03, 0x03, 0x20, 0x00,
    0x06, 0x09, 0x04, 0x01, 0x00, 0x00, 0xff, 0x00, 0x00, 0x00, 0x08, 0x0b,
    0x02, 0x03, 0x01, 0x00, 0x00, 0x00, 0x09, 0x04, 0x02, 0x00, 0x01, 0x01,
    0x01, 0x00, 0x00, 0x0a, 0x24, 0x01, 0x00, 0x01, 0x4c, 0x00, 0x02, 0x03,
    0x04, 0x0c, 0x24, 0x02, 0x01, 0x01, 0x01, 0x00, 0x02, 0x00, 0x00, 0x00,
    0x00, 0x0d, 0x24, 0x06, 0x02, 0x01, 0x02, 0x03, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00, 0x09, 0x24, 0x03, 0x03, 0x02, 0x03, 0x00, 0x02, 0x00, 0x0c,
    0x24, 0x02, 0x04, 0x01, 0x02, 0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x0b,
    0x24, 0x06, 0x05, 0x04, 0x02, 0x00, 0x02, 0x00, 0x00, 0x00, 0x09, 0x24,
    0x03, 0x06, 0x01, 0x01, 0x00, 0x05, 0x00, 0x07, 0x05, 0x04, 0x03, 0x40,
    0x00, 0x08, 0x09, 0x04, 0x03, 0x00, 0x00, 0x01, 0x02, 0x00, 0x00, 0x09,
    0x04, 0x03, 0x01, 0x02, 0x01, 0x02, 0x00, 0x00, 0x07, 0x24, 0x01, 0x01,
    0x00, 0x01, 0x00, 0x0b, 0x24, 0x02, 0x01, 0x02, 0x02, 0x10, 0x01, 0x80,
    0xbb, 0x00, 0x07, 0x05, 0x05, 0x05, 0x00, 0x02, 0x04, 0x07, 0x25, 0x01,
    0x00, 0x00, 0x00, 0x00, 0x07, 0x05, 0x85, 0x11, 0x04, 0x00, 0x0d, 0x09,
    0x04, 0x04, 0x00, 0x00, 0x01, 0x02, 0x00, 0x00, 0x09, 0x04, 0x04, 0x01,
    0x01, 0x01, 0x02, 0x00, 0x00, 0x07, 0x24, 0x01, 0x06, 0x00, 0x01, 0x00,
    0x0b, 0x24, 0x02, 0x01, 0x01, 0x02, 0x10, 0x01, 0x80, 0xbb, 0x00, 0x07,
    0x05, 0x86, 0x05, 0x00, 0x02, 0x04, 0x07, 0x25, 0x01, 0x00, 0x00, 0x00,
    0x00,
};
_Static_assert(sizeof usb_configuration_2 == 0x109, "configuration 2 length");

static const uint8_t usb_configuration_fallback[] = {
    0x09, 0x02, 0x31, 0x00, 0x01, 0x01, 0x00, 0x80, 0xfa, 0x09, 0x04, 0x00,
    0x00, 0x02, 0xff, 0x5d, 0x01, 0x00, 0x11, 0x21, 0x00, 0x01, 0x01, 0x25,
    0x83, 0x14, 0x00, 0x00, 0x00, 0x00, 0x13, 0x03, 0x08, 0x00, 0x00, 0x07,
    0x05, 0x83, 0x03, 0x20, 0x00, 0x06, 0x07, 0x05, 0x03, 0x03, 0x20, 0x00,
    0x06,
};
_Static_assert(sizeof usb_configuration_fallback == 0x31, "fallback length");

static const uint8_t msos_descriptor[] = {
    0x0a, 0x00, 0x00, 0x00, 0x00, 0x00, 0x03, 0x06, 0x4a, 0x00, 0x08, 0x00,
    0x01, 0x00, 0x00, 0x00, 0x40, 0x00, 0x08, 0x00, 0x02, 0x00, 0x00, 0x00,
    0x1c, 0x00, 0x14, 0x00, 0x03, 0x00, 0x58, 0x55, 0x53, 0x42, 0x31, 0x30,
    0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x08, 0x00,
    0x02, 0x00, 0x01, 0x00, 0x1c, 0x00, 0x14, 0x00, 0x03, 0x00, 0x57, 0x49,
    0x4e, 0x55, 0x53, 0x42, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
    0x00, 0x00,
};
_Static_assert(sizeof msos_descriptor == 0x4a, "MS OS descriptor length");

static const uint32_t tail_marker[] __attribute__((section(".tail"), used)) = {0x00010001u, 0x00000001u};
_Static_assert(sizeof tail_marker == 8, "tail marker length");

static const ByteSpan configuration_spans[3] = {
    {usb_configuration_0, sizeof usb_configuration_0},
    {usb_configuration_1, sizeof usb_configuration_1},
    {usb_configuration_2, sizeof usb_configuration_2},
};

static const uint8_t *packet_bytes(const void *object, uint32_t *size)
{
    *size = sizeof ((const BlePacket *)object)->bytes;
    return ((const BlePacket *)object)->bytes;
}
static const ReportGetter packet_methods[] = {packet_bytes};

/* Freestanding zero-fill shims for -nostdlib builds under GCC/Clang/Zig. */
void __aeabi_memclr(void *dst, size_t n)
{
    volatile uint8_t *p = (volatile uint8_t *)dst;
    while (n--) *p++ = 0;
}

void __aeabi_memclr4(void *dst, size_t n)
{
    __aeabi_memclr(dst, n);
}

void __aeabi_memclr8(void *dst, size_t n)
{
    __aeabi_memclr(dst, n);
}

void *memset(void *dst, int c, size_t n)
{
    volatile uint8_t *p = (volatile uint8_t *)dst;
    while (n--) *p++ = (uint8_t)c;
    return dst;
}

static void clear_state(void)
{
    volatile uint8_t *cursor = STATE_START;
    const volatile uint8_t *const end = STATE_START + 0x180;
    while (cursor < end) *cursor++ = 0;
}

static inline __attribute__((always_inline)) void ensure_state(void)
{
    if (STATE->magic != STATE_MAGIC) {
        clear_state();
        STATE->magic = STATE_MAGIC;
        STATE->rate_index = STATE_RATE_INDEX_ADDRESS;
    }
}

uint32_t bruce_direct_usb_init(uint32_t controller, void *config, void **handle)
{
    clear_state();
    ensure_state();
    STATE->rate_index = STATE_RATE_INDEX_ADDRESS;
    return init_usb(controller, config, handle);
}

uint32_t bruce_direct_poll_period(uint8_t *task, uint32_t period)
{
    const uint8_t *target = *(const uint8_t **)(task + 0x240);
    ensure_state();
    if (target == (const uint8_t *)0x20003064 && *(const uint32_t *)(target + 8) == 0) {
        period = stadia_report_rates[STATE->rate_index].period_ms;
        uint32_t status = set_poll_period(task, period);
        if (status == 0) *(uint32_t *)(task + 0x6c) = period - 1;
        return status;
    }
    return set_poll_period(task, period);
}

uint32_t bruce_direct_usb_event(void *handle, uint32_t event, void *param)
{
    switch (event) {
    case USB_DEVICE_DESCRIPTOR:
        if (!param) return USB_INVALID_REQUEST;
        *(ByteSpan *)param = (ByteSpan){usb_device, sizeof usb_device};
        return 0;

    case USB_CONFIGURATION_DESCRIPTOR: {
        ensure_state();
        if (!param) return USB_INVALID_REQUEST;
        uint32_t index;
        if (*(const uint8_t *)0x2000a804u == 0) {
            index = 0;
        } else {
            index = *(const uint8_t *)0x2000a805u == 0 ? 1 : 2;
        }
        ByteSpan config = configuration_spans[index];
        if (config.data[0] != 9 || config.data[1] != 2 ||
            *(const uint16_t *)(config.data + 2) != config.size) {
            config.data = usb_configuration_fallback;
            config.size = sizeof usb_configuration_fallback;
        }
        copy_bytes(STATE->usb_config, config.data, config.size);
        *(ByteSpan *)param = (ByteSpan){STATE->usb_config, config.size};
        return 0;
    }

    case USB_HID_REPORT_DESCRIPTOR:
        return USB_INVALID_REQUEST;

    case USB_BOS_DESCRIPTOR:
        if (!param) return usb_device_event(handle, USB_BOS_DESCRIPTOR, param);
        *(ByteSpan *)param = (ByteSpan){bos_descriptor, sizeof bos_descriptor};
        return 0;

    case USB_VENDOR_DESCRIPTOR: {
        uint8_t *setup = param ? *(uint8_t **)param : NULL;
        if (!param || !setup || setup[0] != 0xc0 || setup[1] != 2 ||
            setup[4] != 7 || setup[5] != 0) {
            return usb_device_event(handle, USB_VENDOR_DESCRIPTOR, param);
        }
        uint32_t length = *(const uint16_t *)(setup + 6);
        if (length == 0 || length > 0x4a) length = 0x4a;
        *(ByteSpan *)((uint8_t *)param + 4) = (ByteSpan){msos_descriptor, length};
        return 0;
    }

    default:
        return usb_device_event(handle, event, param);
    }
}

uint32_t bruce_direct_usb_send(void *handle, uint32_t endpoint, const uint8_t *data, uint32_t size)
{
    if (handle != NULL && endpoint == USB_GAMEPAD_ENDPOINT) {
        USB_HANDLE = handle;
    } else if (endpoint != USB_GAMEPAD_ENDPOINT) {
        return usb_send(handle, endpoint, data, size);
    }
    if (!handle) return USB_INVALID_HANDLE;
    if (!data || size < STADIA_HID_INPUT_MIN_SIZE || data[0] != 3) return USB_INVALID_REQUEST;
    ensure_state();
    if (((const volatile uint8_t *)handle)[0x11]) return USB_BUSY;

    stadia_xusb_encode_input(data, size, STATE->xusb);
    return usb_send(handle, USB_GAMEPAD_ENDPOINT, STATE->xusb, STADIA_XUSB_INPUT_SIZE);
}

void bruce_direct_usb_receive(const uint8_t *data, uint32_t size)
{
    if (!data) return;
    if (size >= 3 && data[0] == 1 && data[1] == 3) {
        if (USB_HANDLE && !((const volatile uint8_t *)USB_HANDLE)[0x11]) {
            uint8_t response[3] = {1, 3, data[2]};
            usb_send(USB_HANDLE, USB_GAMEPAD_ENDPOINT, response, sizeof response);
        }
        return;
    }

    uint8_t report[STADIA_HID_RUMBLE_SIZE];
    if (stadia_xinput_to_hid_rumble(data, size, report)) usb_rumble(report, sizeof report);
}

static void write_word(uint8_t *dest, uint16_t value)
{
    dest[0] = (uint8_t)value;
    dest[1] = (uint8_t)(value >> 8);
}

uint32_t bruce_direct_ble_send(void *context, const void *report)
{
    uint32_t size;
    const ReportGetter *methods = *(const ReportGetter *const *)report;
    const uint8_t *hid = methods[0](report, &size);
    if (!hid || size < STADIA_HID_INPUT_MIN_SIZE || hid[0] != 3) return 0x0d;

    ensure_state();
    BlePacket *packet = &STATE->ble;
    packet->methods = packet_methods;
    packet->bytes[0] = SERIES_INPUT_ID;
    uint8_t *data = packet->bytes + 1;

    for (size_t i = 0; i < 4; ++i) {
        uint8_t raw = hid[4 + i];
        if (raw == 0) raw = 1;
        int axis = (int)raw - 128;
        write_word(data + 2 * i, (uint16_t)(32768 + axis * 258));
    }
    write_word(data + 8, (uint16_t)(4 * hid[8] + (hid[8] >> 6)));
    write_word(data + 10, (uint16_t)(4 * hid[9] + (hid[9] >> 6)));

    uint8_t hat = hid[1] & 0x0f;
    data[12] = hat < 8 ? hat + 1 : 0;
    const uint8_t sys = hid[2];
    const uint8_t keys = hid[3];
    data[13] = ((keys & 0x40) >> 6) | ((keys & 0x20) >> 4)
             | ((keys & 0x10) >> 1) | ((keys & 0x08) << 1)
             | ((keys & 0x04) << 4) | ((keys & 0x02) << 6);
    data[14] = (sys & 0x10) | ((sys & 0x20) >> 2)
             | ((sys & 0x40) >> 4) | ((sys & 0x80) >> 1)
             | ((keys & 0x01) << 5);
    data[15] = sys & 0x01;
    return ble_send(context, packet);
}

uint32_t bruce_direct_ble_receive(void *context, const ByteSpan *report)
{
    (void)context;
    if (!report || report->size != SERIES_OUTPUT_SIZE || !report->data) return 0;

    const uint8_t *data = report->data;
    uint16_t output[2] = {0, 0};
    if (data[5] != 0) {
        for (size_t i = 0; i < 2; ++i) {
            uint8_t magnitude = data[3 + i];
            if (!(data[0] & (2u >> i))) magnitude = 0;
            if (magnitude > 100) magnitude = 100;
            output[i] = (uint16_t)(magnitude * 65535u / 100u);
        }
    }
    rumble_payload((const uint8_t *)output, sizeof output);
    return 0;
}

uint32_t bruce_direct_ble_report_map(void)
{
    ByteSpan map = {series_report_map, sizeof series_report_map};
    return set_gatt_value((void *)0x200038f8, &map);
}
