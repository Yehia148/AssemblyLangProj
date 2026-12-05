# Bubble sort of 20 words: hand-written RV32I (RARS)
# The function below was written by hand.
#
# Measurement: rdinstret is read just before the call and just after it.
# The difference also counts the jal and the second rdinstret, so
#   instructions = delta - 2
# The program prints the corrected count.
        .data
array:  .word   17, -5, 42, 8, 0, 99, -23, 15, 61, 3, -1, 77, 24, 5, 38, -12, 50, 9, 2, 31
msg_res: .asciz "result: "
msg_i:  .asciz "\ninstructions: "

        .text
        .globl  main
main:
        la      a0, array       # a0 = array
        li      a1, 20          # a1 = 20 words
        rdinstret s1            # INSTRET before
        jal     bubble_sort
        rdinstret s2            # INSTRET after
        sub     s2, s2, s1
        addi    s2, s2, -2      # remove the jal and the second rdinstret
        la      a0, msg_res
        li      a7, 4
        ecall
        la      t0, array       # print the sorted array
        li      t1, 20
print_loop:
        lw      a0, 0(t0)
        li      a7, 1
        ecall
        li      a0, 32
        li      a7, 11
        ecall
        addi    t0, t0, 4
        addi    t1, t1, -1
        bnez    t1, print_loop
        la      a0, msg_i
        li      a7, 4
        ecall
        mv      a0, s2
        li      a7, 1
        ecall
        li      a7, 10          # exit
        ecall

# ---------------- measured function ----------------
# bubble_sort(int *a, int n): a0 = a, a1 = n. Sorts a[0..n-1] ascending
# (signed). Pass k compares the first n-1-k pairs, like the C version.
bubble_sort:
        addi    a1, a1, -1      # a1 = pairs to compare in this pass
        blez    a1, bs_done     # n <= 1: nothing to do
bs_outer:
        mv      t0, a0          # t0 = pointer to a[j]
        mv      t1, a1          # t1 = pairs left in this pass
bs_inner:
        lw      t2, 0(t0)       # a[j]
        lw      t3, 4(t0)       # a[j + 1]
        ble     t2, t3, bs_noswap   # already in order (signed)
        sw      t3, 0(t0)       # swap
        sw      t2, 4(t0)
bs_noswap:
        addi    t0, t0, 4
        addi    t1, t1, -1
        bnez    t1, bs_inner
        addi    a1, a1, -1      # next pass is one pair shorter
        bnez    a1, bs_outer
bs_done:
        ret

