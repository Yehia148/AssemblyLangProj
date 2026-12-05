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
    @ Invalid descriptor/zero-byte/EOF checks followed by a WRITE spanning the RAM boundary.
    @ Invalid descriptors must return -9 before pointer validation.
    ldr r1, =0x40000000  @ buffer address unmapped
    movs r2, #1 @number of bytes
    movs r0, #1 @ READ only accepts fd 0, file descriptor
    svc #0x22
    movs r3, #9
    cmn r0, r3 @ Return value + 9 must be zero, CMN stands for Compare Negative. It adds two values and updates the condition flags without storing the result.
    bne fail @if we dont get -9 + 9 =0, its a fail (-9 cause of the invalid descriptor)

    movs r0, #0 @ WRITE only accepts fd 1 or 2, otherwise invalid descriptor
    svc #0x23
    cmn r0, r3 @-9 + 9 again should be zero, if not its a fail
    bne fail

    @ Zero-length transfers must not access the pointer.
    movs r2, #0
    movs r0, #0 @Even though the address is invalid, we are requesting zero bytes. the simulator should not access memory at all.
    svc #0x22 @should return 0, if not, its a fail
    cmp r0, #0
    bne fail
    movs r0, #1 @Even though the address is invalid, we are requesting zero bytes. the simulator should not access memory at all.
    svc #0x23 @even with write we should get zero, otherwise its a fail
    cmp r0, #0
    bne fail

    @ With empty stdin, even READ of one byte must not access memory.
    movs r0, #0 
    movs r2, #1 @zero available input bytes
    svc #0x22
    cmp r0, #0 @read should return 0 despite the address being unmapped, otherwise it failed
    bne fail

    @ Put a recognizable byte at the last valid RAM address.
    ldr r1, =0x2003ffff @RAM ends at 0x2003FFFF
    movs r3, #65 @ ASCII 'A'
    strb r3, [r1] @stores lower byte of r3 into r1
    movs r0, #1 @print to stdout
    movs r2, #2 @print two bytes, Second byte would be outside RAM
fault_here:
    svc #0x23 @ calls write service, Must fault BEFORE printing even the 'A'
fail:
    movs r0, #1 @ Unexpected continuation 
    svc #0x00 @ EXIT(1) means this test failed
    .ltorg
