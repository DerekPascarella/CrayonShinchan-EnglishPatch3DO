        .arm
        .text

        .equ    LoadMergedFile, 0x4D640
        .equ    DefineSample, 0x4D8FC
        .equ    cheat_draw, 0x670C
        .equ    subtitle_restore, 0x4C6E0
        .equ    GetPixelAddressBody, 0x4BA30
        .equ    GetPixelAddressLiteral, 0x4BA38
        .equ    PlaySoundBody, 0x1D5BC
        .equ    PlayVoiceBody, 0x1D794
        .equ    DisplayScreenBody, 0x4BA50
        .equ    DrawScreenCelsBody, 0x4BA40
        .equ    DrawScreenCelsLiteral, 0x4BA48
        .equ    CurrentSoundSet, 0x50ED8
        .equ    SoundSets, 0x52A14
        .equ    GrafBaseLiteral, 0x4BA58

        .equ    SUB_LINE, 0x00
        .equ    SUB_TIMER, 0x04
        .equ    SUB_START, 0x08
        .equ    SUB_NAMES, 0x0C
        .equ    SUB_LINES, 0x10
        .equ    SUB_SLOTS, 0x20
        .equ    SUB_NAME_COUNT, 0x24
        .equ    SUB_SAVE0, 0x28
        .equ    SUB_SAVE1, 0x2C

        .equ    SUB_PLAY_SLOT, 0x40
        .equ    SUB_BASE, 0x44
        .equ    SUB_BGM_OWN, 0x58

        .equ    SECOND_PLAYER_SLOT, 0x46

        .equ    SAVE_KEY, 0x00
        .equ    SAVE_ADDR, 0x04

subtitle_data_14E40:
        .word   0

