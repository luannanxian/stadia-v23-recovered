/* Exact v2.3 extension payload in instruction-level Thumb source form.
 * Thumb instruction words are written with .inst so the relative and absolute
 * call targets and the switch table remain byte-identical at their fixed VMA.
 * This is a binary-level rebuild, not the upstream source. */
.syntax unified
.thumb

.section .text.bruce_direct_usb_init,"ax",%progbits
.global bruce_direct_usb_init
.thumb_func
.type bruce_direct_usb_init,%function
bruce_direct_usb_init:
    .inst.n 0xb5f0  /* 60142020: push    {r4, r5, r6, r7, lr} */
    .inst.w 0xf64a14c0  /* 60142022: movw    r4, #0xa9c0 */
    .inst.w 0xf64a0340  /* 60142026: movw    r3, #0xa840 */
    .inst.w 0xf2c20402  /* 6014202a: movt    r4, #0x2002 */
    .inst.w 0xf2c20302  /* 6014202e: movt    r3, #0x2002 */
    .inst.w 0xf2444c41  /* 60142032: movw    ip, #0x4441 */
    .inst.w 0xf64a0e60  /* 60142036: movw    lr, #0xa860 */
    .inst.n 0x42a3  /* 6014203a: cmp     r3, r4 */
    .inst.w 0xf2c53c54  /* 6014203c: movt    ip, #0x5354 */
    .inst.w 0xf2c20e02  /* 60142040: movt    lr, #0x2002 */
    .inst.n 0xd215  /* 60142044: bhs     #0x60142072 */
    .inst.n 0x1ae4  /* 60142046: subs    r4, r4, r3 */
    .inst.n 0x2500  /* 60142048: movs    r5, #0 */
    .inst.n 0x4626  /* 6014204a: mov     r6, r4 */
    .inst.n 0x461f  /* 6014204c: mov     r7, r3 */
    .inst.n 0xbf00  /* 6014204e: nop      */
    .inst.n 0x3e01  /* 60142050: subs    r6, #1 */
    .inst.w 0xf8075b01  /* 60142052: strb    r5, [r7], #1 */
    .inst.n 0xd1fb  /* 60142056: bne     #0x60142050 */
    .inst.w 0xf8de515c  /* 60142058: ldr.w   r5, [lr, #0x15c] */
    .inst.n 0x4565  /* 6014205c: cmp     r5, ip */
    .inst.n 0xd011  /* 6014205e: beq     #0x60142084 */
    .inst.n 0x2500  /* 60142060: movs    r5, #0 */
    .inst.n 0xbf00  /* 60142062: nop      */
    .inst.n 0xbf00  /* 60142064: nop      */
    .inst.n 0xbf00  /* 60142066: nop      */
    .inst.n 0x3c01  /* 60142068: subs    r4, #1 */
    .inst.w 0xf8035b01  /* 6014206a: strb    r5, [r3], #1 */
    .inst.n 0xd1fb  /* 6014206e: bne     #0x60142068 */
    .inst.n 0xe003  /* 60142070: b       #0x6014207a */
    .inst.w 0xf8de315c  /* 60142072: ldr.w   r3, [lr, #0x15c] */
    .inst.n 0x4563  /* 60142076: cmp     r3, ip */
    .inst.n 0xd004  /* 60142078: beq     #0x60142084 */
    .inst.w 0xf8cec15c  /* 6014207a: str.w   ip, [lr, #0x15c] */
    .inst.n 0x2302  /* 6014207e: movs    r3, #2 */
    .inst.w 0xf88e3158  /* 60142080: strb.w  r3, [lr, #0x158] */
    .inst.w 0xf24503e5  /* 60142084: movw    r3, #0x50e5 */
    .inst.n 0x2702  /* 60142088: movs    r7, #2 */
    .inst.w 0xf2c60305  /* 6014208a: movt    r3, #0x6005 */
    .inst.w 0xf88e7158  /* 6014208e: strb.w  r7, [lr, #0x158] */
    .inst.w 0xe8bd40f0  /* 60142092: pop.w   {r4, r5, r6, r7, lr} */
    .inst.n 0x4718  /* 60142096: bx      r3 */
.size bruce_direct_usb_init, .-bruce_direct_usb_init

.section .text.bruce_direct_poll_period,"ax",%progbits
.global bruce_direct_poll_period
.thumb_func
.type bruce_direct_poll_period,%function
bruce_direct_poll_period:
    .inst.n 0xb5b0  /* 60142098: push    {r4, r5, r7, lr} */
    .inst.w 0xf64a0c60  /* 6014209a: movw    ip, #0xa860 */
    .inst.w 0xf2444e41  /* 6014209e: movw    lr, #0x4441 */
    .inst.w 0xf2c20c02  /* 601420a2: movt    ip, #0x2002 */
    .inst.w 0xf2c53e54  /* 601420a6: movt    lr, #0x5354 */
    .inst.n 0x4604  /* 601420aa: mov     r4, r0 */
    .inst.w 0xf8d00240  /* 601420ac: ldr.w   r0, [r0, #0x240] */
    .inst.w 0xf8dc215c  /* 601420b0: ldr.w   r2, [ip, #0x15c] */
    .inst.n 0x4572  /* 601420b4: cmp     r2, lr */
    .inst.n 0xd014  /* 601420b6: beq     #0x601420e2 */
    .inst.w 0xf64a12c0  /* 601420b8: movw    r2, #0xa9c0 */
    .inst.w 0xf64a0540  /* 601420bc: movw    r5, #0xa840 */
    .inst.w 0xf2c20202  /* 601420c0: movt    r2, #0x2002 */
    .inst.w 0xf2c20502  /* 601420c4: movt    r5, #0x2002 */
    .inst.n 0x4295  /* 601420c8: cmp     r5, r2 */
    .inst.n 0xd205  /* 601420ca: bhs     #0x601420d8 */
    .inst.n 0x1b52  /* 601420cc: subs    r2, r2, r5 */
    .inst.n 0x2300  /* 601420ce: movs    r3, #0 */
    .inst.n 0x3a01  /* 601420d0: subs    r2, #1 */
    .inst.w 0xf8053b01  /* 601420d2: strb    r3, [r5], #1 */
    .inst.n 0xd1fb  /* 601420d6: bne     #0x601420d0 */
    .inst.w 0xf8cce15c  /* 601420d8: str.w   lr, [ip, #0x15c] */
    .inst.n 0x2202  /* 601420dc: movs    r2, #2 */
    .inst.w 0xf88c2158  /* 601420de: strb.w  r2, [ip, #0x158] */
    .inst.w 0xf2430264  /* 601420e2: movw    r2, #0x3064 */
    .inst.w 0xf2464339  /* 601420e6: movw    r3, #0x6439 */
    .inst.w 0xf2c20200  /* 601420ea: movt    r2, #0x2000 */
    .inst.w 0xf2c60307  /* 601420ee: movt    r3, #0x6007 */
    .inst.n 0x4290  /* 601420f2: cmp     r0, r2 */
    .inst.n 0xd101  /* 601420f4: bne     #0x601420fa */
    .inst.n 0x6890  /* 601420f6: ldr     r0, [r2, #8] */
    .inst.n 0xb118  /* 601420f8: cbz     r0, #0x60142102 */
    .inst.n 0x4620  /* 601420fa: mov     r0, r4 */
    .inst.w 0xe8bd40b0  /* 601420fc: pop.w   {r4, r5, r7, lr} */
    .inst.n 0x4718  /* 60142100: bx      r3 */
    .inst.w 0xf89c0158  /* 60142102: ldrb.w  r0, [ip, #0x158] */
    .inst.w 0xf242711e  /* 60142106: movw    r1, #0x271e */
    .inst.w 0xf2c60114  /* 6014210a: movt    r1, #0x6014 */
    .inst.w 0xf8115020  /* 6014210e: ldrb.w  r5, [r1, r0, lsl #2] */
    .inst.n 0x4620  /* 60142112: mov     r0, r4 */
    .inst.n 0x4629  /* 60142114: mov     r1, r5 */
    .inst.n 0x4798  /* 60142116: blx     r3 */
    .inst.n 0xb100  /* 60142118: cbz     r0, #0x6014211c */
    .inst.n 0xbdb0  /* 6014211a: pop     {r4, r5, r7, pc} */
    .inst.n 0x1e68  /* 6014211c: subs    r0, r5, #1 */
    .inst.n 0x66e0  /* 6014211e: str     r0, [r4, #0x6c] */
    .inst.n 0x2000  /* 60142120: movs    r0, #0 */
    .inst.n 0xbdb0  /* 60142122: pop     {r4, r5, r7, pc} */
    .inst.n 0xd4d4  /* 60142124: bmi     #0x601420d0 */
    .inst.n 0xd4d4  /* 60142126: bmi     #0x601420d2 */
.size bruce_direct_poll_period, .-bruce_direct_poll_period

