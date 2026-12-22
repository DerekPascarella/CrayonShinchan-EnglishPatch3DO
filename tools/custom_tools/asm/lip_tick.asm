        .arm
        .text

        .equ    bgm_tick, 0x4EB60

        .equ    LIP_CODE, 0x8C

lip_tick_hook:
        stmdb   sp!, {lr}
        bl      bgm_tick
        ldr     r12, [r4, #LIP_CODE]
        cmp     r12, #0
        addne   r12, r12, #4
        addne   r12, r4, r12
        movne   lr, pc
        movne   pc, r12
        ldmia   sp!, {pc}
