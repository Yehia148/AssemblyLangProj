# Recursive Fibonacci of 15: hand-written RV32I (RARS)
# The function below was written by hand.
#
# Measurement: rdinstret is read just before the call and just after it.
# The difference also counts the jal and the second rdinstret, so
#   instructions = delta - 2
# The program prints the corrected count.
        .data
msg_res: .asciz "result: "
msg_i:  .asciz "\ninstructions: "

        .text
        .globl  main
main:
        li      a0, 15          # a0 = 15
        rdinstret s1            # INSTRET before
        jal     fib
        rdinstret s2            # INSTRET after
        sub     s2, s2, s1
        addi    s2, s2, -2      # remove the jal and the second rdinstret
        mv      t0, a0
        la      a0, msg_res
        li      a7, 4
        ecall
        mv      a0, t0
        li      a7, 1           # print fib(15)
        ecall
        la      a0, msg_i
        li      a7, 4
        ecall
        mv      a0, s2
        li      a7, 1
        ecall
        li      a7, 10          # exit
        ecall

# ---------------- measured function ----------------
# fib(int n): a0 = n, returns fib(n) in a0. fib(0) = 0, fib(1) = 1.
fib:
        li      t0, 2
        blt     a0, t0, fib_base    # n < 2: return n
        addi    sp, sp, -16
        sw      ra, 12(sp)
        sw      s0, 8(sp)
        sw      s1, 4(sp)
        mv      s0, a0          # s0 = n
        addi    a0, a0, -1
        jal     fib             # fib(n - 1)
        mv      s1, a0          # s1 = fib(n - 1)
        addi    a0, s0, -2
        jal     fib             # fib(n - 2)
        add     a0, a0, s1
        lw      ra, 12(sp)
        lw      s0, 8(sp)
        lw      s1, 4(sp)
        addi    sp, sp, 16
fib_base:
        ret