.section .text.bruce_direct_usb_event,"ax",%progbits
.global bruce_direct_usb_event
.thumb_func
.type bruce_direct_usb_event,%function
bruce_direct_usb_event:
    .inst.n 0xb570  /* 60142128: push    {r4, r5, r6, lr} */
    .inst.w 0xf1a1030b  /* 6014212a: sub.w   r3, r1, #0xb */
    .inst.n 0x4614  /* 6014212e: mov     r4, r2 */
    .inst.n 0x2b08  /* 60142130: cmp     r3, #8 */
    .inst.n 0xd810  /* 60142132: bhi     #0x60142156 */
    .inst.n 0x2201  /* 60142134: movs    r2, #1 */
    .inst.w 0xe8dff003  /* 60142136: tbb     [pc, r3] */
    .inst.n 0x1105  /* 6014213a: asrs    r5, r0, #4 */
    .inst.n 0x0e0e  /* 6014213c: lsrs    r6, r1, #0x18 */
    .inst.n 0x0e94  /* 6014213e: lsrs    r4, r2, #0x1a */
    .inst.n 0x0e42  /* 60142140: lsrs    r2, r0, #0x19 */
    .inst.n 0x004b  /* 60142142: lsls    r3, r1, #1 */
    .inst.n 0x2c00  /* 60142144: cmp     r4, #0 */
    .inst.w 0xf000808c  /* 60142146: beq.w   #0x60142262 */
    .inst.w 0xf2427032  /* 6014214a: movw    r0, #0x2732 */
    .inst.n 0x2112  /* 6014214e: movs    r1, #0x12 */
    .inst.w 0xf2c60014  /* 60142150: movt    r0, #0x6014 */
    .inst.n 0xe039  /* 60142154: b       #0x601421ca */
    .inst.w 0xf6405355  /* 60142156: movw    r3, #0xd55 */
    .inst.n 0xe04a  /* 6014215a: b       #0x601421f2 */
    .inst.w 0xf64a0660  /* 6014215c: movw    r6, #0xa860 */
    .inst.w 0xf2444041  /* 60142160: movw    r0, #0x4441 */
    .inst.w 0xf2c20602  /* 60142164: movt    r6, #0x2002 */
    .inst.w 0xf2c53054  /* 60142168: movt    r0, #0x5354 */
    .inst.w 0xf8d6115c  /* 6014216c: ldr.w   r1, [r6, #0x15c] */
    .inst.n 0x4281  /* 60142170: cmp     r1, r0 */
    .inst.n 0xd016  /* 60142172: beq     #0x601421a2 */
    .inst.w 0xf64a12c0  /* 60142174: movw    r2, #0xa9c0 */
    .inst.w 0xf64a0140  /* 60142178: movw    r1, #0xa840 */
    .inst.w 0xf2c20202  /* 6014217c: movt    r2, #0x2002 */
    .inst.w 0xf2c20102  /* 60142180: movt    r1, #0x2002 */
    .inst.n 0x4291  /* 60142184: cmp     r1, r2 */
    .inst.n 0xd207  /* 60142186: bhs     #0x60142198 */
    .inst.n 0x1a52  /* 60142188: subs    r2, r2, r1 */
    .inst.n 0x2300  /* 6014218a: movs    r3, #0 */
    .inst.n 0xbf00  /* 6014218c: nop      */
    .inst.n 0xbf00  /* 6014218e: nop      */
    .inst.n 0x3a01  /* 60142190: subs    r2, #1 */
    .inst.w 0xf8013b01  /* 60142192: strb    r3, [r1], #1 */
    .inst.n 0xd1fb  /* 60142196: bne     #0x60142190 */
    .inst.w 0xf8c6015c  /* 60142198: str.w   r0, [r6, #0x15c] */
    .inst.n 0x2002  /* 6014219c: movs    r0, #2 */
    .inst.w 0xf8860158  /* 6014219e: strb.w  r0, [r6, #0x158] */
    .inst.n 0xb364  /* 601421a2: cbz     r4, #0x601421fe */
    .inst.w 0xf64a0004  /* 601421a4: movw    r0, #0xa804 */
    .inst.w 0xf2c20000  /* 601421a8: movt    r0, #0x2000 */
    .inst.n 0x7801  /* 601421ac: ldrb    r1, [r0] */
    .inst.n 0xb379  /* 601421ae: cbz     r1, #0x60142210 */
    .inst.n 0x7840  /* 601421b0: ldrb    r0, [r0, #1] */
    .inst.n 0x2800  /* 601421b2: cmp     r0, #0 */
    .inst.w 0xf04f0002  /* 601421b4: mov.w   r0, #2 */
    .inst.n 0xbf08  /* 601421b8: it      eq */
    .inst.n 0x2001  /* 601421ba: movs    r0, #1 */
    .inst.n 0xe029  /* 601421bc: b       #0x60142212 */
    .inst.n 0xb304  /* 601421be: cbz     r4, #0x60142202 */
    .inst.w 0xf2427044  /* 601421c0: movw    r0, #0x2744 */
    .inst.n 0x2121  /* 601421c4: movs    r1, #0x21 */
    .inst.w 0xf2c60014  /* 601421c6: movt    r0, #0x6014 */
    .inst.w 0xe9c40100  /* 601421ca: strd    r0, r1, [r4] */
    .inst.n 0xe047  /* 601421ce: b       #0x60142260 */
    .inst.n 0xb164  /* 601421d0: cbz     r4, #0x601421ec */
    .inst.n 0x6821  /* 601421d2: ldr     r1, [r4] */
    .inst.n 0xb151  /* 601421d4: cbz     r1, #0x601421ec */
    .inst.n 0x780a  /* 601421d6: ldrb    r2, [r1] */
    .inst.n 0x2ac0  /* 601421d8: cmp     r2, #0xc0 */
    .inst.n 0xd107  /* 601421da: bne     #0x601421ec */
    .inst.n 0x784a  /* 601421dc: ldrb    r2, [r1, #1] */
    .inst.n 0x2a02  /* 601421de: cmp     r2, #2 */
    .inst.n 0xd104  /* 601421e0: bne     #0x601421ec */
    .inst.n 0x790a  /* 601421e2: ldrb    r2, [r1, #4] */
    .inst.n 0x2a07  /* 601421e4: cmp     r2, #7 */
    .inst.n 0xd101  /* 601421e6: bne     #0x601421ec */
    .inst.n 0x794a  /* 601421e8: ldrb    r2, [r1, #5] */
    .inst.n 0xb3e2  /* 601421ea: cbz     r2, #0x60142266 */
    .inst.w 0xf6405355  /* 601421ec: movw    r3, #0xd55 */
    .inst.n 0x2113  /* 601421f0: movs    r1, #0x13 */
    .inst.w 0xf2c60306  /* 601421f2: movt    r3, #0x6006 */
    .inst.n 0x4622  /* 601421f6: mov     r2, r4 */
    .inst.w 0xe8bd4070  /* 601421f8: pop.w   {r4, r5, r6, lr} */
    .inst.n 0x4718  /* 601421fc: bx      r3 */
    .inst.n 0x2201  /* 601421fe: movs    r2, #1 */
    .inst.n 0xe02f  /* 60142200: b       #0x60142262 */
    .inst.w 0xf6405355  /* 60142202: movw    r3, #0xd55 */
    .inst.n 0x2111  /* 60142206: movs    r1, #0x11 */
    .inst.w 0xf2c60306  /* 60142208: movt    r3, #0x6006 */
    .inst.n 0x2200  /* 6014220c: movs    r2, #0 */
    .inst.n 0xe7f3  /* 6014220e: b       #0x601421f8 */
    .inst.n 0x2000  /* 60142210: movs    r0, #0 */
    .inst.w 0xf2427278  /* 60142212: movw    r2, #0x2778 */
    .inst.w 0xf2c60214  /* 60142216: movt    r2, #0x6014 */
    .inst.w 0xf8521030  /* 6014221a: ldr.w   r1, [r2, r0, lsl #3] */
    .inst.n 0x780b  /* 6014221e: ldrb    r3, [r1] */
    .inst.n 0x2b09  /* 60142220: cmp     r3, #9 */
    .inst.n 0xd10e  /* 60142222: bne     #0x60142242 */
    .inst.n 0x784b  /* 60142224: ldrb    r3, [r1, #1] */
    .inst.n 0x2b02  /* 60142226: cmp     r3, #2 */
    .inst.n 0xd10b  /* 60142228: bne     #0x60142242 */
    .inst.w 0xeb0200c0  /* 6014222a: add.w   r0, r2, r0, lsl #3 */
    .inst.n 0x884a  /* 6014222e: ldrh    r2, [r1, #2] */
    .inst.n 0x6845  /* 60142230: ldr     r5, [r0, #4] */
    .inst.n 0x42aa  /* 60142232: cmp     r2, r5 */
    .inst.n 0xd105  /* 60142234: bne     #0x60142242 */
    .inst.w 0xf1060038  /* 60142236: add.w   r0, r6, #0x38 */
    .inst.w 0xf24b5373  /* 6014223a: movw    r3, #0xb573 */
    .inst.n 0x462a  /* 6014223e: mov     r2, r5 */
    .inst.n 0xe009  /* 60142240: b       #0x60142256 */
    .inst.w 0xf2427190  /* 60142242: movw    r1, #0x2790 */
    .inst.w 0xf1060038  /* 60142246: add.w   r0, r6, #0x38 */
    .inst.w 0xf2c60114  /* 6014224a: movt    r1, #0x6014 */
    .inst.w 0xf24b5373  /* 6014224e: movw    r3, #0xb573 */
    .inst.n 0x2231  /* 60142252: movs    r2, #0x31 */
    .inst.n 0x2531  /* 60142254: movs    r5, #0x31 */
    .inst.n 0x4798  /* 60142256: blx     r3 */
    .inst.w 0xf1060038  /* 60142258: add.w   r0, r6, #0x38 */
    .inst.w 0xe9c40500  /* 6014225c: strd    r0, r5, [r4] */
    .inst.n 0x2200  /* 60142260: movs    r2, #0 */
    .inst.n 0x4610  /* 60142262: mov     r0, r2 */
    .inst.n 0xbd70  /* 60142264: pop     {r4, r5, r6, pc} */
    .inst.n 0x88c8  /* 60142266: ldrh    r0, [r1, #6] */
    .inst.n 0x1e41  /* 60142268: subs    r1, r0, #1 */
    .inst.n 0x2949  /* 6014226a: cmp     r1, #0x49 */
    .inst.w 0xf24271c1  /* 6014226c: movw    r1, #0x27c1 */
    .inst.n 0xbf28  /* 60142270: it      hs */
    .inst.n 0x204a  /* 60142272: movs    r0, #0x4a */
    .inst.w 0xf2c60114  /* 60142274: movt    r1, #0x6014 */
    .inst.w 0xe9c41001  /* 60142278: strd    r1, r0, [r4, #4] */
    .inst.n 0xe7f0  /* 6014227c: b       #0x60142260 */
    .inst.n 0xd4d4  /* 6014227e: bmi     #0x6014222a */
