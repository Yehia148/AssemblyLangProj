# Recursive Fibonacci of 15: C compiled for RV32I (RARS)
# The function below is GCC 13.2 output for fib.c with -march=rv32i -mabi=ilp32 -O2 -ffreestanding -fno-builtin; only assembler directives were removed and .L labels renamed for RARS.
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
fib:
	li	a5,1
	ble	a0,a5,L46
	addi	a5,a0,-1
	addi	sp,sp,-144
	andi	a4,a5,-2
	sw	s6,112(sp)
	sw	s9,100(sp)
	sw	ra,140(sp)
	sub	s9,a0,a4
	li	s6,0
	li	a1,1
	mv	a4,a5
	beq	a0,s9,L51
L3:
	sw	s0,136(sp)
	addi	s0,a0,-2
	andi	a5,s0,-2
	sw	s7,108(sp)
	sw	s10,96(sp)
	sw	s11,92(sp)
	sw	s1,132(sp)
	sw	s2,128(sp)
	sw	s3,124(sp)
	sw	s4,120(sp)
	sw	s5,116(sp)
	sw	s8,104(sp)
	sub	s11,a4,a5
	li	s10,0
	mv	s7,s6
L9:
	addi	s4,a4,-1
	beq	a4,s11,L52
L6:
	addi	s8,a4,-2
	andi	a5,s8,-2
	mv	s3,s7
	sub	s2,s4,a5
	li	s6,0
	mv	s7,s10
L13:
	addi	a3,s4,-1
	beq	s2,s4,L53
	addi	s10,s4,-2
	andi	a5,s10,-2
	sub	s4,a3,a5
	li	s5,0
	mv	a5,s3
	mv	s3,s2
L17:
	addi	a4,a3,-1
	beq	s4,a3,L54
	addi	a3,a3,-2
	andi	s2,a3,-2
	sub	s2,a4,s2
	li	s1,0
	mv	t4,a5
	mv	t1,s4
	mv	a7,s7
	mv	a6,s3
	mv	a5,s10
	mv	t3,a3
	mv	s10,s8
	mv	s7,a4
	mv	s3,s1
	mv	s4,s2
	mv	s8,s5
	mv	a3,s0
L21:
	addi	a2,s7,-1
	beq	s4,s7,L55
	addi	s7,s7,-2
	andi	s5,s7,-2
	sub	s5,a2,s5
	li	s1,0
	mv	s2,s5
L25:
	addi	s0,a2,-1
	beq	s2,a2,L56
	addi	a4,a2,-2
	andi	a0,a4,-2
	addi	t0,a2,-3
	addi	t2,a2,-5
	sub	a2,s0,a0
	sw	a2,24(sp)
	li	s5,0
	mv	a2,s0
	mv	s0,t4
L29:
	lw	t4,24(sp)
	addi	a0,a2,-1
	beq	a2,t4,L57
	andi	t5,t0,-2
	sub	t4,a0,t5
	sw	t4,8(sp)
	sw	t1,12(sp)
	sw	a7,16(sp)
	mv	t1,s10
	mv	a7,s9
	mv	t5,s7
	mv	s9,s5
	mv	s7,s4
	mv	t6,t2
	mv	s4,s3
	li	t4,0
	mv	s5,s1
	mv	s10,s2
	sw	a5,20(sp)
	mv	s3,s0
L33:
	lw	a5,8(sp)
	beq	a0,a5,L58
	addi	a5,a0,-2
	andi	s0,t6,-2
	addi	a0,a0,-4
	mv	s2,a5
	sub	s0,a0,s0
	li	s1,0
L35:
	mv	a0,s2
	sw	a5,76(sp)
	sw	a4,72(sp)
	sw	a3,68(sp)
	sw	t5,64(sp)
	sw	t3,60(sp)
	sw	t1,56(sp)
	sw	a7,52(sp)
	sw	t6,48(sp)
	sw	t0,44(sp)
	sw	t2,40(sp)
	sw	t4,36(sp)
	sw	a2,32(sp)
	sw	a6,28(sp)
	addi	s2,s2,-2
	call	fib
	lw	a6,28(sp)
	lw	a2,32(sp)
	lw	t4,36(sp)
	lw	t2,40(sp)
	lw	t0,44(sp)
	lw	t6,48(sp)
	lw	a7,52(sp)
	lw	t1,56(sp)
	lw	t3,60(sp)
	lw	t5,64(sp)
	lw	a3,68(sp)
	lw	a4,72(sp)
	lw	a5,76(sp)
	add	s1,s1,a0
	li	a1,1
	bne	s0,s2,L35
	andi	s0,t6,1
	add	s0,s0,s1
	mv	a0,a5
	add	t4,t4,s0
	addi	t6,t6,-2
	bne	a5,a1,L33
	mv	s1,s5
	mv	s2,s10
	mv	s5,s9
	mv	s10,t1
	mv	s9,a7
	lw	t1,12(sp)
	lw	a7,16(sp)
	lw	a5,20(sp)
	mv	s0,s3
	addi	a0,t4,1
	mv	s3,s4
	mv	s4,s7
	mv	s7,t5
