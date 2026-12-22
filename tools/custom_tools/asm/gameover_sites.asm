        .arm
        .text

        .org    0x40CE0 - 0x40CE0
over1_x_40CE0:
        mov     r1, #0x290000

        .org    0x40D04 - 0x40CE0
over2_x_40D04:
        mov     r0, #0x490000

        .org    0x40D28 - 0x40CE0
over3_x_40D28:
        mov     r0, #0x690000

        .org    0x40D4C - 0x40CE0
over4_x_40D4C:
        mov     r0, #0x890000

        .org    0x40D70 - 0x40CE0
over5_x_40D70:
        mov     r0, #0xA90000

        .org    0x40D94 - 0x40CE0
over6_x_40D94:
        mov     r0, #0xC90000

        .org    0x40DB8 - 0x40CE0
over7_x_40DB8:
        mov     r1, #0xE90000
