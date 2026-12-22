        .arm
        .text

        .equ    BgmState, 0x50DB0

        .equ    SUB_LINE, 0x00
        .equ    SUB_TIMER, 0x04
        .equ    SUB_START, 0x08
        .equ    SUB_BASE, 0x44
        .equ    SUB_BGM_TABLE, 0x48
        .equ    SUB_BGM_SEEN, 0x4C
        .equ    SUB_BGM_START, 0x50
        .equ    SUB_BGM_NEXT, 0x54
        .equ    SUB_BGM_OWN, 0x58

bgm_tick:
        stmdb   sp!, {r0, r5, r6, lr}
        mov     r6, r0
        ldr     r5, [r4, #SUB_BASE]
        ldr     r1, bgm_state_offset
        ldr     r2, [r5, r1]
        sub     r1, r1, #4
        ldr     r3, [r5, r1]
        cmp     r2, #2
        cmpne   r2, #0x11
        andeq   r3, r3, #0x7F
        addeq   r3, r3, #1
        movne   r3, #0
        ldr     r1, [r4, #SUB_BGM_SEEN]
        cmp     r1, r3
        beq     bgm_cue
        str     r3, [r4, #SUB_BGM_SEEN]
        ldr     r1, [r4, #SUB_BGM_OWN]
        cmp     r1, #0
        mvnne   r1, #0
        strne   r1, [r4, #SUB_LINE]
        mov     r1, #0
        str     r1, [r4, #SUB_BGM_OWN]
        cmp     r3, #0
        ldrne   r1, [r4, #SUB_BGM_TABLE]
        addne   r1, r4, r1
        ldrne   r1, [r1, r3, lsl #2]
        str     r1, [r4, #SUB_BGM_NEXT]
        str     r6, [r4, #SUB_BGM_START]
bgm_cue:
        ldr     r1, [r4, #SUB_BGM_NEXT]
        cmp     r1, #0
        beq     bgm_done
        add     r1, r4, r1
        ldr     r2, [r1, #0]
        ldr     r3, [r4, #SUB_BGM_START]
        sub     r3, r6, r3
        cmp     r3, r2
        blo     bgm_done
        ldr     r2, [r1, #8]
        ldr     r3, [r1, #4]
        str     r2, [r4, #SUB_LINE]
        str     r3, [r4, #SUB_TIMER]
        str     r6, [r4, #SUB_START]
        mov     r2, #1
        str     r2, [r4, #SUB_BGM_OWN]
        ldr     r2, [r1, #12]
        cmn     r2, #1
        addne   r1, r1, #12
        subne   r1, r1, r4
        moveq   r1, #0
        str     r1, [r4, #SUB_BGM_NEXT]
bgm_done:
        ldmia   sp!, {r0, r5, r6, pc}

bgm_state_offset:
        .word   BgmState
