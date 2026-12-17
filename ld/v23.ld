/* Fixed addresses observed in the stock controller image and v2.3 extension. */
ENTRY(bruce_direct_usb_init)

SECTIONS {
    .series_map 0x60141000 : { KEEP(*(.series_map)) }

    .payload 0x60142000 : {
        LONG(bruce_direct_usb_send)
        LONG(bruce_direct_usb_receive)
        LONG(bruce_direct_usb_event)
        LONG(bruce_direct_ble_send)
        LONG(bruce_direct_ble_receive)
        LONG(bruce_direct_ble_report_map)
        LONG(bruce_direct_usb_init)
        LONG(bruce_direct_poll_period)
        KEEP(*(.text.bruce_direct_usb_init))
        KEEP(*(.text.bruce_direct_poll_period))
        KEEP(*(.text.bruce_direct_usb_event))
        KEEP(*(.text.bruce_direct_usb_send))
        KEEP(*(.text.bruce_direct_usb_receive))
        KEEP(*(.text.bruce_direct_ble_send))
        KEEP(*(.text.bruce_direct_ble_receive))
        KEEP(*(.text.bruce_direct_ble_report_map))
        KEEP(*(.text.stadia_xusb_encode_input))
        KEEP(*(.text.stadia_xinput_to_hid_rumble))
        KEEP(*(.text.packet_bytes))
        KEEP(*(.rodata.v23_payload))
    }

    .usb_config_0 0x60144000 : { KEEP(*(.usb_config_0)) }
    .usb_config_1 0x60145000 : { KEEP(*(.usb_config_1)) }
    .usb_config_2 0x60146000 : { KEEP(*(.usb_config_2)) }
    .tail 0x60147000 : { KEEP(*(.tail)) }
    /DISCARD/ : { *(.ARM.exidx*) *(.ARM.extab*) *(.comment) *(.ARM.attributes) }
}

ASSERT(SIZEOF(.series_map) == 0x11b, "series map length")
ASSERT(SIZEOF(.usb_config_0) == 0x3a, "configuration 0 length")
ASSERT(SIZEOF(.usb_config_1) == 0xb6, "configuration 1 length")
ASSERT(SIZEOF(.usb_config_2) == 0x109, "configuration 2 length")
ASSERT(SIZEOF(.tail) == 8, "tail marker length")
ASSERT(SIZEOF(.payload) == 0x80b, "payload extent")
