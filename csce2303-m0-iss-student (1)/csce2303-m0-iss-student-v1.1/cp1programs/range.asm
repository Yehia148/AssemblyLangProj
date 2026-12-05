.data
firstMsg: .asciz "Enter first value: "
lastMsg:  .asciz "Enter last value: "
stepMsg:  .asciz "Enter step: "
countMsg: .asciz "Count = "
sumMsg:   .asciz "\nSum = "
errorMsg: .asciz "Step must be positive."

.text
.globl main

main:
    la a0, firstMsg
    jal ra, readInteger
    mv s0, a0

    la a0, lastMsg
    jal ra, readInteger
    mv s1, a0

    la a0, stepMsg
    jal ra, readInteger
    mv s2, a0

    blez s2, invalid

    mv a0, s0
    mv a1, s1
    mv a2, s2
    jal ra, calculateRange

    mv s0, a0
    mv s1, a1

    li a7, 4
    la a0, countMsg
    ecall

    li a7, 1
    mv a0, s0
    ecall

    li a7, 4
    la a0, sumMsg
    ecall

    li a7, 1
    mv a0, s1
    ecall

    j exit

invalid:
    li a7, 4
    la a0, errorMsg
    ecall

exit:
    li a7, 10
    ecall

readInteger:
    li a7, 4
    ecall

    li a7, 5
    ecall
    ret

calculateRange:
    mv t0, a0
    li t1, 0
    li t2, 0

rangeLoop:
    bgt t0, a1, rangeDone

    addi t1, t1, 1
    add t2, t2, t0

    add t3, t0, a2
    blt t3, t0, rangeDone
    mv t0, t3

    j rangeLoop

rangeDone:
    mv a0, t1
    mv a1, t2
    ret