@ main(void) is not used: entry is _start.
@ Recursive Fibonacci of 15: C compiled for Thumb
@ The function below is GCC 13.2 output for fib.c with -mcpu=cortex-m0 -mthumb -O2 -ffreestanding -fno-builtin, unchanged.
@
@ Measurement: CYCLES (svc 0x31) and INSTRET (svc 0x30) are read before
@ and after the call. The harness instructions inside the two readings
@ are overhead and must be subtracted:
@   instructions = INSTRET delta - 5
@   cycles (M0)  = CYCLES delta  - 12
@   cycles (M0+) = CYCLES delta  - 11   (run with --cpu m0plus)
        .syntax unified
        .cpu    cortex-m0
        .thumb

        .section .vectors, "a"
        .word   0x20040000      @ initial sp
        .word   _start          @ reset vector

        .text
        .thumb_func
        .global _start
_start:
        movs    r4, #15         @ argument, set before measuring
        svc     #0x31           @ CYCLES before
        mov     r7, r0
        svc     #0x30           @ INSTRET before
        mov     r6, r0
        mov     r0, r4          @ r0 = 15
        bl      fib
        mov     r5, r0          @ keep the result (fib)
        svc     #0x30           @ INSTRET after
        subs    r6, r0, r6      @ r6 = INSTRET delta
        svc     #0x31           @ CYCLES after
        subs    r7, r0, r7      @ r7 = CYCLES delta

        ldr     r0, =msg_res
        svc     #0x11
        mov     r0, r5
        svc     #0x12           @ PUTINT fib(15)
        movs    r0, #10
        svc     #0x10
        ldr     r0, =msg_i
        svc     #0x11
        mov     r0, r6
        svc     #0x12
        ldr     r0, =msg_c
        svc     #0x11
        mov     r0, r7
        svc     #0x12
        movs    r0, #10
        svc     #0x10
        movs    r0, #0
        svc     #0x00           @ exit with status 0
        .ltorg

@ ---------------- measured function ----------------
        .text
	.align	1
	.p2align 2,,3
	.global	fib
	.code	16
	.thumb_func
	.type	fib, %function
fib:
	@ args = 0, pretend = 0, frame = 88
	@ frame_needed = 0, uses_anonymous_args = 0
	push	{r4, r5, r6, r7, lr}
	mov	lr, fp
	mov	r7, r10
	mov	r6, r9
	mov	r5, r8
	push	{r5, r6, r7, lr}
	sub	sp, sp, #92
	cmp	r0, #1
	bgt	.LCB12
	b	.L37	@long jump
.LCB12:
	subs	r2, r0, #1
	movs	r3, #1
	movs	r1, r2
	bics	r1, r3
	subs	r3, r0, r1
	mov	r9, r3
	movs	r3, #1
	movs	r4, #0
	mov	fp, r3
	movs	r5, r0
	movs	r3, r2
	cmp	r5, r9
	bne	.LCB25
	b	.L47	@long jump
.LCB25:
.L3:
	subs	r5, r5, #2
	movs	r2, r5
	mov	r1, fp
	bics	r2, r1
	subs	r2, r3, r2
	mov	r10, r9
	movs	r7, #0
	mov	r9, r5
	movs	r6, r2
	movs	r5, r4
	movs	r4, r3
.L9:
	subs	r2, r4, #1
	cmp	r4, r6
	bne	.LCB42
	b	.L48	@long jump
