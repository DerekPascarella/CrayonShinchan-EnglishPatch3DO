        .arm
        .text

        .equ    ReadPads, 0x5A78
        .equ    cheat_fire, 0x36118
        .equ    SubtitleData, 0x14E40

        .equ    SUB_NOW, 0x3C
        .equ    SUB_BASE, 0x44
        .equ    SUB_CHEAT_MODE, 0x80
        .equ    SUB_CHEAT_LEFT, 0x84
        .equ    SUB_CHEAT_LAST, 0x88

        .equ    STORY_MODE, 0xEF0
        .equ    PAUSED, 0xCD0
        .equ    PAD_HELD, 0xB08
        .equ    PAD_PRESSED, 0xB00

        .equ    COMBO_KEYS, 0xFE000000
        .equ    KEYS_ABC, 0x0E000000
        .equ    KEYS_DPAD, 0xF0000000
        .equ    KEY_UP, 0x40000000
        .equ    KEY_DOWN, 0x80000000
        .equ    KEY_LEFT, 0x10000000
        .equ    COUNTDOWN, 180
        .equ    MAX_STEP, 8

cheat_input:
        stmdb   sp!, {r4-r8, lr}
        bl      ReadPads
        adr     r0, cheat_input
        ldr     r1, subtitle_data_delta
        ldr     r4, [r0, -r1]
        cmp     r4, #1
        bls     input_done
        ldr     r8, [r4, #SUB_BASE]
        add     r5, r8, #0x50000
        ldr     r0, [r5, #STORY_MODE]
        cmp     r0, #0
        bne     input_done
        ldr     r6, [r4, #SUB_NOW]
        ldr     r7, [r4, #SUB_CHEAT_LAST]
        str     r6, [r4, #SUB_CHEAT_LAST]
        sub     r7, r6, r7
        cmp     r7, #MAX_STEP
        movhi   r7, #MAX_STEP
        ldr     r0, [r5, #PAUSED]
        cmp     r0, #0
        bne     input_done
        ldr     r0, [r4, #SUB_CHEAT_LEFT]
        subs    r0, r0, r7
        movmi   r0, #0
        str     r0, [r4, #SUB_CHEAT_LEFT]
        ldr     r0, [r5, #PAD_HELD]
        and     r1, r0, #COMBO_KEYS
        and     r2, r1, #KEYS_ABC
        cmp     r2, #KEYS_ABC
        bne     cheat_fire
        ldr     r2, [r5, #PAD_PRESSED]
        tst     r2, r1
        beq     cheat_fire
        and     r1, r1, #KEYS_DPAD
        mov     r0, #1
        cmp     r1, #KEY_UP
        movne   r0, #2
        cmpne   r1, #KEY_DOWN
        movne   r0, #3
        cmpne   r1, #KEY_LEFT
        bne     cheat_fire
        mov     r1, #COUNTDOWN
        str     r0, [r4, #SUB_CHEAT_MODE]
        str     r1, [r4, #SUB_CHEAT_LEFT]
input_done:
        ldmia   sp!, {r4-r8, pc}

subtitle_data_delta:
        .word   cheat_input - SubtitleData
