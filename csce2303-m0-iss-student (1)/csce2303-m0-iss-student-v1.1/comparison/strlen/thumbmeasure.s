@ main(void) is not used: entry is _start.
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

    @ Call the string length function
    mov r0, r6
    bl begin

    @ Preserve the function result
    mov r6, r0
    mov r7, r1

    @ Calculate cycle difference
    svc #0x31
    subs r5, r0, r5

    @ Calculate instruction count difference
    svc #0x30
    subs r4, r0, r4

    @ Print string length
    mov r0, r6
    svc #0x13
    movs r0, #10
    svc #0x10

    @ Print instruction count difference
    mov r0, r4
    svc #0x12
    movs r0, #10
    svc #0x10

    @ Print cycle count difference
    mov r0, r5
    svc #0x12
    movs r0, #10
    svc #0x10

    @ Exit
    movs r0, #0
    svc #0
    .ltorg

@ Your original string length function
.global begin
.thumb_func

begin:
    mov r1, r0

loop_len:
    ldrb r2, [r1]
    cmp r2, #0
    beq done_len
    adds r1, #1
    b loop_len

done_len:
    subs r0, r1, r0
    bx lr

.section .rodata,"a"
.balign 4
input_data: .asciz "Cortex-M0 and RV32I"