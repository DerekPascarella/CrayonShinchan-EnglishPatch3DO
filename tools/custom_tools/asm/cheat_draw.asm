        .arm
        .text

        .equ    subtitle_frame, 0x1D95C
        .equ    cheat_glyphs, 0x4DE98

        .equ    SUB_LINES, 0x10
        .equ    SUB_BASE, 0x44
        .equ    SUB_CHEAT_FIRST, 0x7C
        .equ    SUB_CHEAT_MODE, 0x80
        .equ    SUB_CHEAT_LEFT, 0x84

        .equ    GAME_STATE, 0xCD4
        .equ    STATE_MATCH, 8
        .equ    MODE_OFF, 3
        .equ    OFF_LINE, 6
        .equ    TWO_LEFT, 120
        .equ    ONE_LEFT, 60

cheat_draw:
        stmdb   sp!, {r0, r9, r11, lr}
        bl      subtitle_frame
        ldr     r6, [r4, #SUB_BASE]
        add     r6, r6, #0x50000
        ldr     r1, [r6, #GAME_STATE]
        cmp     r1, #STATE_MATCH
        movne   r1, #0
        strne   r1, [r4, #SUB_CHEAT_MODE]
        strne   r1, [r4, #SUB_CHEAT_LEFT]
        bne     draw_done
        ldr     r1, [r4, #SUB_CHEAT_MODE]
        ldr     r2, [r4, #SUB_CHEAT_LEFT]
        cmp     r1, #0
        cmpne   r2, #0
        beq     draw_done
        mov     r3, #OFF_LINE
        cmp     r1, #MODE_OFF
        beq     draw_line
        sub     r3, r1, #1
        add     r3, r3, r3, lsl #1
        cmp     r2, #TWO_LEFT
        addle   r3, r3, #1
        cmp     r2, #ONE_LEFT
        addle   r3, r3, #1
draw_line:
        ldr     r1, [r4, #SUB_CHEAT_FIRST]
        add     r3, r3, r1
        ldr     r6, [r4, #SUB_LINES]
        add     r6, r4, r6
        ldr     r6, [r6, r3, lsl #2]
        add     r6, r4, r6
        b       cheat_glyphs
draw_done:
        ldmia   sp!, {r0, r9, r11, pc}
