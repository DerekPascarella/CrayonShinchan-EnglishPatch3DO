        .arm
        .text

        .equ    INTRO_START, 0x19

        .org    0x370F0 - 0x370F0
intro_start_370F0:
        teq     r0, #INTRO_START
