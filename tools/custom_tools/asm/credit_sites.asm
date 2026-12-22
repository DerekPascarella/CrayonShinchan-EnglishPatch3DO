        .arm
        .text

        .equ    english_credit_load, 0x15140

        .org    0x49138 - 0x49138
gensaku_x_49138:
        mov     r1, #0x6A0000

        .org    0x49148 - 0x49138
gensaku_y_49148:
        mov     r0, #0x6A0000

        .org    0x49158 - 0x49138
cast_x_49158:
        mov     r0, #0x7D0000

        .org    0x49168 - 0x49138
cast_y_49168:
        mov     r0, #0x340000

        .org    0x49178 - 0x49138
sin_x_49178:
        mov     r0, #0x430000

        .org    0x49188 - 0x49138
sin_y_49188:
        mov     r0, #0x6E0000

        .org    0x49198 - 0x49138
mama_papa_x_49198:
        mov     r1, #0x470000

        .org    0x491A8 - 0x49138
mama_papa_y_491A8:
        mov     r0, #0x650000

        .org    0x491B8 - 0x49138
shiro_x_491B8:
        mov     r1, #0x530000

        .org    0x491C8 - 0x49138
shiro_y_491C8:
        mov     r0, #0x700000

        .org    0x491D8 - 0x49138
masa_kaza_x_491D8:
        mov     r1, #0x4C0000

        .org    0x491E8 - 0x49138
masa_kaza_y_491E8:
        mov     r1, #0x650000

        .org    0x491F8 - 0x49138
nene_mama_x_491F8:
        mov     r0, #0x370000

        .org    0x49208 - 0x49138
nene_mama_y_49208:
        mov     r1, #0x630000

        .org    0x49218 - 0x49138
yosi_matu_x_49218:
        mov     r0, #0x260000

        .org    0x49228 - 0x49138
yosi_matu_y_49228:
        mov     r0, #0x650000

        .org    0x49238 - 0x49138
pazu_mask_x_49238:
        mov     r0, #0x240000

        .org    0x49248 - 0x49138
pazu_mask_y_49248:
        mov     r0, #0x650000

        .org    0x49258 - 0x49138
staff_x_49258:
        mov     r1, #0x8E0000

        .org    0x49268 - 0x49138
staff_y_49268:
        mov     r0, #0x340000

        .org    0x49278 - 0x49138
puro_x_49278:
        mov     r1, #0x470000

        .org    0x49288 - 0x49138
puro_y_49288:
        mov     r0, #0x680000

        .org    0x49298 - 0x49138
derecta_x_49298:
        mov     r0, #0x740000

        .org    0x492A8 - 0x49138
derecta_y_492A8:
        mov     r1, #0x680000

        .org    0x492B8 - 0x49138
game_x_492B8:
        mov     r0, #0x6A0000

        .org    0x492C8 - 0x49138
game_y_492C8:
        mov     r0, #0x6A0000

        .org    0x492D8 - 0x49138
main_x_492D8:
        mov     r1, #0x6A0000

        .org    0x492E8 - 0x49138
main_y_492E8:
        mov     r0, #0x6A0000

        .org    0x492F8 - 0x49138
ivent_x_492F8:
        mov     r1, #0x680000

        .org    0x49308 - 0x49138
ivent_y_49308:
        mov     r1, #0x680000

        .org    0x49318 - 0x49138
gura_x_49318:
        mov     r0, #0x690000

        .org    0x49328 - 0x49138
gura_y_49328:
        mov     r1, #0x530000

        .org    0x49338 - 0x49138
music_x_49338:
        mov     r0, #0x710000

        .org    0x49348 - 0x49138
music_y_49348:
        mov     r1, #0x5D0000

        .org    0x49358 - 0x49138
thanks_x_49358:
        mov     r0, #0x580000

        .org    0x49368 - 0x49138
thanks_y_49368:
        mov     r0, #0x550000

        .org    0x49388 - 0x49138
bandai_y_49388:
        mov     r0, #0x5F0000

        .org    0x49398 - 0x49138
credits_loaded_49398:
        b       english_credit_load

        .org    0x49500 - 0x49138
credits_end_49500:
        teq     r0, #0x13

        .org    0x49524 - 0x49138
credits_end_49524:
        teq     r0, #0x13

        .org    0x495F4 - 0x49138
credits_hide_495F4:
        cmp     r9, #0x14

        .org    0x49670 - 0x49138
credits_last_49670:
        teq     r0, #0x13

        .org    0x4A1A8 - 0x49138
credits_fade_4A1A8:
        cmp     r0, #0x12

        .org    0x4A1C4 - 0x49138
credits_fade_4A1C4:
        teq     r0, #0x13

        .org    0x4A1FC - 0x49138
credits_fade_4A1FC:
        cmp     r0, #0x12

        .org    0x4A218 - 0x49138
credits_fade_4A218:
        teq     r0, #0x13

        .org    0x4A250 - 0x49138
credits_fade_4A250:
        teq     r0, #0x13

        .org    0x4A26C - 0x49138
credits_fade_4A26C:
        cmp     r0, #0x12

        .org    0x4A5AC - 0x49138
credits_draw_4A5AC:
        cmp     r9, #0x14