load_subtitles_14E58:
        ldr     r0, subtitle_data_14E40
        cmp     r0, #1
        movhi   pc, lr
        moveq   r0, #0
        moveq   pc, lr
        stmdb   sp!, {lr}
        adr     r0, subtitle_file
        mov     r1, #0x40000
        bl      LoadMergedFile
        cmp     r0, #0
        ldrne   r0, [r0, #8]
        ldrne   r0, [r0, #8]
        cmpne   r0, #0
        moveq   r1, #1
        movne   r1, r0
        adr     r2, subtitle_data_14E40
        str     r1, [r2]
        ldrne   r2, image_base_14FAC
        strne   r2, [r0, #SUB_BASE]
        ldmia   sp!, {pc}

define_sample_hook:
        stmdb   sp!, {r0, r4, r7, lr}
        bl      DefineSample
        ldr     r4, [sp]
        str     r0, [sp]
        bl      load_subtitles_14E58
        cmp     r0, #0
        beq     define_done
        add     r3, r5, r6
        ldr     r1, [r0, #SUB_PLAY_SLOT]
        cmp     r1, r3
        mvneq   r1, #0
        streq   r1, [r0, #SUB_LINE]
        ldr     r1, [r0, #SUB_NAME_COUNT]
        ldr     r2, [r0, #SUB_NAMES]
        add     r2, r0, r2
        ldr     r7, [r4]
define_next:
        subs    r1, r1, #1
        bmi     define_none
        ldr     lr, [r2]
        cmp     lr, r7
        bne     define_skip
        mov     r3, #0
define_compare:
        ldrb    r12, [r4, r3]
        ldrb    lr, [r2, r3]
        cmp     r12, lr
        bne     define_skip
        cmp     r12, #0
        beq     define_found
        add     r3, r3, #1
        cmp     r3, #12
        blt     define_compare
define_skip:
        add     r2, r2, #16
        b       define_next
define_none:
        mov     r12, #0xFF
        b       define_store
define_found:
        ldr     r12, [r2, #12]
define_store:
        add     r3, r5, r6
        cmp     r3, #256
        bhs     define_done
        tst     r12, #0x100
        cmpne   r3, #SECOND_PLAYER_SLOT
        addhs   r12, r12, #1
        ldr     r1, [r0, #SUB_SLOTS]
        add     r1, r0, r1
        strb    r12, [r1, r3]
define_done:
        ldmia   sp!, {r0, r4, r7, pc}

play_sound_hook:
        stmdb   sp!, {r0-r3, lr}
        bl      subtitle_play
        ldmia   sp!, {r0-r3, lr}
        mov     r12, sp
        b       PlaySoundBody

        .org    0x16C
image_base_14FAC:
        .word   0

play_voice_hook:
        stmdb   sp!, {r0-r3, lr}
        bl      subtitle_play
        ldmia   sp!, {r0-r3, lr}
        mov     r12, sp
        b       PlayVoiceBody

subtitle_play:
        mov     r12, r0
        ldr     r0, subtitle_data_14E40
        cmp     r0, #1
        movls   pc, lr
        ldr     r3, image_base_14FAC
        ldr     r2, current_set_offset
        ldr     r2, [r3, r2]
        ldr     r1, sound_sets_offset
        add     r1, r3, r1
        ldr     r1, [r1, r2, lsl #2]
        add     r1, r1, r12, lsl #4
        ldr     r1, [r1]
        cmp     r1, #256
        movhs   pc, lr
        ldr     r2, [r0, #SUB_SLOTS]
        add     r2, r0, r2
        ldrb    r3, [r2, r1]
        cmp     r3, #0xFF
        moveq   pc, lr
        str     r1, [r0, #SUB_PLAY_SLOT]
        ldr     r2, [r0, #SUB_LINES]
        add     r2, r0, r2
        ldr     r2, [r2, r3, lsl #2]
        ldr     r2, [r0, r2]
        mov     r1, r3
        mov     r3, #0
        stmia   r0, {r1-r3}
        str     r3, [r0, #SUB_BGM_OWN]
        mov     pc, lr

display_screen_hook:
        stmdb   sp!, {r0, r1, r4-r8, lr}
        adr     r12, subtitle_raise
        ldr     r5, [r12]
        mov     lr, #0
        str     lr, [r12]
        ldr     r4, subtitle_data_14E40
        cmp     r4, #1
        blhi    cheat_draw
        ldmia   sp!, {r0, r1, r4-r8, lr}
        ldr     r2, image_base_14FAC
        ldr     r3, graf_base_literal_offset
        ldr     r2, [r2, r3]
        b       DisplayScreenBody

draw_screen_cels_hook:
        cmp     r1, #0
        beq     draw_screen_cels_body
        ldr     r2, [r1, #0x3C]
        ldr     r3, [r1, #0x40]
        cmp     r2, #171
        cmpeq   r3, #30
        moveq   r2, #1
        beq     draw_screen_cels_flag
        cmp     r2, #208
        cmpeq   r3, #81
        bne     draw_screen_cels_body
        mov     r2, #4
draw_screen_cels_flag:
        adr     r3, subtitle_raise
        str     r2, [r3]
draw_screen_cels_body:
        ldr     r2, image_base_14FAC
        ldr     r3, draw_literal_offset
        ldr     r2, [r2, r3]
        b       DrawScreenCelsBody

get_pixel_address_hook:
        stmdb   sp!, {r0-r2, r4, r8, lr}
        ldr     r4, subtitle_data_14E40
        cmp     r4, #1
        bls     get_pixel_address_pass
        mov     r1, #0
        mov     r2, #0
        bl      get_pixel_address_body
        ldr     r8, [r4, #SUB_SAVE0]
        add     r8, r4, r8
        ldr     r1, [r8, #SAVE_KEY]
        cmp     r1, r0
        ldrne   r8, [r4, #SUB_SAVE1]
        addne   r8, r4, r8
        ldrne   r1, [r8, #SAVE_KEY]
        cmpne   r1, r0
        bne     get_pixel_address_pass
        ldr     r1, [r8, #SAVE_ADDR]
        cmp     r1, #0
        blne    subtitle_restore
get_pixel_address_pass:
        ldmia   sp!, {r0-r2, r4, r8, lr}
get_pixel_address_body:
        ldr     r3, image_base_14FAC
        ldr     r12, get_pixel_literal_offset
        ldr     r3, [r3, r12]
        b       GetPixelAddressBody

subtitle_raise:
        .word   0
subtitle_file:
        .asciz  "SINArt/Subtitles"
        .align  2
current_set_offset:
        .word   CurrentSoundSet
sound_sets_offset:
        .word   SoundSets
graf_base_literal_offset:
        .word   GrafBaseLiteral
draw_literal_offset:
        .word   DrawScreenCelsLiteral
get_pixel_literal_offset:
        .word   GetPixelAddressLiteral

        .include "credits.asm"
