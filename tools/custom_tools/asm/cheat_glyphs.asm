        .arm
        .text

        .equ    DrawScreenCels, 0x4BA3C

        .equ    SUB_GLYPHS, 0x14
        .equ    SUB_CCBS, 0x18
        .equ    SUB_PLUT, 0x1C

        .equ    LINE_COUNT, 0x04
        .equ    LINE_GLYPHS, 0x18

        .equ    CCB_LAST, 0x40000000
        .equ    CCB_SIZE, 0x44

cheat_glyphs:
        ldr     r7, [r6, #LINE_COUNT]
        add     r6, r6, #LINE_GLYPHS
        ldr     r11, [r4, #SUB_CCBS]
        add     r11, r4, r11
        ldr     r1, [r4, #SUB_GLYPHS]
        add     r1, r4, r1
        ldr     r2, [r4, #SUB_PLUT]
        add     r2, r4, r2
        mov     r5, r11
glyph_next:
        ldr     r3, [r6], #4
        mov     r12, r3, lsr #17
        add     r12, r1, r12, lsl #4
        ldr     lr, [r12, #0]
        add     lr, r4, lr
        str     lr, [r5, #0x08]
        str     r2, [r5, #0x0C]
        ldr     lr, [r12, #4]
        str     lr, [r5, #0x34]
        ldr     lr, [r12, #8]
        str     lr, [r5, #0x38]
        mov     lr, r3, lsl #23
        mov     lr, lr, lsr #7
        str     lr, [r5, #0x10]
        mov     lr, r3, lsl #7
        and     lr, lr, #0x00FF0000
        str     lr, [r5, #0x14]
        ldr     lr, [r5, #0x00]
        bic     lr, lr, #CCB_LAST
        subs    r7, r7, #1
        orreq   lr, lr, #CCB_LAST
        str     lr, [r5, #0x00]
        add     lr, r5, #CCB_SIZE
        str     lr, [r5, #0x04]
        mov     r5, lr
        bne     glyph_next
        ldr     r0, [sp]
        mov     r1, r11
        bl      DrawScreenCels
        ldmia   sp!, {r0, r9, r11, pc}