.LCB42:
.L6:
	subs	r4, r4, #2
	mov	r1, fp
	movs	r3, r4
	bics	r3, r1
	subs	r3, r2, r3
	str	r3, [sp, #76]
	movs	r3, #0
	movs	r1, r3
	movs	r0, r5
	movs	r3, r7
	movs	r7, r1
.L13:
	ldr	r5, [sp, #76]
	subs	r1, r2, #1
	cmp	r5, r2
	bne	.LCB61
	b	.L49	@long jump
.LCB61:
	mov	r5, fp
	subs	r2, r2, #2
	str	r2, [sp, #80]
	bics	r2, r5
	subs	r2, r1, r2
	str	r2, [sp, #72]
	movs	r2, #0
	str	r6, [sp, #48]
	movs	r6, r2
	mov	r2, r10
	str	r2, [sp, #52]
.L17:
	ldr	r2, [sp, #72]
	subs	r5, r1, #1
	cmp	r2, r1
	bne	.LCB78
	b	.L50	@long jump
.LCB78:
	subs	r2, r1, #2
	mov	r1, fp
	str	r2, [sp, #84]
	bics	r2, r1
	subs	r2, r5, r2
	str	r2, [sp, #24]
	movs	r2, #0
	mov	r8, r4
	movs	r4, r2
	str	r0, [sp, #56]
	str	r3, [sp, #60]
	str	r7, [sp, #64]
	str	r6, [sp, #68]
.L21:
	ldr	r3, [sp, #24]
	subs	r1, r5, #1
	cmp	r3, r5
	bne	.LCB97
	b	.L51	@long jump
.LCB97:
	movs	r7, #0
	subs	r5, r5, #2
	movs	r3, r5
	mov	r2, fp
	mov	r10, r4
	movs	r6, r7
	bics	r3, r2
	subs	r3, r1, r3
	str	r3, [sp, #28]
.L25:
	ldr	r3, [sp, #28]
	subs	r4, r1, #1
	cmp	r1, r3
	bne	.LCB112
	b	.L52	@long jump
.LCB112:
	mov	r2, fp
	subs	r3, r1, #3
	str	r3, [sp, #4]
	subs	r3, r1, #2
	str	r3, [sp, #20]
	bics	r3, r2
	subs	r3, r4, r3
	str	r3, [sp, #36]
	movs	r3, r4
	movs	r7, #0
	mov	r4, r10
	mov	r10, r6
	movs	r6, r3
.L29:
	ldr	r2, [sp, #36]
	subs	r3, r6, #1
	cmp	r6, r2
	beq	.L53
	mov	r1, fp
	subs	r2, r6, #4
	str	r2, [sp, #8]
	ldr	r2, [sp, #4]
	bics	r2, r1
	subs	r2, r3, r2
	str	r2, [sp, #16]
	movs	r2, #0
	str	r2, [sp]
.L33:
	ldr	r2, [sp, #16]
	cmp	r3, r2
	beq	.L54
	mov	r1, fp
	subs	r2, r3, #2
	str	r2, [sp, #40]
	str	r2, [sp, #32]
	ldr	r2, [sp, #8]
	subs	r3, r3, #4
	bics	r2, r1
	subs	r3, r3, r2
	str	r3, [sp, #44]
	movs	r3, #0
	str	r3, [sp, #12]
.L35:
	ldr	r0, [sp, #32]
	bl	fib
	ldr	r2, [sp, #12]
	ldr	r3, [sp, #32]
	mov	ip, r2
	add	ip, ip, r0
	mov	r2, ip
	str	r2, [sp, #12]
	ldr	r2, [sp, #44]
	subs	r3, r3, #2
	str	r3, [sp, #32]
	cmp	r2, r3
	bne	.L35
	ldr	r0, [sp, #12]
	movs	r2, #1
	mov	ip, r0
	ldr	r1, [sp, #8]
	ldr	r0, [sp]
	ands	r2, r1
	add	r2, r2, ip
	mov	ip, r0
	add	ip, ip, r2
	mov	r2, ip
	ldr	r3, [sp, #40]
	str	r2, [sp]
	subs	r2, r1, #2
	str	r2, [sp, #8]
	cmp	r3, #1
	bne	.L33
	ldr	r3, [sp]
	adds	r3, r3, #1
.L31:
	adds	r7, r7, r3
	ldr	r3, [sp, #4]
	subs	r6, r6, #2
	subs	r3, r3, #2
	str	r3, [sp, #4]
	cmp	r6, #1
	bne	.L29
	mov	r6, r10
	mov	r10, r4
	adds	r7, r7, #1
.L27:
	ldr	r1, [sp, #20]
	adds	r6, r6, r7
	cmp	r1, #1
	bne	.L25
	movs	r7, r6
	mov	r4, r10
	adds	r7, r7, #1
.L23:
	adds	r4, r4, r7
	cmp	r5, #1
	bne	.L21
	mov	r10, r4
	mov	r5, r10
	mov	r4, r8
	ldr	r0, [sp, #56]
	ldr	r3, [sp, #60]
	ldr	r7, [sp, #64]
	ldr	r6, [sp, #68]
	adds	r5, r5, #1
.L19:
	ldr	r1, [sp, #84]
	adds	r6, r6, r5
	cmp	r1, #1
	beq	.LCB235
	b	.L17	@long jump
.LCB235:
	ldr	r1, [sp, #52]
	movs	r2, r6
	mov	r10, r1
	ldr	r6, [sp, #48]
	adds	r5, r2, #1
.L15:
	ldr	r2, [sp, #80]
	adds	r7, r7, r5
	cmp	r2, #1
	beq	.LCB246
	b	.L13	@long jump
.LCB246:
	movs	r2, r7
	movs	r7, r3
	movs	r3, r2
	adds	r3, r3, #1
	movs	r5, r0
	adds	r7, r7, r3
	cmp	r4, #1
	beq	.LCB255
	b	.L9	@long jump
.LCB255:
.L56:
	movs	r4, r5
	mov	r5, r9
	adds	r7, r7, #1
	mov	r9, r10
	adds	r4, r4, r7
	cmp	r5, #1
	bne	.L55
.L38:
	adds	r0, r4, #1
	b	.L37
.L52:
	movs	r3, r4
	movs	r7, r6
	mov	r4, r10
	mov	r10, r3
	add	r7, r7, r10
	b	.L23
.L53:
	mov	r6, r10
	adds	r7, r3, r7
	mov	r10, r4
	b	.L27
.L54:
	ldr	r2, [sp]
	subs	r3, r3, #1
	mov	ip, r2
	add	r3, r3, ip
	b	.L31
.L51:
	mov	r10, r4
	add	r1, r1, r10
	mov	r4, r8
	movs	r5, r1
	ldr	r0, [sp, #56]
	ldr	r3, [sp, #60]
	ldr	r7, [sp, #64]
	ldr	r6, [sp, #68]
	b	.L19
.L50:
	movs	r2, r6
	ldr	r1, [sp, #52]
	ldr	r6, [sp, #48]
	mov	r10, r1
	adds	r5, r5, r2
	b	.L15
.L49:
	movs	r2, r7
	movs	r7, r3
	adds	r3, r1, r2
	movs	r5, r0
	adds	r7, r7, r3
	cmp	r4, #1
	beq	.L56
	subs	r2, r4, #1
	cmp	r4, r6
	beq	.LCB326
	b	.L6	@long jump
.LCB326:
.L48:
	movs	r4, r5
	mov	r5, r9
	adds	r7, r2, r7
	mov	r9, r10
	adds	r4, r4, r7
	cmp	r5, #1
	beq	.L38
.L55:
	subs	r2, r5, #1
	movs	r3, r2
	cmp	r5, r9
	beq	.LCB339
	b	.L3	@long jump
.LCB339:
.L47:
	adds	r0, r2, r4
.L37:
	add	sp, sp, #92
	@ sp needed
	pop	{r4, r5, r6, r7}
	mov	fp, r7
	mov	r10, r6
	mov	r9, r5
	mov	r8, r4
	pop	{r4, r5, r6, r7, pc}
	.size	fib, .-fib

        .section .rodata
msg_res: .asciz "result: "
msg_i:  .asciz "INSTRET delta: "
msg_c:  .asciz "\nCYCLES delta: "
