@ main(void) is not used: entry is _start.
@ Recursive Fibonacci of 15: hand-written Thumb
@ The function below was written by hand.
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
@ fib(int n): r0 = n, returns fib(n) in r0. fib(0) = 0, fib(1) = 1.
        .thumb_func
        .global fib
fib:
        cmp     r0, #1
        ble     fib_base        @ n < 2: return n
        push    {r4, r5, lr}
        movs    r4, r0          @ r4 = n
        subs    r0, #1
        bl      fib             @ fib(n - 1)
        movs    r5, r0          @ r5 = fib(n - 1)
        subs    r0, r4, #2
        bl      fib             @ fib(n - 2)
        adds    r0, r0, r5
        pop     {r4, r5, pc}
fib_base:
        bx      lr

        .section .rodata
msg_res: .asciz "result: "
msg_i:  .asciz "INSTRET delta: "
msg_c:  .asciz "\nCYCLES delta: "
