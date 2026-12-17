/* Pure-C build linker script for the Stadia controller extension.
 * Keeps fixed VMA placement for the descriptor/config slots while allowing
 * .payload to grow freely up to 8 KB (0x60142000..0x60144000).
 */
ENTRY(bruce_direct_usb_init)

SECTIONS {
    .series_map 0x60141000 : {
        KEEP(*(.series_map))
    }

    .payload 0x60142000 : {
        /* 8-entry jump/entry table compatible with the v2.3 extension layout (Thumb odd addresses). */
        LONG(bruce_direct_usb_send | 1)
        LONG(bruce_direct_usb_receive | 1)
        LONG(bruce_direct_usb_event | 1)
        LONG(bruce_direct_ble_send | 1)
        LONG(bruce_direct_ble_receive | 1)
        LONG(bruce_direct_ble_report_map | 1)
        LONG(bruce_direct_usb_init | 1)
        LONG(bruce_direct_poll_period | 1)

        KEEP(*(.text.bruce_direct_usb_init))
        KEEP(*(.text.bruce_direct_poll_period))
        KEEP(*(.text.bruce_direct_usb_event))
        KEEP(*(.text.bruce_direct_usb_send))
        KEEP(*(.text.bruce_direct_usb_receive))
        KEEP(*(.text.bruce_direct_ble_send))
        KEEP(*(.text.bruce_direct_ble_receive))
        KEEP(*(.text.bruce_direct_ble_report_map))
        *(.text*)
        *(.rodata*)
    }

    .usb_config_0 0x60144000 : { KEEP(*(.usb_config_0)) }
    .usb_config_1 0x60145000 : { KEEP(*(.usb_config_1)) }
    .usb_config_2 0x60146000 : { KEEP(*(.usb_config_2)) }
    .tail         0x60147000 : { KEEP(*(.tail)) }

    .data 0x2002a9c0 : { *(.data*) }
    .bss  (NOLOAD)   : { *(.bss*) *(COMMON) }

    /DISCARD/ : { *(.ARM.exidx*) *(.ARM.extab*) *(.comment) *(.ARM.attributes) }
}

ASSERT(SIZEOF(.series_map)   == 0x11b,  "series map length")
ASSERT(SIZEOF(.payload)      <= 0x2000, "payload exceeds 8KB budget (overlaps .usb_config_0)")
ASSERT(SIZEOF(.usb_config_0) == 0x3a,   "configuration 0 length")
ASSERT(SIZEOF(.usb_config_1) == 0xb6,   "configuration 1 length")
ASSERT(SIZEOF(.usb_config_2) == 0x109,  "configuration 2 length")
ASSERT(SIZEOF(.tail)         == 8,      "tail marker length")
ASSERT(SIZEOF(.data) == 0 && SIZEOF(.bss) == 0, "do not use C globals; put mutable state in RecoveryState")
