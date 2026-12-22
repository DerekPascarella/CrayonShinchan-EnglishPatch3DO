        .equ    LoadMergedCel, 0x4D74C
        .equ    MergedEndLiteral, 0x48488
        .equ    CelTableLiteral, 0x484B8

english_credit_load:
        adr     r0, english_credit_file
        mov     r1, #0x40000
        ldr     r3, image_base_14FAC
        ldr     r2, merged_end_offset
        ldr     r2, [r3, r2]
        ldr     r2, [r2]
        bl      LoadMergedCel
        ldr     r3, image_base_14FAC
        ldr     r1, cel_table_offset
        ldr     r1, [r3, r1]
        str     r0, [r1, #0x74]
        cmp     r0, #0
        beq     english_credit_done
        mov     r2, #0x9F00
        add     r2, r2, #0x1F000000
        str     r2, [r0, #0x30]
        ldr     r2, [r0]
        orr     r2, r2, #0x80000000
        str     r2, [r0]
        mov     r2, #0x3B0000
        str     r2, [r0, #0x10]
        mov     r2, #0x380000
        str     r2, [r0, #0x14]
english_credit_done:
        ldmdb   r11, {r11, sp, pc}

english_credit_file:
        .asciz  "ENGLISH.Cel"
        .align  2
merged_end_offset:
        .word   MergedEndLiteral
cel_table_offset:
        .word   CelTableLiteral