.size bruce_direct_usb_event, .-bruce_direct_usb_event

.section .text.bruce_direct_usb_send,"ax",%progbits
.global bruce_direct_usb_send
.thumb_func
.type bruce_direct_usb_send,%function
bruce_direct_usb_send:
    .inst.n 0xb5b0  /* 60142280: push    {r4, r5, r7, lr} */
    .inst.n 0x4604  /* 60142282: mov     r4, r0 */
    .inst.n 0xb138  /* 60142284: cbz     r0, #0x60142296 */
    .inst.n 0x2903  /* 60142286: cmp     r1, #3 */
    .inst.n 0xd105  /* 60142288: bne     #0x60142296 */
    .inst.w 0xf64a0040  /* 6014228a: movw    r0, #0xa840 */
    .inst.w 0xf2c20002  /* 6014228e: movt    r0, #0x2002 */
    .inst.n 0x6004  /* 60142292: str     r4, [r0] */
    .inst.n 0xe002  /* 60142294: b       #0x6014229c */
    .inst.n 0x2903  /* 60142296: cmp     r1, #3 */
    .inst.n 0xd12f  /* 60142298: bne     #0x601422fa */
    .inst.n 0xb3b4  /* 6014229a: cbz     r4, #0x6014230a */
    .inst.w 0xf04f0001  /* 6014229c: mov.w   r0, #1 */
    .inst.n 0xb352  /* 601422a0: cbz     r2, #0x601422f8 */
    .inst.n 0x2b0a  /* 601422a2: cmp     r3, #0xa */
    .inst.n 0xbf38  /* 601422a4: it      lo */
    .inst.n 0xbdb0  /* 601422a6: pop     {r4, r5, r7, pc} */
    .inst.n 0x7810  /* 601422a8: ldrb    r0, [r2] */
    .inst.n 0x2803  /* 601422aa: cmp     r0, #3 */
    .inst.n 0xd12b  /* 601422ac: bne     #0x60142306 */
    .inst.w 0xf64a0e60  /* 601422ae: movw    lr, #0xa860 */
    .inst.w 0xf2444c41  /* 601422b2: movw    ip, #0x4441 */
    .inst.w 0xf2c20e02  /* 601422b6: movt    lr, #0x2002 */
    .inst.w 0xf2c53c54  /* 601422ba: movt    ip, #0x5354 */
    .inst.w 0xf8de015c  /* 601422be: ldr.w   r0, [lr, #0x15c] */
    .inst.n 0x4560  /* 601422c2: cmp     r0, ip */
    .inst.n 0xd015  /* 601422c4: beq     #0x601422f2 */
    .inst.w 0xf64a10c0  /* 601422c6: movw    r0, #0xa9c0 */
    .inst.w 0xf64a0540  /* 601422ca: movw    r5, #0xa840 */
    .inst.w 0xf2c20002  /* 601422ce: movt    r0, #0x2002 */
    .inst.w 0xf2c20502  /* 601422d2: movt    r5, #0x2002 */
    .inst.n 0x4285  /* 601422d6: cmp     r5, r0 */
    .inst.n 0xd206  /* 601422d8: bhs     #0x601422e8 */
    .inst.n 0x1b41  /* 601422da: subs    r1, r0, r5 */
    .inst.n 0x2000  /* 601422dc: movs    r0, #0 */
    .inst.n 0xbf00  /* 601422de: nop      */
    .inst.n 0x3901  /* 601422e0: subs    r1, #1 */
    .inst.w 0xf8050b01  /* 601422e2: strb    r0, [r5], #1 */
    .inst.n 0xd1fb  /* 601422e6: bne     #0x601422e0 */
    .inst.w 0xf8cec15c  /* 601422e8: str.w   ip, [lr, #0x15c] */
    .inst.n 0x2002  /* 601422ec: movs    r0, #2 */
    .inst.w 0xf88e0158  /* 601422ee: strb.w  r0, [lr, #0x158] */
    .inst.n 0x7c60  /* 601422f2: ldrb    r0, [r4, #0x11] */
    .inst.n 0xb158  /* 601422f4: cbz     r0, #0x6014230e */
    .inst.n 0x2002  /* 601422f6: movs    r0, #2 */
    .inst.n 0xbdb0  /* 601422f8: pop     {r4, r5, r7, pc} */
    .inst.w 0xf6406c17  /* 601422fa: movw    ip, #0xe17 */
    .inst.n 0x4620  /* 601422fe: mov     r0, r4 */
    .inst.w 0xf2c60c0d  /* 60142300: movt    ip, #0x600d */
    .inst.n 0xe014  /* 60142304: b       #0x60142330 */
    .inst.n 0x2001  /* 60142306: movs    r0, #1 */
    .inst.n 0xbdb0  /* 60142308: pop     {r4, r5, r7, pc} */
    .inst.n 0x2003  /* 6014230a: movs    r0, #3 */
    .inst.n 0xbdb0  /* 6014230c: pop     {r4, r5, r7, pc} */
    .inst.w 0xf64a0560  /* 6014230e: movw    r5, #0xa860 */
    .inst.n 0x4610  /* 60142312: mov     r0, r2 */
    .inst.w 0xf2c20502  /* 60142314: movt    r5, #0x2002 */
    .inst.n 0x4619  /* 60142318: mov     r1, r3 */
    .inst.n 0x462a  /* 6014231a: mov     r2, r5 */
    .inst.w 0xf000f94c  /* 6014231c: bl      #0x601425b8 */
    .inst.w 0xf6406c17  /* 60142320: movw    ip, #0xe17 */
    .inst.n 0x2103  /* 60142324: movs    r1, #3 */
    .inst.w 0xf2c60c0d  /* 60142326: movt    ip, #0x600d */
    .inst.n 0x2314  /* 6014232a: movs    r3, #0x14 */
    .inst.n 0x4620  /* 6014232c: mov     r0, r4 */
    .inst.n 0x462a  /* 6014232e: mov     r2, r5 */
    .inst.w 0xe8bd40b0  /* 60142330: pop.w   {r4, r5, r7, lr} */
    .inst.n 0x4760  /* 60142334: bx      ip */
    .inst.n 0xd4d4  /* 60142336: bmi     #0x601422e2 */
.size bruce_direct_usb_send, .-bruce_direct_usb_send

