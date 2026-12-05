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
    @ Aligned word store to read-only ROM.
    ldr r0, =0x00000100 @ Mapped ROM, word aligned
    movs r1, #42 @42 is just arbitrary
fault_here:
    str r1, [r0] @ Writes to ROM must fault
fail:
    movs r0, #1 @ Unexpected continuation
    svc #0x00 @EXIT(1) means this test failed
    .ltorg
