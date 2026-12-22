        .arm
        .text

        .equ    glyphs_gone, 0x4FFDC
        .equ    subtitle_restore, 0x4C6E0

        .equ    SAVE_ADDR, 0x04

restore_if_needed:
        ldr     r0, [r8, #SAVE_ADDR]
        cmp     r0, #0
        moveq   pc, lr
        stmdb   sp!, {lr}
        bl      glyphs_gone
        bleq    subtitle_restore
        mov     r0, #0
        str     r0, [r8, #SAVE_ADDR]
        ldmia   sp!, {pc}
