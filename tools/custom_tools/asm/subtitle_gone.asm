        .arm
        .text

        .equ    SUB_SAVE_AFTER, 0x30

        .equ    SAVE_ADDR, 0x04
        .equ    SAVE_COLS, 0x08
        .equ    SAVE_ROWS, 0x0C
        .equ    SAVE_STRIDE, 0x10
        .equ    SAVE_DATA, 0x18

        .equ    SAMPLE_STEP, 8

glyphs_gone:
        stmdb   sp!, {r5-r7, lr}
        ldr     r5, [r8, #SAVE_ADDR]
        add     r6, r8, #SAVE_DATA
        ldr     r3, [r4, #SUB_SAVE_AFTER]
        add     r3, r3, r6
        ldr     r0, [r8, #SAVE_COLS]
        mov     r0, r0, lsl #2
        ldr     r12, [r8, #SAVE_ROWS]
        mov     r7, #0
gone_row:
        sub     r2, r0, #4
gone_word:
        ldr     lr, [r6, r2]
        ldr     r1, [r3, r2]
        cmp     lr, r1
        beq     gone_next
        ldr     lr, [r5, r2]
        cmp     lr, r1
        beq     gone_done
        add     r7, r7, #1
gone_next:
        subs    r2, r2, #(4 * SAMPLE_STEP)
        bpl     gone_word
        ldr     r1, [r8, #SAVE_STRIDE]
        add     r5, r5, r1
        add     r3, r3, r0
        add     r6, r6, r0
        subs    r12, r12, #1
        bne     gone_row
        cmp     r7, #0
gone_done:
        ldmia   sp!, {r5-r7, pc}
