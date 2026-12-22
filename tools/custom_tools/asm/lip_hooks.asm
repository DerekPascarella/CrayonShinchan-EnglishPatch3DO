        .arm
        .text

        .equ    lip_entry, 0x4B4E8

        .org    0x21238 - 0x21238
animator_21238:
        b       lip_entry
