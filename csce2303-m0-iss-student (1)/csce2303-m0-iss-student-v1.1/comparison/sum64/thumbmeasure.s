.syntax unified
.cpu cortex-m0
.thumb

.section .vectors,"a"
.word 0x20040000
.word _start

.text
.thumb_func
.global _start

_start:
    ldr r6, =input_data

    @ Record initial instruction count
    svc #0x30
    mov r4, r0

    @ Record initial cycle count
    svc #0x31
    mov r5, r0

    @ Pass the array address and call the function
    mov r0, r6
    bl begin

    @ Preserve both halves of the returned sum
    mov r6, r0
    mov r7, r1

    @ Calculate cycle difference
    svc #0x31
    subs r5, r0, r5

    @ Calculate instruction difference
    svc #0x30
    subs r4, r0, r4

    @ Print upper 32 bits
    mov r0, r7
    svc #0x13
    movs r0, #10
    svc #0x10

    @ Print lower 32 bits
    mov r0, r6
    svc #0x13
    movs r0, #10
    svc #0x10

    @ Print raw instruction count
    mov r0, r4
    svc #0x12
    movs r0, #10
    svc #0x10

    @ Print raw cycle count
    mov r0, r5
    svc #0x12
    movs r0, #10
    svc #0x10

    @ Exit successfully
    movs r0, #0
    svc #0x00

    .ltorg

@ Original handwritten 64-bit sum function

.global begin
.thumb_func

begin:
    push {r4, r5}

    movs r1, #16
    movs r2, #0
    movs r3, #0

sum_loop:
    ldr r4, [r0]
    ldr r5, [r0, #4]

    adds r2, r2, r4
    adcs r3, r5

    adds r0, #8
    subs r1, #1
    bne sum_loop

    mov r0, r2
    mov r1, r3

    pop {r4, r5}
    bx lr

.section .rodata,"a"
.balign 8

input_data:
    .quad 0x00000001FFFFFFF0
    .quad 0x00000002FFFFFFF1
    .quad 0x00000003FFFFFFF2
    .quad 0x00000004FFFFFFF3
    .quad 0x00000005FFFFFFF4
    .quad 0x00000006FFFFFFF5
    .quad 0x00000007FFFFFFF6
    .quad 0x00000008FFFFFFF7
    .quad 0x00000009FFFFFFF8
    .quad 0x0000000AFFFFFFF9
    .quad 0x0000000BFFFFFFFA
    .quad 0x0000000CFFFFFFFB
    .quad 0x0000000DFFFFFFFC
    .quad 0x0000000EFFFFFFFD
    .quad 0x0000000FFFFFFFFE
    .quad 0x00000010FFFFFFFF