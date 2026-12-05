.data
input_data: .asciz "Cortex-M0 and RV32I"

.text
.globl main

main:
    la a0, input_data
    jal ra, measured

    # Print the returned string length
    li a7, 1
    ecall

    # Exit the program
    li a7, 10
    ecall

measured:
    lbu a5, 0(a0)
    beqz a5, empty_string
    mv a5, a0

loop_len:
    lbu a4, 1(a5)
    addi a5, a5, 1
    bnez a4, loop_len

    sub a0, a5, a0
    ret

empty_string:
    li a0, 0
    ret