.section .text.bruce_direct_usb_receive,"ax",%progbits
.global bruce_direct_usb_receive
.thumb_func
.type bruce_direct_usb_receive,%function
bruce_direct_usb_receive:
    .inst.n 0xb580  /* 60142338: push    {r7, lr} */
    .inst.n 0xb086  /* 6014233a: sub     sp, #0x18 */
    .inst.n 0xb338  /* 6014233c: cbz     r0, #0x6014238e */
    .inst.n 0x2903  /* 6014233e: cmp     r1, #3 */
    .inst.n 0xd325  /* 60142340: blo     #0x6014238e */
    .inst.n 0x7802  /* 60142342: ldrb    r2, [r0] */
    .inst.n 0x2a01  /* 60142344: cmp     r2, #1 */
    .inst.n 0xd123  /* 60142346: bne     #0x60142390 */
    .inst.n 0x7842  /* 60142348: ldrb    r2, [r0, #1] */
    .inst.n 0x2a03  /* 6014234a: cmp     r2, #3 */
    .inst.n 0xd120  /* 6014234c: bne     #0x60142390 */
    .inst.n 0x2100  /* 6014234e: movs    r1, #0 */
    .inst.n 0xaa01  /* 60142350: add     r2, sp, #4 */
    .inst.n 0x2300  /* 60142352: movs    r3, #0 */
    .inst.n 0xbf00  /* 60142354: nop      */
    .inst.n 0xbf00  /* 60142356: nop      */
    .inst.n 0x54d1  /* 60142358: strb    r1, [r2, r3] */
    .inst.n 0x3301  /* 6014235a: adds    r3, #1 */
    .inst.n 0x2b14  /* 6014235c: cmp     r3, #0x14 */
    .inst.n 0xd1fb  /* 6014235e: bne     #0x60142358 */
    .inst.n 0x7880  /* 60142360: ldrb    r0, [r0, #2] */
    .inst.w 0xf2403101  /* 60142362: movw    r1, #0x301 */
    .inst.w 0xf88d0006  /* 60142366: strb.w  r0, [sp, #6] */
    .inst.w 0xf64a0040  /* 6014236a: movw    r0, #0xa840 */
    .inst.w 0xf2c20002  /* 6014236e: movt    r0, #0x2002 */
    .inst.w 0xf8ad1004  /* 60142372: strh.w  r1, [sp, #4] */
    .inst.n 0x6801  /* 60142376: ldr     r1, [r0] */
    .inst.n 0xb1a9  /* 60142378: cbz     r1, #0x601423a6 */
    .inst.w 0xf6406c17  /* 6014237a: movw    ip, #0xe17 */
    .inst.n 0x6800  /* 6014237e: ldr     r0, [r0] */
    .inst.n 0xaa01  /* 60142380: add     r2, sp, #4 */
    .inst.w 0xf2c60c0d  /* 60142382: movt    ip, #0x600d */
    .inst.n 0x2103  /* 60142386: movs    r1, #3 */
    .inst.n 0x2314  /* 60142388: movs    r3, #0x14 */
    .inst.n 0x47e0  /* 6014238a: blx     ip */
    .inst.n 0xe00b  /* 6014238c: b       #0x601423a6 */
    .inst.n 0xb150  /* 6014238e: cbz     r0, #0x601423a6 */
    .inst.n 0xaa01  /* 60142390: add     r2, sp, #4 */
    .inst.w 0xf000f9ad  /* 60142392: bl      #0x601426f0 */
    .inst.n 0xb130  /* 60142396: cbz     r0, #0x601423a6 */
    .inst.w 0xf6483265  /* 60142398: movw    r2, #0x8b65 */
    .inst.n 0xa801  /* 6014239c: add     r0, sp, #4 */
    .inst.w 0xf2c60205  /* 6014239e: movt    r2, #0x6005 */
    .inst.n 0x2105  /* 601423a2: movs    r1, #5 */
    .inst.n 0x4790  /* 601423a4: blx     r2 */
    .inst.n 0xb006  /* 601423a6: add     sp, #0x18 */
    .inst.n 0xbd80  /* 601423a8: pop     {r7, pc} */
    .inst.n 0xd4d4  /* 601423aa: bmi     #0x60142356 */
    .inst.n 0xd4d4  /* 601423ac: bmi     #0x60142358 */
    .inst.n 0xd4d4  /* 601423ae: bmi     #0x6014235a */
.size bruce_direct_usb_receive, .-bruce_direct_usb_receive

.section .text.bruce_direct_ble_send,"ax",%progbits
.global bruce_direct_ble_send
.thumb_func
.type bruce_direct_ble_send,%function
bruce_direct_ble_send:
    .inst.w 0xe92d41f0  /* 601423b0: push.w  {r4, r5, r6, r7, r8, lr} */
    .inst.n 0xb082  /* 601423b4: sub     sp, #8 */
    .inst.n 0x460a  /* 601423b6: mov     r2, r1 */
    .inst.n 0x6809  /* 601423b8: ldr     r1, [r1] */
    .inst.n 0x4680  /* 601423ba: mov     r8, r0 */
    .inst.n 0x4610  /* 601423bc: mov     r0, r2 */
    .inst.n 0x680b  /* 601423be: ldr     r3, [r1] */
    .inst.n 0xa901  /* 601423c0: add     r1, sp, #4 */
    .inst.n 0x4798  /* 601423c2: blx     r3 */
    .inst.n 0x2800  /* 601423c4: cmp     r0, #0 */
    .inst.w 0xf04f010d  /* 601423c6: mov.w   r1, #0xd */
    .inst.w 0xf00080a5  /* 601423ca: beq.w   #0x60142518 */
    .inst.n 0x9a01  /* 601423ce: ldr     r2, [sp, #4] */
    .inst.n 0x2a0a  /* 601423d0: cmp     r2, #0xa */
    .inst.w 0xf0c080a1  /* 601423d2: blo.w   #0x60142518 */
    .inst.n 0x7801  /* 601423d6: ldrb    r1, [r0] */
    .inst.n 0x2903  /* 601423d8: cmp     r1, #3 */
    .inst.w 0xf040809c  /* 601423da: bne.w   #0x60142516 */
    .inst.w 0xf64a0160  /* 601423de: movw    r1, #0xa860 */
    .inst.w 0xf2444c41  /* 601423e2: movw    ip, #0x4441 */
    .inst.w 0xf2c20102  /* 601423e6: movt    r1, #0x2002 */
    .inst.w 0xf2c53c54  /* 601423ea: movt    ip, #0x5354 */
    .inst.w 0xf8d1215c  /* 601423ee: ldr.w   r2, [r1, #0x15c] */
    .inst.n 0x4562  /* 601423f2: cmp     r2, ip */
    .inst.n 0xd015  /* 601423f4: beq     #0x60142422 */
    .inst.w 0xf64a12c0  /* 601423f6: movw    r2, #0xa9c0 */
    .inst.w 0xf64a0340  /* 601423fa: movw    r3, #0xa840 */
    .inst.w 0xf2c20202  /* 601423fe: movt    r2, #0x2002 */
    .inst.w 0xf2c20302  /* 60142402: movt    r3, #0x2002 */
    .inst.n 0x4293  /* 60142406: cmp     r3, r2 */
    .inst.n 0xd206  /* 60142408: bhs     #0x60142418 */
    .inst.n 0x1ad4  /* 6014240a: subs    r4, r2, r3 */
    .inst.n 0x2200  /* 6014240c: movs    r2, #0 */
    .inst.n 0xbf00  /* 6014240e: nop      */
    .inst.n 0x3c01  /* 60142410: subs    r4, #1 */
    .inst.w 0xf8032b01  /* 60142412: strb    r2, [r3], #1 */
    .inst.n 0xd1fb  /* 60142416: bne     #0x60142410 */
    .inst.w 0xf8c1c15c  /* 60142418: str.w   ip, [r1, #0x15c] */
    .inst.n 0x2202  /* 6014241c: movs    r2, #2 */
    .inst.w 0xf8812158  /* 6014241e: strb.w  r2, [r1, #0x158] */
    .inst.w 0xf2427268  /* 60142422: movw    r2, #0x2768 */
    .inst.n 0x2300  /* 60142426: movs    r3, #0 */
    .inst.w 0xf2c60214  /* 60142428: movt    r2, #0x6014 */
    .inst.n 0x620a  /* 6014242c: str     r2, [r1, #0x20] */
    .inst.n 0x2201  /* 6014242e: movs    r2, #1 */
    .inst.w 0xf8812024  /* 60142430: strb.w  r2, [r1, #0x24] */
    .inst.n 0x1d02  /* 60142434: adds    r2, r0, #4 */
    .inst.w 0xf06f04ff  /* 60142436: mvn     r4, #0xff */
    .inst.n 0xbf00  /* 6014243a: nop      */
    .inst.n 0xbf00  /* 6014243c: nop      */
    .inst.n 0xbf00  /* 6014243e: nop      */
    .inst.n 0x5cd7  /* 60142440: ldrb    r7, [r2, r3] */
    .inst.w 0xeb010643  /* 60142442: add.w   r6, r1, r3, lsl #1 */
    .inst.n 0x3301  /* 60142446: adds    r3, #1 */
    .inst.n 0x2b04  /* 60142448: cmp     r3, #4 */
    .inst.w 0xeb0717c7  /* 6014244a: add.w   r7, r7, r7, lsl #7 */
    .inst.w 0xea4f0547  /* 6014244e: lsl.w   r5, r7, #1 */
    .inst.w 0xf8865025  /* 60142452: strb.w  r5, [r6, #0x25] */
    .inst.w 0xeb040747  /* 60142456: add.w   r7, r4, r7, lsl #1 */
    .inst.w 0xea4f2717  /* 6014245a: lsr.w   r7, r7, #8 */
    .inst.w 0xf8867026  /* 6014245e: strb.w  r7, [r6, #0x26] */
    .inst.n 0xd1ed  /* 60142462: bne     #0x60142440 */
    .inst.n 0x7a02  /* 60142464: ldrb    r2, [r0, #8] */
    .inst.n 0x7a44  /* 60142466: ldrb    r4, [r0, #9] */
    .inst.n 0x0093  /* 60142468: lsls    r3, r2, #2 */
    .inst.w 0xea431392  /* 6014246a: orr.w   r3, r3, r2, lsr #6 */
    .inst.w 0xf881302d  /* 6014246e: strb.w  r3, [r1, #0x2d] */
    .inst.n 0x0992  /* 60142472: lsrs    r2, r2, #6 */
    .inst.w 0xf881202e  /* 60142474: strb.w  r2, [r1, #0x2e] */
    .inst.n 0x00a2  /* 60142478: lsls    r2, r4, #2 */
    .inst.n 0x2300  /* 6014247a: movs    r3, #0 */
    .inst.w 0xea421294  /* 6014247c: orr.w   r2, r2, r4, lsr #6 */
    .inst.w 0xf881202f  /* 60142480: strb.w  r2, [r1, #0x2f] */
    .inst.n 0x09a2  /* 60142484: lsrs    r2, r4, #6 */
    .inst.w 0xf8812030  /* 60142486: strb.w  r2, [r1, #0x30] */
    .inst.n 0x7842  /* 6014248a: ldrb    r2, [r0, #1] */
    .inst.n 0x2440  /* 6014248c: movs    r4, #0x40 */
    .inst.w 0xf002020f  /* 6014248e: and     r2, r2, #0xf */
    .inst.n 0x2a08  /* 60142492: cmp     r2, #8 */
    .inst.n 0xbf38  /* 60142494: it      lo */
    .inst.n 0x1c53  /* 60142496: adds    r3, r2, #1 */
    .inst.w 0xf8813031  /* 60142498: strb.w  r3, [r1, #0x31] */
    .inst.n 0x2308  /* 6014249c: movs    r3, #8 */
    .inst.n 0x78c2  /* 6014249e: ldrb    r2, [r0, #3] */
    .inst.n 0x7880  /* 601424a0: ldrb    r0, [r0, #2] */
    .inst.w 0xf0020502  /* 601424a2: and     r5, r2, #2 */
    .inst.w 0xf0020608  /* 601424a6: and     r6, r2, #8 */
    .inst.w 0xea041402  /* 601424aa: and.w   r4, r4, r2, lsl #4 */
    .inst.w 0xf0000720  /* 601424ae: and     r7, r0, #0x20 */
    .inst.w 0xea441585  /* 601424b2: orr.w   r5, r4, r5, lsl #6 */
    .inst.n 0x2402  /* 601424b6: movs    r4, #2 */
    .inst.w 0xea030352  /* 601424b8: and.w   r3, r3, r2, lsr #1 */
    .inst.w 0xea450646  /* 601424bc: orr.w   r6, r5, r6, lsl #1 */
    .inst.w 0xea041512  /* 601424c0: and.w   r5, r4, r2, lsr #4 */
    .inst.n 0x4433  /* 601424c4: add     r3, r6 */
    .inst.n 0x442b  /* 601424c6: add     r3, r5 */
    .inst.w 0xf44f5580  /* 601424c8: mov.w   r5, #0x1000 */
    .inst.w 0xf0000480  /* 601424cc: and     r4, r0, #0x80 */
    .inst.w 0xea052500  /* 601424d0: and.w   r5, r5, r0, lsl #8 */
    .inst.w 0xf0000640  /* 601424d4: and     r6, r0, #0x40 */
    .inst.w 0xf0000001  /* 601424d8: and     r0, r0, #1 */
    .inst.w 0xea4515c4  /* 601424dc: orr.w   r5, r5, r4, lsl #7 */
    .inst.w 0xf8810034  /* 601424e0: strb.w  r0, [r1, #0x34] */
    .inst.w 0xf3c21c80  /* 601424e4: ubfx    ip, r2, #6, #1 */
    .inst.w 0xf0020201  /* 601424e8: and     r2, r2, #1 */
    .inst.w 0xea451787  /* 601424ec: orr.w   r7, r5, r7, lsl #6 */
    .inst.n 0x4463  /* 601424f0: add     r3, ip */
    .inst.w 0xea471706  /* 601424f2: orr.w   r7, r7, r6, lsl #4 */
    .inst.w 0xf8813032  /* 601424f6: strb.w  r3, [r1, #0x32] */
    .inst.w 0xea473242  /* 601424fa: orr.w   r2, r7, r2, lsl #13 */
    .inst.n 0x4640  /* 601424fe: mov     r0, r8 */
    .inst.n 0x0a12  /* 60142500: lsrs    r2, r2, #8 */
    .inst.w 0xf8812033  /* 60142502: strb.w  r2, [r1, #0x33] */
    .inst.w 0xf2415251  /* 60142506: movw    r2, #0x1551 */
    .inst.n 0x3120  /* 6014250a: adds    r1, #0x20 */
    .inst.w 0xf2c60208  /* 6014250c: movt    r2, #0x6008 */
    .inst.n 0x4790  /* 60142510: blx     r2 */
    .inst.n 0x4601  /* 60142512: mov     r1, r0 */
    .inst.n 0xe000  /* 60142514: b       #0x60142518 */
    .inst.n 0x210d  /* 60142516: movs    r1, #0xd */
    .inst.n 0x4608  /* 60142518: mov     r0, r1 */
    .inst.n 0xb002  /* 6014251a: add     sp, #8 */
    .inst.w 0xe8bd81f0  /* 6014251c: pop.w   {r4, r5, r6, r7, r8, pc} */
