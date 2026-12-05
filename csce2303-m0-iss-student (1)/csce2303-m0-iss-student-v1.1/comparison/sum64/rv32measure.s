.data
.align 3

input_data:
    .word 0xFFFFFFF0, 0x00000001
    .word 0xFFFFFFF1, 0x00000002
    .word 0xFFFFFFF2, 0x00000003
    .word 0xFFFFFFF3, 0x00000004
    .word 0xFFFFFFF4, 0x00000005
    .word 0xFFFFFFF5, 0x00000006
    .word 0xFFFFFFF6, 0x00000007
    .word 0xFFFFFFF7, 0x00000008
    .word 0xFFFFFFF8, 0x00000009
    .word 0xFFFFFFF9, 0x0000000A
    .word 0xFFFFFFFA, 0x0000000B
    .word 0xFFFFFFFB, 0x0000000C
    .word 0xFFFFFFFC, 0x0000000D
    .word 0xFFFFFFFD, 0x0000000E
    .word 0xFFFFFFFE, 0x0000000F
    .word 0xFFFFFFFF, 0x00000010

.text
.globl main

main:
    la a0, input_data
    jal ra, begin

    # Preserve both halves of the result
    mv s0, a0
    mv s1, a1

    # Print upper 32 bits in hexadecimal
    mv a0, s1
    li a7, 34
    ecall

    # Print newline
    li a0, 10
    li a7, 11
    ecall

    # Print lower 32 bits in hexadecimal
    mv a0, s0
    li a7, 34
    ecall

    # Print newline
    li a0, 10
    li a7, 11
    ecall

    # Exit
    li a7, 10
    ecall

# Original handwritten RV32I function
begin:
    li t0, 16
    li t1, 0
    li t2, 0

sum_loop:
    lw t3, 0(a0)
    lw t4, 4(a0)

    add t5, t1, t3
    sltu t3, t5, t1

    add t2, t2, t4
    add t2, t2, t3

    mv t1, t5
    addi a0, a0, 8
    addi t0, t0, -1
    bne t0, zero, sum_loop

    mv a0, t1
    mv a1, t2
    ret
