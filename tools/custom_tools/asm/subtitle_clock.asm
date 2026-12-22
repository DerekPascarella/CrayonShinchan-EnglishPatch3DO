        .arm
        .text

        .equ    WaitIO, 0x4CDE0
        .equ    GameVBLIOReq, 0x50748
        .equ    lip_tick_hook, 0x4FCA4
        .equ    safe_read, 0x4384

        .equ    SUB_LINE, 0x00
        .equ    SUB_TIMER, 0x04
        .equ    SUB_START, 0x08
        .equ    SUB_IOREQ, 0x38
        .equ    SUB_BASE, 0x44
        .equ    SUB_NOW, 0x3C

        .equ    CMD_READ, 1
        .equ    TIMER_UNIT_VBLANK, 0

subtitle_tick:
        stmdb   sp!, {lr}
        bl      safe_read
        cmp     r0, #0
        ldreq   r0, [r4, #SUB_NOW]
        addeq   r0, r0, #2
        str     r0, [r4, #SUB_NOW]
        bl      lip_tick_hook
        ldr     r1, [r4, #SUB_LINE]
        cmp     r1, #0
        ldmltia sp!, {pc}
        ldr     r1, [r4, #SUB_START]
        cmp     r1, #0
        streq   r0, [r4, #SUB_START]
        moveq   r1, r0
        sub     r1, r0, r1
        ldr     r2, [r4, #SUB_TIMER]
        cmp     r1, r2
        mvnhs   r1, #0
        strhs   r1, [r4, #SUB_LINE]
        ldmia   sp!, {pc}

read_vblank_count:
        stmdb   sp!, {lr}
        sub     sp, sp, #40
        ldr     r0, [r4, #SUB_BASE]
        add     r0, r0, #(GameVBLIOReq & 0xFFFF0000)
        ldr     r0, [r0, #(GameVBLIOReq & 0xFFFF)]
        str     r0, [r4, #SUB_IOREQ]
        cmp     r0, #0
        ble     read_failed
        mov     r1, #(CMD_READ << 24) | (TIMER_UNIT_VBLANK << 8)
        mov     r2, #0
        mov     r3, #0
        mov     r12, #0
        stmia   sp, {r1-r3, r12}
        add     r12, sp, #0x20
        mov     lr, #8
        add     r1, sp, #0x10
        stmia   r1, {r2, r3, r12, lr}
        mov     r1, sp
        swi     0x10018
        cmp     r0, #0
        ldrge   r0, [r4, #SUB_IOREQ]
        blge    WaitIO
        cmp     r0, #0
        ldrge   r0, [sp, #0x24]
read_failed:
        movlt   r0, #0
        add     sp, sp, #40
        ldmia   sp!, {pc}