.size bruce_direct_ble_send, .-bruce_direct_ble_send

.section .text.bruce_direct_ble_receive,"ax",%progbits
.global bruce_direct_ble_receive
.thumb_func
.type bruce_direct_ble_receive,%function
bruce_direct_ble_receive:
    .inst.n 0xb389  /* 60142520: cbz     r1, #0x60142586 */
    .inst.n 0x6848  /* 60142522: ldr     r0, [r1, #4] */
    .inst.n 0x2808  /* 60142524: cmp     r0, #8 */
    .inst.n 0xd12e  /* 60142526: bne     #0x60142586 */
    .inst.n 0x6808  /* 60142528: ldr     r0, [r1] */
    .inst.n 0xb360  /* 6014252a: cbz     r0, #0x60142586 */
    .inst.n 0xb570  /* 6014252c: push    {r4, r5, r6, lr} */
    .inst.n 0xb082  /* 6014252e: sub     sp, #8 */
    .inst.w 0xf8101b03  /* 60142530: ldrb    r1, [r0], #3 */
    .inst.w 0xf6454c29  /* 60142534: movw    ip, #0x5c29 */
    .inst.n 0x2200  /* 60142538: movs    r2, #0 */
    .inst.n 0x2301  /* 6014253a: movs    r3, #1 */
    .inst.w 0xf2c02c8f  /* 6014253c: movt    ip, #0x28f */
    .inst.w 0xf10d0e04  /* 60142540: add.w   lr, sp, #4 */
    .inst.n 0xbf00  /* 60142544: nop      */
    .inst.n 0xbf00  /* 60142546: nop      */
    .inst.n 0x5c84  /* 60142548: ldrb    r4, [r0, r2] */
    .inst.w 0xfa01f502  /* 6014254a: lsl.w   r5, r1, r2 */
    .inst.n 0x2c64  /* 6014254e: cmp     r4, #0x64 */
    .inst.n 0xbf28  /* 60142550: it      hs */
    .inst.n 0x2464  /* 60142552: movs    r4, #0x64 */
    .inst.w 0xebc44404  /* 60142554: rsb     r4, r4, r4, lsl #16 */
    .inst.w 0xfba4460c  /* 60142558: umull   r4, r6, r4, ip */
    .inst.n 0x07ac  /* 6014255c: lsls    r4, r5, #0x1e */
    .inst.w 0xea0674e4  /* 6014255e: and.w   r4, r6, r4, asr #31 */
    .inst.w 0xf82e4012  /* 60142562: strh.w  r4, [lr, r2, lsl #1] */
    .inst.n 0x07da  /* 60142566: lsls    r2, r3, #0x1f */
    .inst.w 0xf04f0201  /* 60142568: mov.w   r2, #1 */
    .inst.w 0xf04f0300  /* 6014256c: mov.w   r3, #0 */
    .inst.n 0xd1ea  /* 60142570: bne     #0x60142548 */
    .inst.w 0xf64822a9  /* 60142572: movw    r2, #0x8aa9 */
    .inst.n 0xa801  /* 60142576: add     r0, sp, #4 */
    .inst.w 0xf2c60205  /* 60142578: movt    r2, #0x6005 */
    .inst.n 0x2104  /* 6014257c: movs    r1, #4 */
    .inst.n 0x4790  /* 6014257e: blx     r2 */
    .inst.n 0xb002  /* 60142580: add     sp, #8 */
    .inst.w 0xe8bd4070  /* 60142582: pop.w   {r4, r5, r6, lr} */
    .inst.n 0x2000  /* 60142586: movs    r0, #0 */
    .inst.n 0x4770  /* 60142588: bx      lr */
.size bruce_direct_ble_receive, .-bruce_direct_ble_receive

