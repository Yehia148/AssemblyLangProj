.syntax unified
.cpu cortex-m0
.thumb
.text
.global begin
.thumb_func

begin: 
    mov r1, r0 @first argument is passed through r0, which is the start of the string, and r1 moves through the string char by char

loop_len:
    ldrb r2, [r1]
    cmp r2, #0
    beq done_len @we reach the end of the string when r2 is actually 0
    adds r1, #1
    b loop_len

done_len:
    subs r0, r1, r0 @subtract starting address with end address to get the length of the string
    bx lr @branch and exchange link register, return to caller