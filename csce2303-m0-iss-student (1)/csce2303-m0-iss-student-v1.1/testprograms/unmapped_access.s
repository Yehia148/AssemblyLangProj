@ main(void) is not used: entry is _start.
.syntax unified
.cpu cortex-m0
.thumb
.section .vectors, "a"
.word 0x20040000
.word _start
.text
.thumb_func
.global _start
_start:
    @ Word load immediately beyond the end of RAM.
    ldr r0, =0x20040000  @ First unmapped byte after RAM
fault_here:
    ldr r1, [r0] @ Aligned but unmapped: BUS
fail:
    movs r0, #1 @ Unexpected continuation
    svc #0x00 @ EXIT(1) means this test failed
    .ltorg
