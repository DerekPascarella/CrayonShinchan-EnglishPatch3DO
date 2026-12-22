        .arm
        .text

        .equ    SAVE_ADDR, 0x04
        .equ    SAVE_COLS, 0x08
        .equ    SAVE_ROWS, 0x0C
        .equ    SAVE_STRIDE, 0x10

save_copy:
        stmdb   sp!, {r6, r7, lr}
        ldr     r5, [r8, #SAVE_ADDR]
        ldr     r12, [r8, #SAVE_ROWS]
copy_row:
        mov     r0, r5
        ldr     r2, [r8, #SAVE_COLS]
copy_four:
        subs    r2, r2, #4
        ldmgeia r0!, {r3, r6, r7, lr}
        stmgeia r1!, {r3, r6, r7, lr}
        bgt     copy_four
        beq     copy_next
        add     r2, r2, #4
copy_one:
        ldr     r3, [r0], #4
        str     r3, [r1], #4
        subs    r2, r2, #1
        bne     copy_one
copy_next:
        ldr     r3, [r8, #SAVE_STRIDE]
        add     r5, r5, r3
        subs    r12, r12, #1
        bne     copy_row
        ldmia   sp!, {r6, r7, pc}
