@ main(void) is not used: entry is _start.
@ Bubble sort of 20 words: hand-written Thumb
@ The function below was written by hand.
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
@ bubble_sort(int *a, int n): r0 = a, r1 = n. Sorts a[0..n-1] ascending
@ (signed). Pass k compares the first n-1-k pairs, like the C version.
        .thumb_func
        .global bubble_sort
bubble_sort:
        push    {r4, r5}
        subs    r1, #1          @ r1 = pairs to compare in this pass
        ble     bs_done         @ n <= 1: nothing to do
bs_outer:
        movs    r2, r0          @ r2 = pointer to a[j]
        movs    r3, r1          @ r3 = pairs left in this pass
bs_inner:
        ldr     r4, [r2]        @ a[j]
        ldr     r5, [r2, #4]    @ a[j + 1]
        cmp     r4, r5
        ble     bs_noswap       @ already in order (signed)
        str     r5, [r2]        @ swap
        str     r4, [r2, #4]
bs_noswap:
        adds    r2, #4
        subs    r3, #1
        bne     bs_inner
        subs    r1, #1          @ next pass is one pair shorter
        bne     bs_outer
bs_done:
        pop     {r4, r5}
        bx      lr

        .section .rodata
        .align  2
input:  .word   17, -5, 42, 8, 0, 99, -23, 15, 61, 3, -1, 77, 24, 5, 38, -12, 50, 9, 2, 31
        .section .rodata
msg_res: .asciz "result: "
msg_i:  .asciz "INSTRET delta: "
msg_c:  .asciz "\nCYCLES delta: "
