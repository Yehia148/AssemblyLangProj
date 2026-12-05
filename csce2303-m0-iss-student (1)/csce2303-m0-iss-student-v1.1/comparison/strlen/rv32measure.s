.data
input_data: .asciz "Cortex-M0 and RV32I"

.text
.globl main

main:
    la a0, input_data
    jal ra, begin

    # Print the returned string length
    li a7, 1
    ecall

    # Exit the program
    li a7, 10
    ecall

# Your original function
begin:
    mv t0, a0

loop_len:
    lbu t1, 0(t0)
    beq t1, zero, done_len
    addi t0, t0, 1
    j loop_len

done_len:
    sub a0, t0, a0
    ret