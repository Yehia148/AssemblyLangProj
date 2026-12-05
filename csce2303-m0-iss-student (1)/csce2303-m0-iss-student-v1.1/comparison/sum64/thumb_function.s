.syntax unified
.cpu cortex-m0
.thumb
.text
.global begin
.thumb_func

begin:
    push {r4, r5} @are callee saved registers, so we save original values before returning to caller
@PUSH saves their original contents on the stack, pop at the end
    movs r1, #16
    movs r2, #0
    movs r3, #0 @stores the values into these registers

sum_loop:
    ldr r4, [r0] @stores the 8 bytes lower first then upper
    ldr r5, [r0, #4]

    adds r2, r2, r4 @r2 stores the lower and the "s" stores the carry
    adcs r3, r5 @adding the upper bits with the carry

    adds r0, #8 @shift to the next 8 bytes, 64 bit integer
    subs r1, #1 @subtract 1 until we reach 0, cause we count to 16
    bne sum_loop @Branches back to the beginning of the loop if r1 has not reached zero.

    mov r0, r2 @stores the final lower 32 bits into r0, final upper 32 into r1
    mov r1, r3

    pop {r4, r5}
    bx lr @restore values of r4 and r5 and return to the caller