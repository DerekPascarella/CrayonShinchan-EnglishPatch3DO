        .arm
        .text

        .equ    animator_body, 0x2123C
        .equ    subtitle_data, 0x14E40

        .equ    LIP_CODE, 0x8C
        .equ    LIP_ACTIVE, 0x98

lip_entry:
        adr     r12, lip_entry
        ldr     r3, data_distance
        ldr     r3, [r12, -r3]
        cmp     r3, #1
        ldrhi   r2, [r3, #LIP_ACTIVE]
        cmphi   r2, #0
        movls   r12, sp
        bls     animator_body
        stmdb   sp!, {r0, r1, r4, lr}
        mov     r4, r3
        bl      lip_call
        ldr     r12, [r4, #LIP_CODE]
        add     r12, r4, r12
        mov     lr, pc
        mov     pc, r12
        ldmia   sp!, {r1, r2, r4, pc}
lip_call:
        mov     r12, sp
        b       animator_body

data_distance:
        .word   lip_entry - subtitle_data