L31:
	addi	a2,a2,-2
	add	s5,s5,a0
	addi	t0,t0,-2
	addi	t2,t2,-2
	bne	a2,a1,L29
	mv	t4,s0
	addi	a0,s5,1
L27:
	mv	a2,a4
	add	s1,s1,a0
	bne	a4,a1,L25
	addi	s0,s1,1
L23:
	add	s3,s3,s0
	bne	s7,a1,L21
	mv	s1,s3
	mv	s5,s8
	mv	s0,a3
	mv	s8,s10
	mv	s4,t1
	mv	s10,a5
	mv	s7,a7
	mv	s3,a6
	mv	a5,t4
	mv	a3,t3
	addi	a2,s1,1
L19:
	add	s5,s5,a2
	bne	a3,a1,L17
	mv	s2,s3
	addi	a4,s5,1
	mv	s3,a5
L15:
	mv	s4,s10
	add	s6,s6,a4
	bne	s10,a1,L13
	mv	s10,s7
	addi	s4,s6,1
	mv	s7,s3
	mv	a4,s8
	add	s10,s10,s4
	bne	s8,a1,L9
L59:
	mv	s6,s7
	addi	s4,s10,1
	mv	a0,s0
	add	s6,s6,s4
	beq	s0,a1,L38
L60:
	addi	a5,s0,-1
	lw	s1,132(sp)
	lw	s0,136(sp)
	lw	s2,128(sp)
	lw	s3,124(sp)
	lw	s4,120(sp)
	lw	s5,116(sp)
	lw	s7,108(sp)
	lw	s8,104(sp)
	lw	s10,96(sp)
	lw	s11,92(sp)
	mv	a4,a5
	bne	a0,s9,L3
L51:
	lw	ra,140(sp)
	lw	s9,100(sp)
	add	a0,a5,s6
	lw	s6,112(sp)
	addi	sp,sp,144
	jr	ra
L56:
	add	s0,s0,s1
	j	L23
L57:
	mv	t4,s0
	add	a0,a0,s5
	j	L27
L58:
	addi	a0,a0,-1
	mv	s0,s3
	mv	s1,s5
	mv	s3,s4
	mv	s5,s9
	mv	s4,s7
	mv	s2,s10
	mv	s9,a7
	mv	s10,t1
	lw	a7,16(sp)
	lw	t1,12(sp)
	lw	a5,20(sp)
	mv	s7,t5
	add	a0,a0,t4
	j	L31
L55:
	mv	s1,s3
	mv	s5,s8
	mv	s0,a3
	mv	s8,s10
	mv	s4,t1
	mv	s10,a5
	mv	s7,a7
	mv	s3,a6
	mv	a5,t4
	mv	a3,t3
	add	a2,a2,s1
	j	L19
L54:
	mv	s2,s3
	add	a4,a4,s5
	mv	s3,a5
	j	L15
L53:
	mv	s10,s7
	add	s4,a3,s6
	mv	s7,s3
	mv	a4,s8
	add	s10,s10,s4
	beq	s8,a1,L59
	addi	s4,a4,-1
	bne	a4,s11,L6
L52:
	mv	s6,s7
	add	s4,s4,s10
	mv	a0,s0
	add	s6,s6,s4
	bne	s0,a1,L60
L38:
	lw	s0,136(sp)
	lw	ra,140(sp)
	lw	s1,132(sp)
	lw	s2,128(sp)
	lw	s3,124(sp)
	lw	s4,120(sp)
	lw	s5,116(sp)
	lw	s7,108(sp)
	lw	s8,104(sp)
	lw	s10,96(sp)
	lw	s11,92(sp)
	lw	s9,100(sp)
	addi	a0,s6,1
	lw	s6,112(sp)
	addi	sp,sp,144
	jr	ra
L46:
	ret