.section .text.bruce_direct_ble_report_map,"ax",%progbits
.global bruce_direct_ble_report_map
.thumb_func
.type bruce_direct_ble_report_map,%function
bruce_direct_ble_report_map:
    .inst.n 0xb580  /* 6014258a: push    {r7, lr} */
    .inst.n 0xb082  /* 6014258c: sub     sp, #8 */
    .inst.w 0xf2427070  /* 6014258e: movw    r0, #0x2770 */
    .inst.w 0xf24f42c5  /* 60142592: movw    r2, #0xf4c5 */
    .inst.w 0xf2c60014  /* 60142596: movt    r0, #0x6014 */
    .inst.w 0xf2c6020d  /* 6014259a: movt    r2, #0x600d */
    .inst.w 0xe9d00100  /* 6014259e: ldrd    r0, r1, [r0] */
    .inst.w 0xe9cd0100  /* 601425a2: strd    r0, r1, [sp] */
    .inst.w 0xf64300f8  /* 601425a6: movw    r0, #0x38f8 */
    .inst.n 0x4669  /* 601425aa: mov     r1, sp */
    .inst.w 0xf2c20000  /* 601425ac: movt    r0, #0x2000 */
    .inst.n 0x4790  /* 601425b0: blx     r2 */
    .inst.n 0xb002  /* 601425b2: add     sp, #8 */
    .inst.n 0xbd80  /* 601425b4: pop     {r7, pc} */
    .inst.n 0xd4d4  /* 601425b6: bmi     #0x60142562 */
.size bruce_direct_ble_report_map, .-bruce_direct_ble_report_map

.section .text.stadia_xusb_encode_input,"ax",%progbits
.global stadia_xusb_encode_input
.thumb_func
.type stadia_xusb_encode_input,%function
stadia_xusb_encode_input:
    .inst.n 0x290a  /* 601425b8: cmp     r1, #0xa */
    .inst.w 0xf0c08097  /* 601425ba: blo.w   #0x601426ec */
    .inst.n 0x7801  /* 601425be: ldrb    r1, [r0] */
    .inst.n 0x2903  /* 601425c0: cmp     r1, #3 */
    .inst.w 0xf0408093  /* 601425c2: bne.w   #0x601426ec */
    .inst.n 0xb570  /* 601425c6: push    {r4, r5, r6, lr} */
    .inst.n 0x7841  /* 601425c8: ldrb    r1, [r0, #1] */
    .inst.w 0xf04f0e00  /* 601425ca: mov.w   lr, #0 */
    .inst.w 0xf890c002  /* 601425ce: ldrb.w  ip, [r0, #2] */
    .inst.n 0x78c3  /* 601425d2: ldrb    r3, [r0, #3] */
    .inst.w 0xf001050f  /* 601425d4: and     r5, r1, #0xf */
    .inst.w 0xf44f51a0  /* 601425d8: mov.w   r1, #0x1400 */
    .inst.n 0x8011  /* 601425dc: strh    r1, [r2] */
    .inst.n 0x2d07  /* 601425de: cmp     r5, #7 */
    .inst.w 0xf04f0100  /* 601425e0: mov.w   r1, #0 */
    .inst.n 0xd805  /* 601425e4: bhi     #0x601425f2 */
    .inst.w 0xf242742a  /* 601425e6: movw    r4, #0x272a */
    .inst.w 0xf2c60414  /* 601425ea: movt    r4, #0x6014 */
    .inst.w 0xf814e005  /* 601425ee: ldrb.w  lr, [r4, r5] */
    .inst.n 0x2430  /* 601425f2: movs    r4, #0x30 */
    .inst.w 0xf0030501  /* 601425f4: and     r5, r3, #1 */
    .inst.w 0xea04045c  /* 601425f8: and.w   r4, r4, ip, lsr #1 */
    .inst.w 0xf00c0680  /* 601425fc: and     r6, ip, #0x80 */
    .inst.n 0x4434  /* 60142600: add     r4, r6 */
    .inst.w 0xf0030622  /* 60142602: and     r6, r3, #0x22 */
    .inst.w 0xea441485  /* 60142606: orr.w   r4, r4, r5, lsl #6 */
    .inst.n 0x2504  /* 6014260a: movs    r5, #4 */
    .inst.w 0xea05059c  /* 6014260c: and.w   r5, r5, ip, lsr #2 */
    .inst.w 0xf04f0c11  /* 60142610: mov.w   ip, #0x11 */
    .inst.w 0xea4e0e04  /* 60142614: orr.w   lr, lr, r4 */
    .inst.w 0xf0030410  /* 60142618: and     r4, r3, #0x10 */
    .inst.n 0x4435  /* 6014261c: add     r5, r6 */
    .inst.w 0xea0c0693  /* 6014261e: and.w   r6, ip, r3, lsr #2 */
    .inst.w 0xf0030308  /* 60142622: and     r3, r3, #8 */
    .inst.n 0x442e  /* 60142626: add     r6, r5 */
    .inst.w 0xea460684  /* 60142628: orr.w   r6, r6, r4, lsl #2 */
    .inst.w 0xf882e002  /* 6014262c: strb.w  lr, [r2, #2] */
    .inst.w 0xea461303  /* 60142630: orr.w   r3, r6, r3, lsl #4 */
    .inst.n 0x70d3  /* 60142634: strb    r3, [r2, #3] */
    .inst.n 0x7a03  /* 60142636: ldrb    r3, [r0, #8] */
    .inst.w 0xf64775ff  /* 60142638: movw    r5, #0x7fff */
    .inst.n 0x7113  /* 6014263c: strb    r3, [r2, #4] */
    .inst.w 0xf06f067f  /* 6014263e: mvn     r6, #0x7f */
    .inst.n 0x7a43  /* 60142642: ldrb    r3, [r0, #9] */
    .inst.n 0x7153  /* 60142644: strb    r3, [r2, #5] */
    .inst.w 0xf9903004  /* 60142646: ldrsb.w r3, [r0, #4] */
    .inst.w 0xf1b33fff  /* 6014264a: cmp.w   r3, #-1 */
    .inst.n 0xbfc8  /* 6014264e: it      gt */
    .inst.w 0xf44f4500  /* 60142650: mov.w   r5, #0x8000 */
    .inst.w 0xfa56f383  /* 60142654: uxtab   r3, r6, r3 */
    .inst.n 0x435d  /* 60142658: muls    r5, r3, r5 */
    .inst.w 0xf2404309  /* 6014265a: movw    r3, #0x409 */
    .inst.w 0xf2c81302  /* 6014265e: movt    r3, #0x8102 */
    .inst.w 0xfb535505  /* 60142662: smmla   r5, r3, r5, r5 */
    .inst.n 0x09ac  /* 60142666: lsrs    r4, r5, #6 */
    .inst.w 0xeb0475d5  /* 60142668: add.w   r5, r4, r5, lsr #31 */
    .inst.n 0x80d5  /* 6014266c: strh    r5, [r2, #6] */
    .inst.n 0x7945  /* 6014266e: ldrb    r5, [r0, #5] */
    .inst.w 0xf64774ff  /* 60142670: movw    r4, #0x7fff */
    .inst.n 0x2d80  /* 60142674: cmp     r5, #0x80 */
    .inst.w 0xf1c50580  /* 60142676: rsb.w   r5, r5, #0x80 */
    .inst.n 0xbf88  /* 6014267a: it      hi */
    .inst.w 0xf44f4400  /* 6014267c: mov.w   r4, #0x8000 */
    .inst.n 0x4365  /* 60142680: muls    r5, r4, r5 */
    .inst.w 0xfb535505  /* 60142682: smmla   r5, r3, r5, r5 */
    .inst.n 0x09ac  /* 60142686: lsrs    r4, r5, #6 */
    .inst.w 0xeb0475d5  /* 60142688: add.w   r5, r4, r5, lsr #31 */
    .inst.n 0x8115  /* 6014268c: strh    r5, [r2, #8] */
    .inst.w 0xf9905006  /* 6014268e: ldrsb.w r5, [r0, #6] */
    .inst.w 0xf64774ff  /* 60142692: movw    r4, #0x7fff */
    .inst.w 0xf1b53fff  /* 60142696: cmp.w   r5, #-1 */
    .inst.n 0xbfc8  /* 6014269a: it      gt */
    .inst.w 0xf44f4400  /* 6014269c: mov.w   r4, #0x8000 */
    .inst.w 0xfa56f685  /* 601426a0: uxtab   r6, r6, r5 */
    .inst.n 0x4366  /* 601426a4: muls    r6, r4, r6 */
    .inst.w 0xfb536606  /* 601426a6: smmla   r6, r3, r6, r6 */
    .inst.n 0x09b5  /* 601426aa: lsrs    r5, r6, #6 */
    .inst.w 0xeb0576d6  /* 601426ac: add.w   r6, r5, r6, lsr #31 */
    .inst.n 0x8156  /* 601426b0: strh    r6, [r2, #0xa] */
    .inst.n 0x79c0  /* 601426b2: ldrb    r0, [r0, #7] */
    .inst.w 0xf64776ff  /* 601426b4: movw    r6, #0x7fff */
    .inst.n 0x2880  /* 601426b8: cmp     r0, #0x80 */
    .inst.w 0xf1c00080  /* 601426ba: rsb.w   r0, r0, #0x80 */
    .inst.n 0xbf88  /* 601426be: it      hi */
    .inst.w 0xf44f4600  /* 601426c0: mov.w   r6, #0x8000 */
    .inst.n 0x4370  /* 601426c4: muls    r0, r6, r0 */
    .inst.w 0xfb530000  /* 601426c6: smmla   r0, r3, r0, r0 */
    .inst.n 0x0983  /* 601426ca: lsrs    r3, r0, #6 */
    .inst.w 0xeb0370d0  /* 601426cc: add.w   r0, r3, r0, lsr #31 */
    .inst.n 0x8190  /* 601426d0: strh    r0, [r2, #0xc] */
    .inst.w 0xf102000e  /* 601426d2: add.w   r0, r2, #0xe */
    .inst.n 0x2200  /* 601426d6: movs    r2, #0 */
    .inst.w 0xe8bd4070  /* 601426d8: pop.w   {r4, r5, r6, lr} */
    .inst.n 0xbf00  /* 601426dc: nop      */
    .inst.n 0xbf00  /* 601426de: nop      */
    .inst.n 0x5481  /* 601426e0: strb    r1, [r0, r2] */
    .inst.n 0x3201  /* 601426e2: adds    r2, #1 */
    .inst.n 0x2a06  /* 601426e4: cmp     r2, #6 */
    .inst.n 0xd1fb  /* 601426e6: bne     #0x601426e0 */
    .inst.n 0x2001  /* 601426e8: movs    r0, #1 */
    .inst.n 0x4770  /* 601426ea: bx      lr */
    .inst.n 0x2000  /* 601426ec: movs    r0, #0 */
    .inst.n 0x4770  /* 601426ee: bx      lr */
