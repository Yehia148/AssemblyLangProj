count_char:
addi t0, x0, 0 # count = 0
count_loop:
lbu t1, 0(a0) # t1 = *str
beq t1, x0, done # if *str == '\0', exit
bne t1, a1, skip # if *str != target, skip
addi t0, t0, 1 # count++
skip:
addi a0, a0, 1 # str++
j count_loop
done:
addi a0, t0, 0 # return count
jalr x0, 0(ra)