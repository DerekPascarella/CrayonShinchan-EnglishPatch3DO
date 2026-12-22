        .arm
        .text

        .equ    define_sample_hook, 0x14E94
        .equ    play_voice_hook, 0x14FB0
        .equ    play_sound_hook, 0x14F4C
        .equ    display_screen_hook, 0x15038
        .equ    draw_screen_cels_hook, 0x1506C
        .equ    get_pixel_address_hook, 0x150B4

        .org    0x1D588 - 0x1D588
define_sample_1D588:
        bl      define_sample_hook

        .org    0x1D5B8 - 0x1D588
play_sound_1D5B8:
        b       play_sound_hook

        .org    0x1D790 - 0x1D588
play_voice_1D790:
        b       play_voice_hook

        .org    0x4BA2C - 0x1D588
get_pixel_address_4BA2C:
        b       get_pixel_address_hook

        .org    0x4BA3C - 0x1D588
draw_screen_cels_4BA3C:
        b       draw_screen_cels_hook

        .org    0x4BA4C - 0x1D588
display_screen_4BA4C:
        b       display_screen_hook
