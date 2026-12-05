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
    jal ra, sum

    # Preserve both halves of the result
    mv s0, a0
    mv s1, a1

    # Print upper 32 bits
    mv a0, s1
    li a7, 34
    ecall

    # Print newline
    li a0, 10
    li a7, 11
    ecall

    # Print lower 32 bits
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

# GCC-generated function
sum:
    mv a5, a0
    addi a6, a0, 128 #the address immediately after the array, 16 elements x 8 bytes
    li a1, 0
    li a0, 0

sum_loop:
    lw a4, 0(a5)
    lw a2, 4(a5)
    addi a5, a5, 8
    add a4, a0, a4 #stores the lower 32 bits
    sltu a3, a4, a0
    add a1, a1, a2 #stores upper bits
    mv a0, a4 #	Update the accumulated lower half
    add a1, a3, a1 #adds the carry
    bne a5, a6, sum_loop #keep going until all 16 integers are read

    ret