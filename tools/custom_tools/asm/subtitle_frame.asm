        .arm
        .text

        .equ    get_pixel_address_body, 0x15104
        .equ    DrawScreenCels, 0x4BA3C
        .equ    subtitle_tick, 0x4F770
        .equ    save_copy, 0x4D2F8
        .equ    restore_if_needed, 0x3617C
        .equ    intact_check, 0x4324
        .equ    save_after, 0x4C784

        .equ    SUB_LINE, 0x00
        .equ    SUB_LINES, 0x10
        .equ    SUB_GLYPHS, 0x14
        .equ    SUB_CCBS, 0x18
        .equ    SUB_PLUT, 0x1C
        .equ    SUB_SAVE0, 0x28
        .equ    SUB_SAVE1, 0x2C
        .equ    SUB_SAVE_AFTER, 0x30
        .equ    SUB_SAVE_LAST, 0x34
        .equ    SUB_BASE, 0x44
        .equ    SUB_RAISE, 0x5C

        .equ    SAVE_KEY, 0x00
        .equ    SAVE_ADDR, 0x04
        .equ    SAVE_COLS, 0x08
        .equ    SAVE_ROWS, 0x0C
        .equ    SAVE_STRIDE, 0x10
        .equ    SAVE_LINE, 0x14
        .equ    SAVE_DATA, 0x18

        .equ    LINE_COUNT, 0x04
        .equ    LINE_X, 0x08
        .equ    LINE_COLS, 0x0C
        .equ    LINE_Y, 0x10
        .equ    LINE_ROWS, 0x14
        .equ    LINE_GLYPHS, 0x18
        .equ    LINE_FIXED, 0x8000

subtitle_frame:
        stmdb   sp!, {r0, r5, r9, r11, lr}
        bl      subtitle_tick
        ldr     r0, [sp]
        ldr     r1, [r4, #SUB_LINE]
        cmp     r1, #0
        bge     frame_active
frame_idle:
        ldr     r1, [r4, #SUB_SAVE0]
        add     r1, r4, r1
        ldr     r1, [r1, #SAVE_ADDR]
        ldr     r2, [r4, #SUB_SAVE1]
        add     r2, r4, r2
        ldr     r2, [r2, #SAVE_ADDR]
        orrs    r1, r1, r2
        beq     frame_done
frame_active:
        mov     r1, #0
        mov     r2, #0
        bl      get_pixel_address_body
        mov     r6, r0
        ldr     r0, [sp]
        mov     r1, #0
        mov     r2, #2
        bl      get_pixel_address_body
        sub     r7, r0, r6
        ldr     r8, [r4, #SUB_SAVE0]
        add     r8, r4, r8
        ldr     r9, [r4, #SUB_SAVE1]
        add     r9, r4, r9
        ldr     r0, [r8, #SAVE_KEY]
        cmp     r0, r6
        beq     slot_found
        ldr     r0, [r9, #SAVE_KEY]
        cmp     r0, r6
        moveq   r8, r9
        beq     slot_found
        ldr     r0, [r4, #SUB_SAVE_LAST]
        add     r0, r4, r0
        cmp     r0, r8
        moveq   r8, r9
        str     r6, [r8, #SAVE_KEY]
        mov     r0, #0
        str     r0, [r8, #SAVE_ADDR]
slot_found:
        sub     r0, r8, r4
        str     r0, [r4, #SUB_SAVE_LAST]
        ldr     r5, [r4, #SUB_LINE]
        cmp     r5, #0
        blt     frame_clear
        ldr     r6, [r4, #SUB_LINES]
        add     r6, r4, r6
        ldr     r6, [r6, r5, lsl #2]
        add     r6, r4, r6
        ldr     r9, [sp, #4]
        ldr     r0, [r4, #SUB_BASE]
        add     r0, r0, #0x50000
        ldr     r1, [r0, #0xCD4]
        sub     r1, r1, #0xA
        cmp     r1, #9
        moveq   r1, #0
        cmp     r1, #4
        orrls   r9, r9, #4
        ldr     r1, [r0, #0xEF8]
        cmp     r1, #0
        orrne   r9, r9, #2
        add     r9, r4, r9, lsl #2
        ldr     r9, [r9, #SUB_RAISE]
        ldr     r0, [r6, #LINE_Y]
        tst     r0, #LINE_FIXED
        bicne   r0, r0, #LINE_FIXED
        movne   r9, #0
        sub     r0, r0, r9
        mov     r0, r0, lsr #1
        mul     r1, r0, r7
        ldr     r0, [r8, #SAVE_KEY]
        add     r1, r1, r0
        ldr     r0, [r6, #LINE_X]
        add     r1, r1, r0, lsl #2
        ldr     r0, [r8, #SAVE_ADDR]
        cmp     r0, #0
        beq     frame_fresh
        cmp     r0, r1
        ldreq   r0, [r8, #SAVE_LINE]
        cmpeq   r0, r5
        mov     r5, r1
        bne     frame_replace
        bl      intact_check
        beq     frame_glyphs
frame_replace:
        bl      restore_if_needed
        mov     r1, r5
frame_fresh:
        mvn     r0, #0
        str     r0, [r8, #SAVE_LINE]
        str     r1, [r8, #SAVE_ADDR]
        str     r7, [r8, #SAVE_STRIDE]
        ldr     r0, [r6, #LINE_COLS]
        str     r0, [r8, #SAVE_COLS]
        ldr     r0, [r6, #LINE_ROWS]
        str     r0, [r8, #SAVE_ROWS]
        add     r1, r8, #SAVE_DATA
        bl      save_copy
frame_glyphs:
        ldr     r7, [r6, #LINE_COUNT]
        add     r6, r6, #LINE_GLYPHS
        ldr     r11, [r4, #SUB_CCBS]
        add     r11, r4, r11
        ldr     r1, [r4, #SUB_GLYPHS]
        add     r1, r4, r1
        ldr     r2, [r4, #SUB_PLUT]
        add     r2, r4, r2
        mov     r9, r9, lsl #16
        mov     r5, r11
draw_glyph:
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
        mov     lr, r3, lsr #9
        and     lr, lr, #0xFF
        mov     lr, lr, lsl #16
        sub     lr, lr, r9
        str     lr, [r5, #0x14]
        ldr     lr, [r5, #0x00]
        bic     lr, lr, #0x40000000
        subs    r7, r7, #1
        orreq   lr, lr, #0x40000000
        str     lr, [r5, #0x00]
        add     lr, r5, #0x44
        str     lr, [r5, #0x04]
        mov     r5, lr
        bne     draw_glyph
        ldr     r0, [sp]
        mov     r1, r11
        bl      DrawScreenCels
        bl      save_after
        b       frame_done
frame_clear:
        bl      restore_if_needed
frame_done:
        ldmia   sp!, {r0, r5, r9, r11, pc}
