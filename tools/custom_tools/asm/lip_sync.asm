        .arm
        .text

        .equ    set_frame, 0x1FA80

        .equ    SUB_LINE, 0x00
        .equ    SUB_START, 0x08
        .equ    SUB_NOW, 0x3C
        .equ    SUB_BASE, 0x44
        .equ    SUB_BGM_SEEN, 0x4C
        .equ    SUB_BGM_START, 0x50
        .equ    LIP_TRACKS, 0x90
        .equ    LIP_POSES, 0x94
        .equ    LIP_ACTIVE, 0x98
        .equ    LIP_SEEN, 0x9C
        .equ    LIP_CURSOR, 0xA0
        .equ    LIP_MASK, 0xA4
        .equ    LIP_ONSET, 0xA8
        .equ    LIP_CACHE, 0xAC
        .equ    LIP_HOLD, 0xCC
        .equ    LIP_CALL, 0xD0
        .equ    LIP_COUNTED, 0xD4
        .equ    LIP_LAST, 0xD8
        .equ    SUB_CHEAT_MODE, 0x80
        .equ    SUB_CHEAT_LEFT, 0x84
        .equ    GAME_STATE, 0xCD4
        .equ    STATE_MATCH, 8
        .equ    FIRST_PLAYER, 0xC48
        .equ    SECOND_PLAYER, 0xC4C
        .equ    SHIN_CHAN, 0

        .equ    GAME_DATA, 0x50000
        .equ    BGM_INDEX, 0xDAC
        .equ    BGM_STATE, 0xDB0
        .equ    BGM_REQUEST, 0xDC8
        .equ    BGM_START, 1
        .equ    BGM_RESTART, 0x20
        .equ    SCENE_TIMERS, 0x1400
        .equ    INTRO_WAIT, 0xD4
        .equ    INTRO_TRACK, 0x23
        .equ    HOLD_LIMIT, 600

        .equ    SLOT_PC, 0x04
        .equ    SLOT_ANIM, 0x0C
        .equ    SLOT_SEQ, 0x10
        .equ    ANIM_FRAMES, 0x0C
        .equ    ANIM_MEMBER, 0x10
        .equ    FRAME_PIXELS, 0x08
        .equ    CCB_FLAGS, 0x00
        .equ    CCB_SOURCE, 0x08
        .equ    CCB_X, 0x10
        .equ    CCB_VDY, 0x24
        .equ    POSE_SIZE, 20
        .equ    POSE_WHO, 0x08
        .equ    POSE_FRAMES, 0x0C
        .equ    POSE_PATTERN, 0x10

lip_code:
        b       lip_slot
        b       lip_tick

