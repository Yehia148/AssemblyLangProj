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
    svc #0x43 @ calls the trace_off service because the handout requires only the sorting process to be traced, not the array initialization.
    ldr r4, =array @Loads the starting address of the array into r4.
    movs r5, #0 @Initializes r5 to zero, the initial offset from starting address
fill: @This loop generates eight random integers and stores them consecutively in RAM.
    svc #0x32 @ RAND returns a full unsigned word
    str r0, [r4, r5] @ Stores the random integer from r0 into the memory address calculated by r4 + r5, writes four bytes.
    adds r5, #4 @adds the offset
    cmp r5, #32 @checks if r5 has reached its max
    bne fill @if it hasnt, fill it more with another random number
    mov r0, r4 @moves the unsorted array
    movs r1, #32 @the number of bytes to displays
    svc #0x41 @ unsorted bytes on stderr, calls dump_mem

    movs r5, #7 @ Now it represents how many adjacent pairs we need to compare during the current sorting.
    svc #0x42 @ TRACE_ON
outerloop:
    movs r6, #0 @current element index
innerloop:
    lsls r7, r6, #2 @Shifts r6 left by two bits (multiplies by 4) and stores the result in r7.
    adds r7, r4, r7 @Adds the array's starting address to the calculated byte offset.
    ldr r0, [r7] @Loads the current 32-bit array element into r0.
    ldr r1, [r7, #4] @Loads the next 32-bit array element into r1.
    cmp r0, r1 @compares if they are equal
    bls order @ branch ordered if Lower or Same
    str r1, [r7] @if the first is larger than the second, swap their places
    str r0, [r7, #4]
order:
    adds r6, #1 @move on to the next element index for the bubble sort
    cmp r6, r5 @sees if we have reached the amount of adjacent pairs necessary
    blo innerloop @BLO stands for Branch if Lower, if r6 is lower than r5
    subs r5, #1 @Decreases r5 by one because we have completed a sorting pass.
    bne outerloop @if r5 is not zero, there are still sorting passes remaining, so we return to outerloop
    svc #0x43 @ TRACE_OFF

    mov r0, r4 @stores sorted array
    movs r1, #32 @how many bytes we want to display 
    svc #0x41 @ sorted bytes on stderr
    movs r5, #0 @use it as a byre offset again, starting with 0
print:
    ldr r0, [r4, r5] @add the offset
    svc #0x13 @ print each sorted word in hex
    movs r0, #10 @overwrites r0 with the decimal value 10, which is the ASCII code for a newline character
    svc #0x10 @putchar prints newline so that the integers are not right next to each other
    adds r5, #4
    cmp r5, #32 @add bytes until you reach the end, and print them out
    bne print
    movs r0, #0 @exits the program
    svc #0
    .ltorg
.data
.balign 4
array: .space 32