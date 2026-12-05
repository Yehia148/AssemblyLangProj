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
    @ Word load from an address that is both misaligned and unmapped.
    ldr r0, =0x40000001 @ Unmapped, and not divisible by four
fault_here:
    ldr r1, [r0] @ UNALIGNED must take priority over BUS
fail:
    movs r0, #1 @ Unexpected continuation or failed precheck
    svc #0x00  @ EXIT(1) means this test failed
    .ltorg
