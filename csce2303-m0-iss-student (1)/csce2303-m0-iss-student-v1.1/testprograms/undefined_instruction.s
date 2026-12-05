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

fault_here:
    bkpt #0 @ BKPT must raise UNDEFINED in this ISS, bkpt is not made
fail:
    movs r0, #1 @ Unexpected continuation or failed precheck
    svc #0x00 @ EXIT(1) means this test failed
    .ltorg
