.text
.globl begin #makes the function accessible to other parts of the program.

begin: #marks the beginning of the function.
    li t0, 16 #makes all of these registers intiially zero, with a0 as the array address
    li t1, 0
    li t2, 0

sum_loop:
    lw t3, 0(a0) #we need 8 bytes cause its 64-bit integers
    lw t4, 4(a0)

    add t5, t1, t3 #adds the lower 32 bits, temporarily stored in t5
    sltu t3, t5, t1 #if there is a 32 bit overflow (t1 is greater than t5 despite the sum, then we need a carry = 1)
    add t2, t2, t4 #add the upper 32 bits  with the carry (line below)
    add t2, t2, t3
    mv t1, t5 #stores the lower 32 bits into t1 because t5 was only temprary

    addi a0, a0, 8 #move on to the next 64 bit integer
    addi t0, t0, -1 #brings it down by one because it is the counter to 16 integer additions
    bne t0, zero, sum_loop # if we havent reached the full 16 integers yet, repeat the process

    mv a0, t1 #returns the final sums as lower and upper 32 bits
    mv a1, t2
    ret