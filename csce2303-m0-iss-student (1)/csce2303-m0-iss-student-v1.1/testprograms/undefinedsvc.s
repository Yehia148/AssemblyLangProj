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
    @ Supported SVC instruction with an unsupported service number.
fault_here:
    svc #0x7f @ Unknown service number
fail:
    movs r0, #1 @ Unexpected continuation
    svc #0x00 @ EXIT(1) means this test failed
    .ltorg