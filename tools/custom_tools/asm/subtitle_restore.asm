        .arm
        .text

        .equ    save_copy, 0x4D2F8

        .equ    SUB_LINE, 0x00
        .equ    SUB_SAVE_AFTER, 0x30

        .equ    SAVE_ADDR, 0x04
        .equ    SAVE_COLS, 0x08
        .equ    SAVE_ROWS, 0x0C
        .equ    SAVE_STRIDE, 0x10
        .equ    SAVE_LINE, 0x14
        .equ    SAVE_DATA, 0x18

subtitle_restore:
        stmdb   sp!, {r4-r9, r11, lr}
        mov     r11, #0
        mov     r6, #0
        mov     r7, #0
        ldr     r3, [r4, #SUB_SAVE_AFTER]
scan:
        ldr     r9, [r8, #SAVE_ADDR]
        add     r2, r8, #SAVE_DATA
        ldr     r12, [r8, #SAVE_ROWS]
scan_row:
        mov     r0, r9
        ldr     r1, [r8, #SAVE_COLS]
scan_word:
        ldr     lr, [r2, r3]
        ldr     r5, [r2], #4
        cmp     lr, r5
        beq     scan_next
        cmp     r11, #0
        bne     scan_fix
        add     r6, r6, #1
        ldr     r5, [r0]
        cmp     r5, lr
        addeq   r7, r7, #1
        b       scan_next
scan_fix:
        ldr     r5, [r0]
        cmp     r5, lr
        ldreq   r5, [r2, #-4]
        streq   r5, [r0]
scan_next:
        add     r0, r0, #4
        subs    r1, r1, #1
        bne     scan_word
        ldr     r5, [r8, #SAVE_STRIDE]
        add     r9, r9, r5
        subs    r12, r12, #1
        bne     scan_row
        cmp     r11, #0
        bne     restore_clear
        rsb     r6, r6, r6, lsl #3
        cmp     r6, r7, lsl #3
        movle   r11, #1
        ble     scan
restore_clear:
        mov     r0, #0
        str     r0, [r8, #SAVE_ADDR]
        ldmia   sp!, {r4-r9, r11, pc}

save_after:
        ldr     r0, [r8, #SAVE_LINE]
        cmn     r0, #1
        movne   pc, lr
        stmdb   sp!, {lr}
        ldr     r1, [r4, #SUB_SAVE_AFTER]
        add     r1, r1, r8
        add     r1, r1, #SAVE_DATA
        bl      save_copy
        ldr     r0, [r4, #SUB_LINE]
        str     r0, [r8, #SAVE_LINE]
        ldmia   sp!, {pc}
