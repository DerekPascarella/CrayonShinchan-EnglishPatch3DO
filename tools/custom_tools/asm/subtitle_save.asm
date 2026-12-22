        .arm
        .text

        .equ    read_vblank_count, 0x4F7C0

        .equ    SUB_SAVE_AFTER, 0x30
        .equ    SUB_BASE, 0x44

        .equ    BgmState, 0x50DB0
        .equ    BGM_START, 1
        .equ    BGM_RESTART, 0x20

        .equ    SAVE_ADDR, 0x04
        .equ    SAVE_COLS, 0x08
        .equ    SAVE_ROWS, 0x0C
        .equ    SAVE_STRIDE, 0x10
        .equ    SAVE_DATA, 0x18

        .equ    SAMPLE_STEP, 8

intact_check:
        stmdb   sp!, {r5, r6, lr}
        ldr     r5, [r8, #SAVE_ADDR]
        add     r6, r8, #SAVE_DATA
        ldr     r3, [r4, #SUB_SAVE_AFTER]
        add     r3, r3, r6
        ldr     r0, [r8, #SAVE_COLS]
        mov     r0, r0, lsl #2
        ldr     r12, [r8, #SAVE_ROWS]
check_row:
        sub     r2, r0, #4
check_word:
        ldr     r1, [r5, r2]
        ldr     lr, [r3, r2]
        cmp     r1, lr
        ldrne   lr, [r6, r2]
        cmpne   r1, lr
        bne     check_done
        subs    r2, r2, #(4 * SAMPLE_STEP)
        bpl     check_word
        ldr     r1, [r8, #SAVE_STRIDE]
        add     r5, r5, r1
        add     r3, r3, r0
        add     r6, r6, r0
        subs    r12, r12, #1
        bne     check_row
check_done:
        ldmia   sp!, {r5, r6, pc}

safe_read:
        ldr     r0, [r4, #SUB_BASE]
        add     r0, r0, #(BgmState & 0xFFFF0000)
        ldr     r0, [r0, #(BgmState & 0xFFFF)]
        cmp     r0, #BGM_START
        cmpne   r0, #BGM_RESTART
        moveq   r0, #0
        moveq   pc, lr
        b       read_vblank_count
