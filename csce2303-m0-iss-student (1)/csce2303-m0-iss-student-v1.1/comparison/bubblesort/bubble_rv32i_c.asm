# Bubble sort of 20 words: C compiled for RV32I (RARS)
# The function below is GCC 13.2 output for bubble.c with -march=rv32i -mabi=ilp32 -O2 -ffreestanding -fno-builtin; only assembler directives were removed and .L labels renamed for RARS.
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
bubble_sort:
	addi	a5,a1,-1
	ble	a5,zero,L1
	slli	a5,a5,2
	add	a2,a0,a5
L3:
	mv	a5,a0
L5:
	lw	a4,0(a5)
	lw	a3,4(a5)
	ble	a4,a3,L4
	sw	a3,0(a5)
	sw	a4,4(a5)
L4:
	addi	a5,a5,4
	bne	a5,a2,L5
	addi	a2,a2,-4
	bne	a0,a2,L3
L1:
	ret
