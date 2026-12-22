        .arm
        .text

        .equ    SUB_CHEAT_MODE, 0x80
        .equ    SUB_CHEAT_LEFT, 0x84

        .equ    PLAYER_STATES, 0xB60
        .equ    PLAYER_STRUCTS, 0x5F000
        .equ    P1_LOST, 0x7A8
        .equ    PLAYER_STRIDE, 0xF0

cheat_fire:
        ldr     r0, [r4, #SUB_CHEAT_LEFT]
        ldr     r1, [r4, #SUB_CHEAT_MODE]
        cmp     r0, #0
        bne     fire_done
        sub     r1, r1, #1
        cmp     r1, #1
        bhi     fire_done
        add     r12, r5, #PLAYER_STATES
        ldmia   r12, {r0, r2, r3, r6, r7, lr}
        orr     r3, r3, r6
        orr     r3, r3, r7
        orrs    r3, r3, lr
        bne     fire_done
        cmp     r1, #0
        moveq   r0, r2
        cmp     r0, #0
        bne     fire_done
        add     r2, r8, #PLAYER_STRUCTS
        cmp     r1, #0
        addeq   r2, r2, #PLAYER_STRIDE
        mov     r0, #1
        str     r0, [r2, #P1_LOST]
        mov     r0, #0
        str     r0, [r4, #SUB_CHEAT_MODE]
fire_done:
        ldmia   sp!, {r4-r8, pc}