lip_tick:
        stmdb   sp!, {r0-r3, lr}
        ldr     r0, [r4, #SUB_BGM_SEEN]
        ldr     r1, [r4, #LIP_SEEN]
        cmp     r0, r1
        beq     tick_events
        str     r0, [r4, #LIP_SEEN]
        mov     r2, #0
        str     r2, [r4, #LIP_MASK]
        str     r2, [r4, #LIP_CACHE]
        str     r2, [r4, #LIP_CACHE + 8]
        str     r2, [r4, #LIP_CACHE + 16]
        str     r2, [r4, #LIP_CACHE + 24]
        cmp     r0, #0
        ldrne   r2, [r4, #LIP_TRACKS]
        addne   r2, r4, r2
        ldrne   r2, [r2, r0, lsl #2]
        str     r2, [r4, #LIP_ACTIVE]
        str     r2, [r4, #LIP_CURSOR]
tick_events:
        ldr     r2, [r4, #LIP_CURSOR]
        cmp     r2, #0
        beq     tick_done
        ldr     r0, [r4, #SUB_NOW]
        ldr     r1, [r4, #SUB_BGM_START]
        sub     r0, r0, r1
tick_next:
        ldr     r3, [r4, r2]
        cmn     r3, #1
        beq     tick_store
        cmp     r0, r3, lsr #16
        blo     tick_store
        mov     r1, r3, lsl #16
        mov     r1, r1, lsr #16
        str     r1, [r4, #LIP_MASK]
        mov     r1, r3, lsr #16
        str     r1, [r4, #LIP_ONSET]
        add     r2, r2, #4
        b       tick_next
tick_store:
        str     r2, [r4, #LIP_CURSOR]
tick_done:
        ldr     r1, [r4, #SUB_BASE]
        add     r1, r1, #GAME_DATA
        ldr     r2, [r1, #BGM_STATE]
        ldr     r3, [r1, #BGM_REQUEST]
        ldr     r12, [r1, #BGM_INDEX]
        ldr     r0, [r4, #LIP_HOLD]
        cmp     r3, #INTRO_TRACK
        bne     hold_idle
        cmp     r2, #2
        beq     hold_idle
        cmp     r12, #INTRO_TRACK
        bne     hold_check
        cmp     r2, #1
        bne     hold_idle
hold_check:
        cmp     r0, #2
        beq     hold_done
        ldr     r3, [r4, #SUB_NOW]
        cmp     r0, #0
        orreq   r0, r3, #1
        streq   r0, [r4, #LIP_HOLD]
        beq     hold_done
        sub     r3, r3, r0
        cmp     r3, #HOLD_LIMIT
        bhs     hold_spent
        add     r1, r1, #SCENE_TIMERS
        ldr     r3, [r1, #INTRO_WAIT]
        sub     r12, r3, #4
        cmp     r12, #2
        bhi     hold_spent
        cmp     r3, #4
        movne   r3, #5
        strne   r3, [r1, #INTRO_WAIT]
        b       hold_done
hold_spent:
        mov     r0, #2
        str     r0, [r4, #LIP_HOLD]
        b       hold_done
hold_idle:
        cmp     r0, #0
        movne   r0, #0
        strne   r0, [r4, #LIP_HOLD]
hold_done:
        ldr     r2, [r4, #SUB_BASE]
        add     r2, r2, #GAME_DATA
        ldr     r0, [r4, #SUB_NOW]
        ldr     r1, [r4, #SUB_LINE]
        ldr     r3, [r2, #BGM_STATE]
        cmp     r3, #BGM_START
        cmpne   r3, #BGM_RESTART
        bne     clock_read
        cmp     r1, #0
        ldrge   r3, [r4, #SUB_START]
        cmpge   r3, #0
        streq   r0, [r4, #LIP_COUNTED]
        b       clock_done
clock_read:
        ldr     r3, [r4, #LIP_COUNTED]
        cmp     r3, #0
        beq     clock_done
        mov     r12, #0
        str     r12, [r4, #LIP_COUNTED]
        ldr     r12, [r4, #SUB_START]
        cmp     r1, #0
        cmpge   r12, r3
        bne     clock_done
        ldr     r12, [r4, #LIP_LAST]
        sub     r12, r0, r12
        sub     r12, r12, #2
        add     r3, r3, r12
        str     r3, [r4, #SUB_START]
clock_done:
        str     r0, [r4, #LIP_LAST]
        ldr     r0, [r4, #SUB_LINE]
        ldr     r3, [r4, #LIP_CALL]
        cmp     r0, r3
        bne     tick_cheat
        ldr     r3, [r2, #FIRST_PLAYER]
        ldr     r12, [r2, #SECOND_PLAYER]
        cmp     r3, #SHIN_CHAN
        movne   r3, #1
        cmp     r12, #SHIN_CHAN
        movne   r12, #1
        cmp     r3, r12
        addne   r0, r0, #1
        addne   r0, r0, r3
        strne   r0, [r4, #SUB_LINE]
tick_cheat:
        ldr     r3, [r2, #GAME_STATE]
        cmp     r3, #STATE_MATCH
        bne     tick_exit
        ldr     r3, [r4, #SUB_CHEAT_MODE]
        ldr     r12, [r4, #SUB_CHEAT_LEFT]
        cmp     r3, #0
        cmpne   r12, #0
        mvnne   r3, #0
        strne   r3, [r4, #SUB_LINE]
tick_exit:
        ldmia   sp!, {r0-r3, pc}

lip_slot:
        stmdb   sp!, {r0, r5-r9, r11, lr}
        ldr     r5, [sp, #32]
        ldr     r6, [sp, #36]
        ldr     r7, [r5, #SLOT_ANIM]
        mov     r1, r5, lsr #2
        and     r1, r1, #3
        add     r1, r4, r1, lsl #3
        ldr     r2, [r1, #LIP_CACHE]
        ldr     r8, [r1, #LIP_CACHE + 4]
        cmp     r2, r7
        beq     slot_pose
        str     r7, [r1, #LIP_CACHE]
        mov     r8, #0
        str     r8, [r1, #LIP_CACHE + 4]
        cmp     r7, #0x40
        blo     slot_done
        cmp     r7, #0x200000
        bhs     slot_done
        ldr     r2, [r7, #ANIM_MEMBER]
        cmp     r2, #0x40
        blo     slot_done
        cmp     r2, #0x200000
        bhs     slot_done
        sub     r2, r2, #0x20
        ldmia   r2, {r2, r3}
        ldr     r9, [r4, #LIP_POSES]
        add     r9, r4, r9
slot_search:
        ldr     r12, [r9]
        cmp     r12, #0
        beq     slot_done
        cmp     r12, r2
        ldreq   r12, [r9, #4]
        cmpeq   r12, r3
        ldreq   r12, [r9, #POSE_FRAMES]
        ldreq   lr, [r7]
        cmpeq   lr, r12, lsr #24
        addne   r9, r9, #POSE_SIZE
        bne     slot_search
        sub     r8, r9, r4
        str     r8, [r1, #LIP_CACHE + 4]
slot_pose:
        cmp     r8, #0
        beq     slot_done
        add     r8, r4, r8
        ldr     r1, [r5, #SLOT_PC]
        ldr     r2, [r5, #SLOT_SEQ]
        add     r1, r1, r1, lsl #1
        ldr     r1, [r2, r1, lsl #2]
        ldr     r2, [r7]
        cmp     r1, r2
        movhs   r1, #0
        cmp     r1, #7
        bhi     slot_done
        ldr     r3, [r8, #POSE_FRAMES]
        mov     r2, #1
        mov     r2, r2, lsl r1
        and     r12, r3, #0xFF0000
        tst     r2, r12, lsr #16
        beq     slot_done
        ldr     r12, [r4, #LIP_MASK]
        ldr     lr, [r8, #POSE_WHO]
        tst     r12, lr
        beq     slot_silent
        ldr     r1, [r4, #SUB_NOW]
        ldr     r2, [r4, #SUB_BGM_START]
        sub     r1, r1, r2
        ldr     r2, [r4, #LIP_ONSET]
        sub     r1, r1, r2
        mov     r1, r1, lsr #3
        and     r1, r1, #7
        mov     r1, r1, lsl #2
        ldr     r2, [r8, #POSE_PATTERN]
        mov     r1, r2, lsr r1
        and     r1, r1, #15
        b       slot_show
slot_silent:
        tst     r2, r3, lsr #8
        andne   r1, r3, #15
slot_show:
        ldr     r2, [r7, #ANIM_FRAMES]
        add     r2, r2, r1, lsl #4
        ldr     r2, [r2, #FRAME_PIXELS]
        ldr     r3, [r6, #CCB_SOURCE]
        cmp     r2, r3
        beq     slot_done
        mov     r0, r7
        mov     r2, r6
        ldr     r8, [r6, #CCB_FLAGS]
        add     r3, r6, #CCB_X
        ldmia   r3, {r5, r7, r9}
        ldr     r11, [r6, #CCB_VDY]
        ldr     r12, [r4, #SUB_BASE]
        add     r12, r12, #(set_frame & 0xFF000)
        add     r12, r12, #(set_frame & 0xFFF)
        mov     lr, pc
        mov     pc, r12
        ldr     r1, [r6, #CCB_FLAGS]
        and     r8, r8, #0x80000000
        orr     r1, r1, r8
        str     r1, [r6, #CCB_FLAGS]
        add     r3, r6, #CCB_X
        stmia   r3, {r5, r7, r9}
        str     r11, [r6, #CCB_VDY]
slot_done:
        ldmia   sp!, {r0, r5-r9, r11, pc}