.size stadia_xusb_encode_input, .-stadia_xusb_encode_input

.section .text.stadia_xinput_to_hid_rumble,"ax",%progbits
.global stadia_xinput_to_hid_rumble
.thumb_func
.type stadia_xinput_to_hid_rumble,%function
stadia_xinput_to_hid_rumble:
    .inst.n 0x2908  /* 601426f0: cmp     r1, #8 */
    .inst.n 0xd10e  /* 601426f2: bne     #0x60142712 */
    .inst.n 0x7801  /* 601426f4: ldrb    r1, [r0] */
    .inst.n 0xb961  /* 601426f6: cbnz    r1, #0x60142712 */
    .inst.n 0x7841  /* 601426f8: ldrb    r1, [r0, #1] */
    .inst.n 0x2908  /* 601426fa: cmp     r1, #8 */
    .inst.n 0xd109  /* 601426fc: bne     #0x60142712 */
    .inst.n 0x2105  /* 601426fe: movs    r1, #5 */
    .inst.n 0x7011  /* 60142700: strb    r1, [r2] */
    .inst.n 0x78c1  /* 60142702: ldrb    r1, [r0, #3] */
    .inst.n 0x7091  /* 60142704: strb    r1, [r2, #2] */
    .inst.n 0x7051  /* 60142706: strb    r1, [r2, #1] */
    .inst.n 0x7900  /* 60142708: ldrb    r0, [r0, #4] */
    .inst.n 0x7110  /* 6014270a: strb    r0, [r2, #4] */
    .inst.n 0x70d0  /* 6014270c: strb    r0, [r2, #3] */
    .inst.n 0x2001  /* 6014270e: movs    r0, #1 */
    .inst.n 0x4770  /* 60142710: bx      lr */
    .inst.n 0x2000  /* 60142712: movs    r0, #0 */
    .inst.n 0x4770  /* 60142714: bx      lr */
.size stadia_xinput_to_hid_rumble, .-stadia_xinput_to_hid_rumble

.section .text.packet_bytes,"ax",%progbits
.global packet_bytes
.thumb_func
.type packet_bytes,%function
packet_bytes:
    .inst.n 0x3004  /* 60142716: adds    r0, #4 */
    .inst.n 0x2211  /* 60142718: movs    r2, #0x11 */
    .inst.n 0x600a  /* 6014271a: str     r2, [r1] */
    .inst.n 0x4770  /* 6014271c: bx      lr */
.size packet_bytes, .-packet_bytes

.section .rodata.v23_payload,"a",%progbits
/* 0x6014271e .. 0x6014280a */
.global stadia_report_rates
.type stadia_report_rates,%object
stadia_report_rates:
    .byte 0x04, 0x06, 0x04, 0x26, 0x02, 0x05, 0x02, 0x52, 0x01, 0x04, 0x01, 0x91, 0x01, 0x09, 0x08, 0x0a
    .byte 0x02, 0x06, 0x04, 0x05, 0x12, 0x01, 0x01, 0x02, 0x00, 0x00, 0x00, 0x40, 0x5e, 0x04, 0xb2, 0x02
    .byte 0x15, 0x01, 0x01, 0x02, 0x03, 0x01, 0x05, 0x0f, 0x21, 0x00, 0x01, 0x1c, 0x10, 0x05, 0x00, 0xdf
    .byte 0x60, 0xdd, 0xd8, 0x89, 0x45, 0xc7, 0x4c, 0x9c, 0xd2, 0x65, 0x9d, 0x9e, 0x64, 0x8a, 0x9f, 0x00
    .byte 0x00, 0x03, 0x06, 0x4a, 0x00, 0x02, 0x00, 0xd4, 0xd4, 0xd4, 0x17, 0x27, 0x14, 0x60, 0xd4, 0xd4
    .byte 0xd4, 0xd4, 0x00, 0x10, 0x14, 0x60, 0x1b, 0x01, 0x00, 0x00, 0x00, 0x40, 0x14, 0x60, 0x3a, 0x00
    .byte 0x00, 0x00, 0x00, 0x50, 0x14, 0x60, 0xb6, 0x00, 0x00, 0x00, 0x00, 0x60, 0x14, 0x60, 0x09, 0x01
    .byte 0x00, 0x00, 0x09, 0x02, 0x31, 0x00, 0x01, 0x01, 0x00, 0x80, 0xfa, 0x09, 0x04, 0x00, 0x00, 0x02
    .byte 0xff, 0x5d, 0x01, 0x00, 0x11, 0x21, 0x00, 0x01, 0x01, 0x25, 0x83, 0x14, 0x00, 0x00, 0x00, 0x00
    .byte 0x13, 0x03, 0x08, 0x00, 0x00, 0x07, 0x05, 0x83, 0x03, 0x20, 0x00, 0x06, 0x07, 0x05, 0x03, 0x03
    .byte 0x20, 0x00, 0x06, 0x0a, 0x00, 0x00, 0x00, 0x00, 0x00, 0x03, 0x06, 0x4a, 0x00, 0x08, 0x00, 0x01
    .byte 0x00, 0x00, 0x00, 0x40, 0x00, 0x08, 0x00, 0x02, 0x00, 0x00, 0x00, 0x1c, 0x00, 0x14, 0x00, 0x03
    .byte 0x00, 0x58, 0x55, 0x53, 0x42, 0x31, 0x30, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00
    .byte 0x00, 0x08, 0x00, 0x02, 0x00, 0x01, 0x00, 0x1c, 0x00, 0x14, 0x00, 0x03, 0x00, 0x57, 0x49, 0x4e
    .byte 0x55, 0x53, 0x42, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00

