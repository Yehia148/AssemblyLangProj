.text
.globl begin

begin: #start by storing the string into t0
    mv t0, a0

loop_len:
    lbu t1, 0(t0)
    beq t1, zero, done_len #when you reach the end of the string go to done_len
    addi t0, t0, 1
    j loop_len

done_len: #subtract the starting point address from the end and return the length 
    sub a0, t0, a0
    ret