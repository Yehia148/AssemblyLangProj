@ main(void) is not used: entry is _start.
@ Bubble sort of 20 words: C compiled for Thumb
@ The function below is GCC 13.2 output for bubble.c with -mcpu=cortex-m0 -mthumb -O2 -ffreestanding -fno-builtin, unchanged.
@
@ Measurement: CYCLES (svc 0x31) and INSTRET (svc 0x30) are read before
@ and after the call. The harness instructions inside the two readings
@ are overhead and must be subtracted:
@   instructions = INSTRET delta - 6
@   cycles (M0)  = CYCLES delta  - 13
@   cycles (M0+) = CYCLES delta  - 12   (run with --cpu m0plus)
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
@ copy the input from ROM into a RAM array (not measured)
        ldr     r0, =input
        ldr     r4, =0x20000100 @ r4 = array in RAM
        movs    r1, #0
0:      ldr     r2, [r0, r1]
        str     r2, [r4, r1]
        adds    r1, #4
        cmp     r1, #80
        bne     0b
        svc     #0x31           @ CYCLES before
        mov     r7, r0
        svc     #0x30           @ INSTRET before
        mov     r6, r0
        mov     r0, r4          @ r0 = array
        movs    r1, #20         @ r1 = 20 words
        bl      bubble_sort
        mov     r5, r0          @ keep the result (fib)
        svc     #0x30           @ INSTRET after
        subs    r6, r0, r6      @ r6 = INSTRET delta
        svc     #0x31           @ CYCLES after
        subs    r7, r0, r7      @ r7 = CYCLES delta

        ldr     r0, =msg_res
        svc     #0x11
        ldr     r4, =0x20000100 @ print the sorted array
        movs    r5, #20
1:      ldmia   r4!, {r0}
        svc     #0x12           @ PUTINT
        movs    r0, #32
        svc     #0x10           @ space
        subs    r5, #1
        bne     1b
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
	.global	bubble_sort
	.code	16
	.thumb_func
	.type	bubble_sort, %function
bubble_sort:
	@ args = 0, pretend = 0, frame = 0
	@ frame_needed = 0, uses_anonymous_args = 0
	subs	r1, r1, #1
	push	{r4, lr}
	cmp	r1, #0
	ble	.L1
	lsls	r1, r1, #2
	adds	r4, r0, r1
.L3:
	movs	r3, r0
.L5:
	ldr	r2, [r3]
	ldr	r1, [r3, #4]
	cmp	r2, r1
	ble	.L4
	str	r1, [r3]
	str	r2, [r3, #4]
.L4:
	adds	r3, r3, #4
	cmp	r3, r4
	bne	.L5
	subs	r4, r4, #4
	cmp	r0, r4
	bne	.L3
.L1:
	@ sp needed
	pop	{r4, pc}
	.size	bubble_sort, .-bubble_sort

        .section .rodata
        .align  2
input:  .word   17, -5, 42, 8, 0, 99, -23, 15, 61, 3, -1, 77, 24, 5, 38, -12, 50, 9, 2, 31
        .section .rodata
msg_res: .asciz "result: "
msg_i:  .asciz "INSTRET delta: "
msg_c:  .asciz "\nCYCLES delta: "