.section .series_map,"a",%progbits
.global series_report_map
series_report_map:
    .byte 0x05, 0x01, 0x09, 0x05, 0xa1, 0x01, 0x85, 0x01, 0x09, 0x01, 0xa1, 0x00, 0x09, 0x30, 0x09, 0x31
    .byte 0x15, 0x00, 0x27, 0xff, 0xff, 0x00, 0x00, 0x95, 0x02, 0x75, 0x10, 0x81, 0x02, 0xc0, 0x09, 0x01
    .byte 0xa1, 0x00, 0x09, 0x32, 0x09, 0x35, 0x15, 0x00, 0x27, 0xff, 0xff, 0x00, 0x00, 0x95, 0x02, 0x75
    .byte 0x10, 0x81, 0x02, 0xc0, 0x05, 0x02, 0x09, 0xc5, 0x15, 0x00, 0x26, 0xff, 0x03, 0x95, 0x01, 0x75
    .byte 0x0a, 0x81, 0x02, 0x15, 0x00, 0x25, 0x00, 0x75, 0x06, 0x95, 0x01, 0x81, 0x03, 0x05, 0x02, 0x09
    .byte 0xc4, 0x15, 0x00, 0x26, 0xff, 0x03, 0x95, 0x01, 0x75, 0x0a, 0x81, 0x02, 0x15, 0x00, 0x25, 0x00
    .byte 0x75, 0x06, 0x95, 0x01, 0x81, 0x03, 0x05, 0x01, 0x09, 0x39, 0x15, 0x01, 0x25, 0x08, 0x35, 0x00
    .byte 0x46, 0x3b, 0x01, 0x66, 0x14, 0x00, 0x75, 0x04, 0x95, 0x01, 0x81, 0x42, 0x75, 0x04, 0x95, 0x01
    .byte 0x15, 0x00, 0x25, 0x00, 0x35, 0x00, 0x45, 0x00, 0x65, 0x00, 0x81, 0x03, 0x05, 0x09, 0x19, 0x01
    .byte 0x29, 0x0f, 0x15, 0x00, 0x25, 0x01, 0x75, 0x01, 0x95, 0x0f, 0x81, 0x02, 0x15, 0x00, 0x25, 0x00
    .byte 0x75, 0x01, 0x95, 0x01, 0x81, 0x03, 0x05, 0x0c, 0x0a, 0xb2, 0x00, 0x15, 0x00, 0x25, 0x01, 0x95
    .byte 0x01, 0x75, 0x01, 0x81, 0x02, 0x15, 0x00, 0x25, 0x00, 0x75, 0x07, 0x95, 0x01, 0x81, 0x03, 0x05
    .byte 0x0f, 0x09, 0x21, 0x85, 0x03, 0xa1, 0x02, 0x09, 0x97, 0x15, 0x00, 0x25, 0x01, 0x75, 0x04, 0x95
    .byte 0x01, 0x91, 0x02, 0x15, 0x00, 0x25, 0x00, 0x75, 0x04, 0x95, 0x01, 0x91, 0x03, 0x09, 0x70, 0x15
    .byte 0x00, 0x25, 0x64, 0x75, 0x08, 0x95, 0x04, 0x91, 0x02, 0x09, 0x50, 0x66, 0x01, 0x10, 0x55, 0x0e
    .byte 0x15, 0x00, 0x26, 0xff, 0x00, 0x75, 0x08, 0x95, 0x01, 0x91, 0x02, 0x09, 0xa7, 0x15, 0x00, 0x26
    .byte 0xff, 0x00, 0x75, 0x08, 0x95, 0x01, 0x91, 0x02, 0x65, 0x00, 0x55, 0x00, 0x09, 0x7c, 0x15, 0x00
    .byte 0x26, 0xff, 0x00, 0x75, 0x08, 0x95, 0x01, 0x91, 0x02, 0xc0, 0xc0

.section .usb_config_0,"a",%progbits
.global usb_configuration_0
usb_configuration_0:
    .byte 0x09, 0x02, 0x3a, 0x00, 0x02, 0x01, 0x00, 0x80, 0xfa, 0x09, 0x04, 0x00, 0x00, 0x02, 0xff, 0x5d
    .byte 0x01, 0x00, 0x11, 0x21, 0x00, 0x01, 0x01, 0x25, 0x83, 0x14, 0x00, 0x00, 0x00, 0x00, 0x13, 0x03
    .byte 0x08, 0x00, 0x00, 0x07, 0x05, 0x83, 0x03, 0x20, 0x00, 0x04, 0x07, 0x05, 0x03, 0x03, 0x20, 0x00
    .byte 0x06, 0x09, 0x04, 0x01, 0x00, 0x00, 0xff, 0x00, 0x00, 0x00

.section .usb_config_1,"a",%progbits
.global usb_configuration_1
usb_configuration_1:
    .byte 0x09, 0x02, 0xb6, 0x00, 0x04, 0x01, 0x00, 0x80, 0xfa, 0x09, 0x04, 0x00, 0x00, 0x02, 0xff, 0x5d
    .byte 0x01, 0x00, 0x11, 0x21, 0x00, 0x01, 0x01, 0x25, 0x83, 0x14, 0x00, 0x00, 0x00, 0x00, 0x13, 0x03
    .byte 0x08, 0x00, 0x00, 0x07, 0x05, 0x83, 0x03, 0x20, 0x00, 0x04, 0x07, 0x05, 0x03, 0x03, 0x20, 0x00
    .byte 0x06, 0x09, 0x04, 0x01, 0x00, 0x00, 0xff, 0x00, 0x00, 0x00, 0x08, 0x0b, 0x02, 0x02, 0x01, 0x00
    .byte 0x00, 0x00, 0x09, 0x04, 0x02, 0x00, 0x01, 0x01, 0x01, 0x00, 0x00, 0x09, 0x24, 0x01, 0x00, 0x01
    .byte 0x2b, 0x00, 0x01, 0x03, 0x0c, 0x24, 0x02, 0x01, 0x01, 0x01, 0x00, 0x02, 0x00, 0x00, 0x00, 0x00
    .byte 0x0d, 0x24, 0x06, 0x02, 0x01, 0x02, 0x03, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x09, 0x24, 0x03
    .byte 0x03, 0x02, 0x03, 0x00, 0x02, 0x00, 0x07, 0x05, 0x04, 0x03, 0x40, 0x00, 0x08, 0x09, 0x04, 0x03
    .byte 0x00, 0x00, 0x01, 0x02, 0x00, 0x00, 0x09, 0x04, 0x03, 0x01, 0x02, 0x01, 0x02, 0x00, 0x00, 0x07
    .byte 0x24, 0x01, 0x01, 0x00, 0x01, 0x00, 0x0b, 0x24, 0x02, 0x01, 0x02, 0x02, 0x10, 0x01, 0x80, 0xbb
    .byte 0x00, 0x07, 0x05, 0x05, 0x05, 0x00, 0x02, 0x04, 0x07, 0x25, 0x01, 0x00, 0x00, 0x00, 0x00, 0x07
    .byte 0x05, 0x85, 0x11, 0x04, 0x00, 0x0d

.section .usb_config_2,"a",%progbits
.global usb_configuration_2
usb_configuration_2:
    .byte 0x09, 0x02, 0x09, 0x01, 0x05, 0x01, 0x00, 0x80, 0xfa, 0x09, 0x04, 0x00, 0x00, 0x02, 0xff, 0x5d
    .byte 0x01, 0x00, 0x11, 0x21, 0x00, 0x01, 0x01, 0x25, 0x83, 0x14, 0x00, 0x00, 0x00, 0x00, 0x13, 0x03
    .byte 0x08, 0x00, 0x00, 0x07, 0x05, 0x83, 0x03, 0x20, 0x00, 0x04, 0x07, 0x05, 0x03, 0x03, 0x20, 0x00
    .byte 0x06, 0x09, 0x04, 0x01, 0x00, 0x00, 0xff, 0x00, 0x00, 0x00, 0x08, 0x0b, 0x02, 0x03, 0x01, 0x00
    .byte 0x00, 0x00, 0x09, 0x04, 0x02, 0x00, 0x01, 0x01, 0x01, 0x00, 0x00, 0x0a, 0x24, 0x01, 0x00, 0x01
    .byte 0x4c, 0x00, 0x02, 0x03, 0x04, 0x0c, 0x24, 0x02, 0x01, 0x01, 0x01, 0x00, 0x02, 0x00, 0x00, 0x00
    .byte 0x00, 0x0d, 0x24, 0x06, 0x02, 0x01, 0x02, 0x03, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x09, 0x24
    .byte 0x03, 0x03, 0x02, 0x03, 0x00, 0x02, 0x00, 0x0c, 0x24, 0x02, 0x04, 0x01, 0x02, 0x00, 0x01, 0x00
    .byte 0x00, 0x00, 0x00, 0x0b, 0x24, 0x06, 0x05, 0x04, 0x02, 0x00, 0x02, 0x00, 0x00, 0x00, 0x09, 0x24
    .byte 0x03, 0x06, 0x01, 0x01, 0x00, 0x05, 0x00, 0x07, 0x05, 0x04, 0x03, 0x40, 0x00, 0x08, 0x09, 0x04
    .byte 0x03, 0x00, 0x00, 0x01, 0x02, 0x00, 0x00, 0x09, 0x04, 0x03, 0x01, 0x02, 0x01, 0x02, 0x00, 0x00
    .byte 0x07, 0x24, 0x01, 0x01, 0x00, 0x01, 0x00, 0x0b, 0x24, 0x02, 0x01, 0x02, 0x02, 0x10, 0x01, 0x80
    .byte 0xbb, 0x00, 0x07, 0x05, 0x05, 0x05, 0x00, 0x02, 0x04, 0x07, 0x25, 0x01, 0x00, 0x00, 0x00, 0x00
    .byte 0x07, 0x05, 0x85, 0x11, 0x04, 0x00, 0x0d, 0x09, 0x04, 0x04, 0x00, 0x00, 0x01, 0x02, 0x00, 0x00
    .byte 0x09, 0x04, 0x04, 0x01, 0x01, 0x01, 0x02, 0x00, 0x00, 0x07, 0x24, 0x01, 0x06, 0x00, 0x01, 0x00
    .byte 0x0b, 0x24, 0x02, 0x01, 0x01, 0x02, 0x10, 0x01, 0x80, 0xbb, 0x00, 0x07, 0x05, 0x86, 0x05, 0x00
    .byte 0x02, 0x04, 0x07, 0x25, 0x01, 0x00, 0x00, 0x00, 0x00

.section .tail,"a",%progbits
.global v23_tail_marker
v23_tail_marker:
    .long 0x00010001, 0x00000001
