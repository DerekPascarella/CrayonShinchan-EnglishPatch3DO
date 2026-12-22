        .arm
        .text

        .equ    cheat_input, 0x4F2C8

        .org    0x1F7C - 0x1F7C
read_pads_1F7C:
        bl      cheat_input
