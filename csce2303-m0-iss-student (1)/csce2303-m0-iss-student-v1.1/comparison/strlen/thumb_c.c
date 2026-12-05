#define ISS_CALL __attribute__((naked, noinline, unused)) static
ISS_CALL void iss_putchar(int byte)                     { __asm volatile("svc #0x10\n bx lr"); }
ISS_CALL void iss_puts(const char *text)                 { __asm volatile("svc #0x11\n bx lr"); }
ISS_CALL void iss_putint(int value)                     { __asm volatile("svc #0x12\n bx lr"); }
ISS_CALL void iss_puthex(unsigned value)                { __asm volatile("svc #0x13\n bx lr"); }
ISS_CALL int iss_getchar(void)                          { __asm volatile("svc #0x14\n bx lr"); }
ISS_CALL int iss_getint(void)                           { __asm volatile("svc #0x15\n bx lr"); }
ISS_CALL int iss_read(int fd, void *buf, unsigned n)     { __asm volatile("svc #0x22\n bx lr"); }
ISS_CALL int iss_write(int fd, const void *buf, unsigned n) { __asm volatile("svc #0x23\n bx lr"); }
__attribute__((naked, noreturn)) static void iss_exit(int status) {
    __asm volatile("svc #0x00\n1: b 1b");
}
#undef ISS_CALL
extern unsigned char __bss_start__[], __bss_end__[];
int main(void);
__attribute__((noreturn)) void _start(void) {
    for (unsigned char *p = __bss_start__; p < __bss_end__; ++p) *p = 0;
    iss_exit(main());
}
__attribute__((section(".vectors"), used))
static void *const vectors[2] = { (void *)0x20040000, (void *)_start };
/* ===== end of runtime block: write your program below ===== */

//We used the __asm__() block because it allowed us to:
//control the measurement instructions.
//Read INSTRET and CYCLES directly.
extern int measure_run(void); //inform GCC that there is a function named measure_run that takes no arguments and returns an integer.
__asm__( //we define it using assembly.
    ".syntax unified\n"
    ".cpu cortex-m0\n"
    ".thumb\n"
    ".text\n"
    ".global measure_run\n"
    ".thumb_func\n"
    "measure_run:\n"
    "    push {r4, r5, r6, r7, lr}\n" //preserves registers because the harness modifies them
    "    sub sp, #4\n" //PUSH stores five registers, each occupying four bytes, we need another 4 cause 20 not divisible by 8
    "    ldr r6, =input_data\n" //loads address of input string
    "    svc #0x30\n" //returns the retired instruction count, with the lower 32 bits in r0
    "    mov r4, r0\n" //store that count into r4
    "    svc #0x31\n" //It returns the accumulated cycle count, with the lower 32 bits in r0, storing it into r5
    "    mov r5, r0\n"
    "    mov r0, r6\n"  //Copies the input string address into r0.
    "    bl measured\n" //to the original C function
    "    mov r6, r0\n" //After measured returns, r0 contains the string length, which is 19
    "    mov r7, r1\n" //keeps it similar to 64-bit implementation
    "    svc #0x31\n" //obtains number of cycles, then their difference, same with instruction count
    "    subs r5, r0, r5\n"
    "    svc #0x30\n"
    "    subs r4, r0, r4\n"
    "    mov r0, r6\n" //retrieved saved string length, print it in hexadecimal, load newline character and print newline
    "    svc #0x13\n"
    "    movs r0, #10\n"
    "    svc #0x10\n"
    "    mov r0, r4\n" //prints raw instruction count, followed by load newline character and print newline
    "    svc #0x12\n"
    "    movs r0, #10\n"
    "    svc #0x10\n"
    "    mov r0, r5\n" //print cycle count, followed by newline
    "    svc #0x12\n"
    "    movs r0, #10\n"
    "    svc #0x10\n"
    "    movs r0, #0\n" //function measure run returns zero, sp back to normal and retrieve the registers with pop
    "    add sp, #4\n"
    "    pop {r4, r5, r6, r7, pc}\n"
    "    .ltorg\n" //defines input addition
    ".section .rodata,\"a\"\n"
    ".balign 4\n"
    "input_data: .asciz \"Cortex-M0 and RV32I\"\n"
    "\n"
    ".text\n"
);

unsigned measured(const char *s) {
    const char *p = s;
    while (*p != '\0') ++p;
    return (unsigned)(p - s);
}

int main(void) { return measure_run(); } //calls the measure run