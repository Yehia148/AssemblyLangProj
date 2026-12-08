/*   Build: g++ -std=c++17 -O2 -Wall -Wextra -o iss iss.cpp */
#include <cstdio>
#include <cstdlib>
#include <cstdint>
#include <cstring>
#include <algorithm>
#include <deque>
#include <fstream>
#include <string>
#include <vector>
#include <cerrno>
#ifdef _WIN32
#include <fcntl.h>
#include <io.h>
#endif

using namespace std;

constexpr uint32_t ROM_BASE = 0x00000000u;
constexpr uint32_t ROM_SIZE = (1u << 20);
constexpr uint32_t RAM_BASE = 0x20000000u;
constexpr uint32_t RAM_SIZE = (256u << 10);
constexpr uint64_t MAX_INSTR = 100000000ull;

uint8_t  rom[ROM_SIZE], ram[RAM_SIZE];
uint32_t r[16];
int  N, Z, C, V;
uint64_t instret;

// Cycle counting extension (section 8): course cycle model.
uint64_t cycles;            // cycles so far
unsigned data_accesses;     // data memory accesses by the current instruction
bool branch_taken;          // the current instruction changed the flow


uint64_t max_instr = MAX_INSTR;
uint32_t seed = 2463534242u;
string cpu = "m0";
FILE* trace_file = nullptr;
int exit_status = -1;
bool trace_enabled = true; //determines whether instructions should currently be recorded in that file.

struct TextRange {
    uint32_t start, end;
};
struct MemWrite {
    uint32_t address, value;
    int size;
};
bool compare_writes(const MemWrite& a, const MemWrite& b) //used in the stable sort of write trace
{
    return a.address < b.address;
}
vector<TextRange> text_ranges;
vector<MemWrite> writes;

void fault_at(const char* kind, uint32_t pc)
{
    fprintf(stderr, "FAULT %s at pc=0x%08x\n", kind, unsigned(pc));
    exit(255);
}

void fault(const char* kind) 
{
    fault_at(kind, r[15]);
} //Instead of passing the PC manually every time a fault occurs, it automatically obtains the current PC from r[15].

uint8_t *mem_ptr(uint32_t addr)
{
    if (addr-ROM_BASE<ROM_SIZE) return &rom[addr-ROM_BASE];
    if (addr-RAM_BASE<RAM_SIZE) return &ram[addr-RAM_BASE];
    return nullptr;
}

uint32_t read_mem(uint32_t addr, int size)
{
    if (addr % size) fault("UNALIGNED");
    uint8_t *p = mem_ptr(addr);
    if (!p || !mem_ptr(addr + unsigned(size - 1))) fault("BUS");
    uint32_t v = 0;
    for (int i = size - 1; i >= 0; i--)
        v = (v << 8) | p[i];
    return v;
}

void write_mem(uint32_t addr, uint32_t v, int size)
{
    if (addr % size) fault("UNALIGNED");
    if (addr - RAM_BASE > RAM_SIZE - unsigned(size)) fault("BUS");
    for (int i = 0; i < size; i++)
        ram[addr - RAM_BASE + i] = (uint8_t)(v >> (8 * i));

    // Member C: retain each instruction's RAM writes for the trace.
    if (trace_file) {//0x000000FF for 1 byte, 0x0000FFFF for 2 bytes
        uint32_t mask = size == 4 ? 0xffffffffu : (1u << (8 * size)) - 1u;
        writes.push_back({addr, v & mask, size}); //captures the writes in a vector
    }
}


void load_error() {
    fprintf(stderr, "load error\n");
    exit(253);
} //handles errors that occur while loading the executable dump
int hex_digit(char c) { //hex to digit conversion for numbers, uppercase and lowercase
    if (c >= '0' && c <= '9') return c-'0'; // 0 is 48
    if (c >= 'a' && c <= 'f') return c-'a'+10;
    if (c >= 'A' && c <= 'F') return c-'A'+ 10;
    return -1;
}
void load_dump(const char* path)
{
    ifstream in(path);
    if (!in) load_error();
    memset(rom, 0, sizeof rom);
    memset(ram, 0, sizeof ram);
    text_ranges.clear();
    string line;
    bool in_text = false;
    while (getline(in, line)) {
        if (line.find("Hex dump of section") != string::npos) { //skip the titles
            in_text = line.find("'.text'") != string::npos;
            continue;
        }
        auto first = line.find_first_not_of(" \t\r"); //finds first non-whitespace character
        if (first == string::npos || line.compare(first, 2, "0x") != 0) continue; //line is empty or contains whitespace, or the first two characters after first dont start with 0x
        auto addr_end = line.find_first_of(" \t", first); //finds the end of the address, first whitspace after first
        if (addr_end == string::npos || addr_end == first + 2) load_error(); //if end isnt found or ends abruptly
        uint64_t addr = 0;
        for (auto i = first + 2; i < addr_end; ++i) {
            int d = hex_digit(line[i]); //converts the address to digits
            if (d < 0 || addr > 0x0fffffffu) load_error(); //not valid hex digit or cannot shift the address anymore
            addr = addr * 16 + unsigned(d);
        } //multiplying by 16 shifts the existing hexadecimal digits one position to the left, hex base 16
        const uint64_t start = addr;

        string field = line.substr(addr_end + 1, 35); //grabs remainder of the field after the address
        for (size_t i = 0; i < field.size();) {
            if (field[i] == ' ' || field[i] == '\t' || field[i] == '\r') { ++i; continue; } //no need for whitespace
            int hi = hex_digit(field[i]); //obtains first half of the byte and converts it to digit
            int lo = i + 1 < field.size() ? hex_digit(field[i + 1]) : -1;//obtains byte lower half
            if (hi < 0 || lo < 0 || addr > 0xffffffffull) load_error(); //prevents from writing improper bytes or to an inaccessible address above the max
            auto p = mem_ptr(uint32_t(addr));
            if (!p) load_error();
            *p = uint8_t(hi * 16 + lo); //sets up the byte
            ++addr; i += 2; //next byte, next address
        }
        if (in_text && addr > start) { //store in text range if we are in the .text region. addr greater than byte ensures that atleast 1 byte was successfully loaded
            if (!text_ranges.empty() && text_ranges.back().end == start) //checks whether the previous range ends exactly where the new range begins.
                text_ranges.back().end = uint32_t(addr); //extends the previous range to include the newly loaded bytes.
            else text_ranges.push_back({uint32_t(start), uint32_t(addr)});
        }
    }
    if (in.bad()) load_error(); //any errors while reading the dump
}

void reset()
{
    fill(r, r + 16, 0u);
    N = Z = C = V = 0;
    instret = 0;
    cycles = 0;
    exit_status = -1;
    trace_enabled = true;
    writes.clear();
    r[13] = read_mem(0, 4) & ~3u; //intiializes sp
    uint32_t pc = read_mem(4, 4);
    r[15] = pc;
    if (!(pc & 1)) fault("INVSTATE"); //extracts LSB of PC
    r[15] = pc & ~1u; //clears thumb indicator bit, ensures PC is halfword aligned
    r[14] = 0xFFFFFFFFu; //intializes the Link Register
}

void set_nz(uint32_t x) { N = x >> 31; Z = (x == 0); } 
uint32_t add_with_carry(uint32_t a, uint32_t b, uint32_t carry)
{
    uint64_t sum = uint64_t(a) + uint64_t(b) + carry;
    uint32_t result = uint32_t(sum);

    set_nz(result);
    C = int(sum >> 32);
    V = int((~(a ^ b) & (a ^ result)) >> 31);

    return result;
}
uint32_t subtract(uint32_t a, uint32_t b)
{
    return add_with_carry(a, ~b, 1);
}
bool condition_passed(unsigned condition)
{
    switch (condition) {
        case 0:  return Z == 1;               // eq
        case 1:  return Z == 0;               // ne
        case 2:  return C == 1;               // cs / hs
        case 3:  return C == 0;               // cc / lo
        case 4:  return N == 1;               // mi
        case 5:  return N == 0;               // pl
        case 6:  return V == 1;               // vs
        case 7:  return V == 0;               // vc
        case 8:  return C == 1 && Z == 0;     // hi
        case 9:  return C == 0 || Z == 1;     // ls
        case 10: return N == V;               // ge
        case 11: return N != V;               // lt
        case 12: return Z == 0 && N == V;     // gt
        case 13: return Z == 1 || N != V;     // le
        default:
            fault("UNDEFINED");
            return false;
    }
}
// Shifts a value and sets the flags.
// type: 0 = LSL, 1 = LSR, 2 = ASR, 3 = ROR
// amount: how many places to shift
uint32_t shift_value(uint32_t value, unsigned type, unsigned amount)
{
    uint32_t result = value;

    // Shift by 0: nothing changes and C stays the same
    if (amount == 0) {
        set_nz(result);
        return result;
    }

    // LSL: shift left, fill with 0s
    if (type == 0) {
        if (amount < 32) {
            // C = last bit pushed out on the left
            C = (value >> (32 - amount)) & 1;
            result = value << amount;
        } else {
            // 32 or more: everything is shifted out
            C = 0;
            if (amount == 32)
                C = value & 1;      // at exactly 32, bit 0 is the last one out
            result = 0;
        }
    }

    // LSR: shift right, fill with 0s
    else if (type == 1) {
        if (amount < 32) {
            // C = last bit pushed out on the right
            C = (value >> (amount - 1)) & 1;
            result = value >> amount;
        } else {
            // 32 or more: everything is shifted out
            C = 0;
            if (amount == 32)
                C = value >> 31;    // at exactly 32, bit 31 is the last one out
            result = 0;
        }
    }

    // ASR: shift right, fill with copies of the sign bit
    else if (type == 2) {
        bool negative = (value >> 31) != 0;

        if (amount < 32) {
            // C = last bit pushed out on the right
            C = (value >> (amount - 1)) & 1;
            result = value >> amount;

            // if the number was negative, fill the top with 1s
            if (negative)
                result |= 0xffffffffu << (32 - amount);
        } else {
            // 32 or more: every bit becomes the sign bit
            C = negative;
            result = 0;

            if (negative)
                result = 0xffffffffu;
        }
    }

    // ROR: rotate right, bits that fall off come back in on the left
    else if (type == 3) {
        // rotating by 32 gets back to the start, so only the remainder matters
        unsigned rotation = amount % 32;

        if (rotation != 0)
            result = (value >> rotation) |
                     (value << (32 - rotation));

        // C = top bit of the result
        C = result >> 31;
    }

    // set N and Z from the result
    set_nz(result);
    return result;
}
deque<int> pending_input;  //deque is more efficient than vectors at pushing and popping to the front
int get_byte() {
    if (pending_input.empty()) return getchar(); //reads the next character from standard input (stdin), from stdio lib
    int c = pending_input.front();
    pending_input.pop_front();
    return c;
}
void unread_byte(int c) { if (c != EOF) pending_input.push_front(c); }//return it back if its not what we request/look for
bool ascii_space(int c) { return c == ' ' || (c >= 9 && c <= 13); } //space or not
bool digit(int c) { return c >= '0' && c <= '9'; } //is the char a digit or not
uint32_t get_int() {
    int c;
    do { c = get_byte(); } while (ascii_space(c)); //make sure c isnt a whitespace
    int sign = 0;
    if (c == '+' || c == '-') { sign = c; c = get_byte(); } //store a sign if it is present
    if (!digit(c)) {
        unread_byte(c); //if the next number after the sign is not a number, then this isnt an integer and return everything
        if (sign) unread_byte(sign);
        return 0;
    }
    uint32_t value = 0;
    do {
        value = value * 10u + unsigned(c - '0'); //shift the digits base 10 and add the new number
        c = get_byte();
    } while (digit(c)); //keep repeat so long as you get consecutive digits
    unread_byte(c); //return the first non digit
    return sign == '-' ? 0u - value : value; //if negative, subtract from 0 (2's comp representation)
}

void svc(int n)
{
    switch (n) {
    case 0x00: exit_status = int(r[0] & 0xffu); break;
    case 0x10: putchar(r[0] & 0xffu); break;
    case 0x11: { 
        uint32_t a = r[0];
        for (;;) {
            uint32_t byte = read_mem(a++, 1);
            if (!byte) break;
            putchar(int(byte));
        }
        break;
    }
    case 0x12: {
        int64_t value = r[0];
        if (r[0] & 0x80000000u) value -= (int64_t(1) << 32);
        printf("%lld", static_cast<long long>(value));
        break;
    }
    // Member C: new console services.
    case 0x13: printf("0x%08X", unsigned(r[0])); break;
    case 0x14: {
        int c = get_byte();
        r[0] = c == EOF ? 0xffffffffu : uint32_t(c);
        break;
    }
    case 0x15: r[0] = get_int(); break;
   
    case 0x30: { uint64_t total = instret + 1; //this is for instret, retired instructions
        r[0] = uint32_t(total); //stores lower half of the total
         r[1] = uint32_t(total >> 32); break; //upper half
        }
case 0x40: { //this is for DUMP_REGS
    for (int i = 0; i < 13; ++i)
        fprintf(stderr, "r%d=%08x ", i, unsigned(r[i]));
    fprintf(stderr, "sp=%08x lr=%08x pc=%08x NZCV=%d%d%d%d\n", unsigned(r[13]), unsigned(r[14]), unsigned(r[15]), N, Z, C, V);
    break; //prints SP, LR, PC and the flag, stderr because it is debugging info, unsigned because the fprintf expects it
}
case 0x22: { //this is for READ, reads from user and stores in RAM
    if (r[0] != 0) {//r0 is file descriptor, only accepts 0, which is stdin
        r[0] = 0xfffffff7u; //twos comp representation of -9, meaning invalid descriptor
        break;
    }
    uint32_t addr = r[1]; //extracts destination address 
    uint32_t count = r[2]; //extracts number of bytes
    vector<uint8_t> bytes; //temporary vector that stores bytes before putting in RAM

    for (uint32_t i = 0; i < count; ++i) {
        int c = get_byte(); //read one byte at a time till we reached the desired count
        if (c == EOF) break;
        uint64_t a = uint64_t(addr) + i;  //64 bits to prevent any overflow

        if (a < RAM_BASE || a >= uint64_t(RAM_BASE) + RAM_SIZE) //if the size doesnt fit in RAM or address DNE, throw fault
            fault("BUS");
        bytes.push_back(uint8_t(c)); //adds the read byte into the vector
    }

    for (size_t i = 0; i < bytes.size(); ++i)
        ram[addr - RAM_BASE + i] = bytes[i]; //copies the bytes into RAMS
    r[0] = uint32_t(bytes.size()); //returns number of bytes read
    break;
}
case 0x23: {
    uint32_t fd = r[0]; //only accepts file descriptors stdout and stderr
    if (fd != 1 && fd != 2) {
        r[0] = 0xfffffff7u; //sign of error, invalid descriptor
        break;
    }
    uint32_t addr = r[1]; //extracts starting memory address
    uint32_t count = r[2]; //extracts number of bytes to output

    if (count == 0) { //if the count is zero, just return zero, dont access memory
        r[0] = 0;
        break;
    }
    uint64_t end = uint64_t(addr) + count; //extracting ending memory address

    bool in_rom = addr - ROM_BASE < ROM_SIZE && end <= uint64_t(ROM_BASE) + ROM_SIZE; //checks if address is in ROM or RAM
    bool in_ram = addr - RAM_BASE < RAM_SIZE && end <= uint64_t(RAM_BASE) + RAM_SIZE;
    if (!in_rom && !in_ram) //if its in neither, throw a  fault
        fault("BUS");
    FILE* stream = fd == 1 ? stdout : stderr; //if the file descriptor is 1, output to stdout, if 2 then stderr
    r[0] = uint32_t(fwrite(mem_ptr(addr), 1, count, stream)); //pointer to memory, size of each element in bytes, #of elements, destination
    break; //fwrite returns number of elements successfully written into r0
}
case 0x31: { // CYCLES, counting this SVC (1 cycle)
    uint64_t total = cycles + 1;
    r[0] = uint32_t(total);             // lower half
    r[1] = uint32_t(total >> 32);       // upper half
    break;
}
case 0x32: { // RAND, as mentioned in the handout
    seed ^= seed << 13;
    seed ^= seed >> 17;
    seed ^= seed << 5;
    r[0] = seed;
    break;
}
case 0x42: { // TRACE_ON
    trace_enabled = true;
    break;
}
case 0x43: { // TRACE_OFF
    trace_enabled = false;
    break;
}
case 0x41: { // DUMP_MEM writes address-prefixed rows of hexadecimal bytes to stderr,
    uint32_t addr = r[0]; //arguments are passed through these specific registers, starting mem address
    uint32_t count = r[1]; //number of bytes to display
    if (count == 0) break;
    uint64_t end = uint64_t(addr) + count; //the addition of addr and count may exceed 32 bits, which is why we use 64. cast the address first to avoid overflow in the result
    bool in_rom = addr - ROM_BASE < ROM_SIZE &&end <= uint64_t(ROM_BASE) + ROM_SIZE; //check if the address plus its count size are in memory
    bool in_ram = addr - RAM_BASE < RAM_SIZE && end <= uint64_t(RAM_BASE) + RAM_SIZE;
 if (!in_rom && !in_ram)
        fault("BUS");
   for (uint32_t i = 0; i < count; ++i) {

        if (i % 16 == 0) //start new row every 16 bytes for readability
            fprintf(stderr, "%08x:", unsigned(addr + i));

        fprintf(stderr, " %02x", unsigned(read_mem(addr + i, 1))); //Reads one byte from memory and prints it as two hexadecimal digits.

        if (i % 16 == 15 || i + 1 == count)  //Prints a newline when either: We reach the end of a 16-byte row or We reach the final requested byte.
            fprintf(stderr, "\n");
    }

    break;
}
 default: fault("UNDEFINED");
    }
}

void write_trace(uint32_t pc, uint16_t hw, uint16_t hw2, bool wide, const uint32_t before[16])
{
   if (!trace_file || !trace_enabled) return;
    fprintf(trace_file, "%08x %04x", unsigned(pc), unsigned(hw)); //write the program counter with the 16 bit instruction
    if (wide) fprintf(trace_file, "%04x", unsigned(hw2)); //if its 32 bit instruction, append
    for (int i = 0; i < 15; ++i) {
        if (r[i] == before[i]) continue; //checks to see if any registers changed, if not, move on
        if (i < 13) fprintf(trace_file, " r%d=%08x", i, unsigned(r[i])); //writes up the regiser that changed
        else fprintf(trace_file, " %s=%08x", i == 13 ? "sp" : "lr", unsigned(r[i]));
    } //if 13, print sp with it, if 14, print lr with it
    stable_sort(writes.begin(), writes.end(), compare_writes); //alogrithm to sort memory "compare writes" is the function that determines the condition for sorting 

    for (const auto& w : writes) //writes up all of the writes in the trace
        fprintf(trace_file, " [%08x]=%0*x", unsigned(w.address), w.size * 2, unsigned(w.value));
    fprintf(trace_file, " NZCV=%d%d%d%d\n", N, Z, C, V); //writes the flags
}

uint16_t fetch_halfword(uint32_t addr) { //used for step
    if (addr & 1u) fault_at("UNALIGNED", addr); //first bit needs to be 0 to be aligned
    if (!mem_ptr(addr) || !mem_ptr(addr + 1u)) fault_at("BUS", addr); //if the next byte cant be accessed, its an error
    return uint16_t(read_mem(addr, 2)); //return the two byte halfword at the address
}

bool execute_b(uint16_t hw, uint16_t hw2, bool wide, uint32_t pc, uint32_t& next){
 // ---- BL: the only 32-bit instruction (call a function) ----
    if (wide) {
        // first half must start with 11110
        if ((hw & 0xf800) != 0xf000)
            return false;

        // second half must have bits 15, 14 and 12 set
        if ((hw2 & 0xd000) != 0xd000)
            return false;

        // take out the sign bit and the two scrambled bits J1, J2
        unsigned sign = (hw >> 10) & 1;
        unsigned j1 = (hw2 >> 13) & 1;
        unsigned j2 = (hw2 >> 11) & 1;

        // unscramble them: I = NOT(J XOR sign)
        unsigned i1 = 1 ^ (j1 ^ sign);
        unsigned i2 = 1 ^ (j2 ^ sign);

        // glue all the pieces of the offset back together
        uint32_t bits = (sign << 24) |
                        (i1 << 23) |
                        (i2 << 22) |
                        ((hw & 0x3ff) << 12) |
                        ((hw2 & 0x7ff) << 1);

        int32_t offset = int32_t(bits);

        // if the sign bit is set, the offset is negative (jump backward)
        if (sign == 1)
            offset -= 0x02000000;

        // save the return address (next instruction, bit 0 set) in lr
        r[14] = (pc + 4u) | 1u;

        // jump: pc reads as current address + 4
        next = pc + 4u + uint32_t(offset);
        branch_taken = true;

        return true;
    }

    // ---- LSLS / LSRS / ASRS by a fixed number ----
    // pattern 000xx, but not 00011 (that is ADD/SUB below)
    if ((hw & 0xe000) == 0x0000 &&
        (hw & 0x1800) != 0x1800) {
        unsigned type = (hw >> 11) & 3;         // 0 LSL, 1 LSR, 2 ASR
        unsigned amount = (hw >> 6) & 31;
        unsigned source = (hw >> 3) & 7;
        unsigned destination = hw & 7;

        // for LSR and ASR, an amount of 0 means 32
        if (type != 0 && amount == 0)
            amount = 32;

        r[destination] = shift_value(r[source], type, amount);

        return true;
    }

    // ---- ADDS / SUBS with three registers or a 3-bit number ----
    if ((hw & 0xf800) == 0x1800) {
        unsigned destination = hw & 7;
        unsigned source = (hw >> 3) & 7;
        unsigned operand = (hw >> 6) & 7;

        uint32_t value;

        // bit 10 says whether the operand is a number or a register
        if (hw & 0x0400)
            value = operand;
        else
            value = r[operand];

        // bit 9 says subtract or add
        if (hw & 0x0200)
            r[destination] = subtract(r[source], value);
        else
            r[destination] = add_with_carry(r[source], value, 0);

        return true;
    }

    // ---- MOVS / CMP / ADDS / SUBS with an 8-bit number ----
    if ((hw & 0xe000) == 0x2000) {
        unsigned operation = (hw >> 11) & 3;
        unsigned destination = (hw >> 8) & 7;
        uint32_t value = hw & 0xff;

        if (operation == 0) {                   // MOVS: sets N and Z only
            r[destination] = value;
            set_nz(value);
        }
        else if (operation == 1) {              // CMP: flags only, no result
            subtract(r[destination], value);
        }
        else if (operation == 2) {              // ADDS
            r[destination] =
                add_with_carry(r[destination], value, 0);
        }
        else {                                  // SUBS
            r[destination] = subtract(r[destination], value);
        }

        return true;
    }

    // ---- the 16 operations between two low registers ----
    // the destination is also the first operand: op r0, r1 means r0 = r0 op r1
    if ((hw & 0xfc00) == 0x4000) {
        unsigned operation = (hw >> 6) & 15;
        unsigned source = (hw >> 3) & 7;
        unsigned destination = hw & 7;

        uint32_t a = r[destination];
        uint32_t b = r[source];

        if (operation == 0) {                   // ANDS
            r[destination] = a & b;
            set_nz(r[destination]);
        }
        else if (operation == 1) {              // EORS (XOR)
            r[destination] = a ^ b;
            set_nz(r[destination]);
        }
        else if (operation == 2) {              // LSLS by register (bottom byte only)
            r[destination] = shift_value(a, 0, b & 0xff);
        }
        else if (operation == 3) {              // LSRS by register
            r[destination] = shift_value(a, 1, b & 0xff);
        }
        else if (operation == 4) {              // ASRS by register
            r[destination] = shift_value(a, 2, b & 0xff);
        }
        else if (operation == 5) {              // ADCS: add with carry
            r[destination] = add_with_carry(a, b, C);
        }
        else if (operation == 6) {              // SBCS: subtract with borrow
            r[destination] = add_with_carry(a, ~b, C);
        }
        else if (operation == 7) {              // RORS by register
            r[destination] = shift_value(a, 3, b & 0xff);
        }
        else if (operation == 8) {              // TST: AND, flags only
            set_nz(a & b);
        }
        else if (operation == 9) {              // NEGS: 0 - b
            r[destination] = subtract(0, b);
        }
        else if (operation == 10) {             // CMP: subtract, flags only
            subtract(a, b);
        }
        else if (operation == 11) {             // CMN: add, flags only
            add_with_carry(a, b, 0);
        }
        else if (operation == 12) {             // ORRS
            r[destination] = a | b;
            set_nz(r[destination]);
        }
        else if (operation == 13) {             // MULS: keep the low 32 bits
            r[destination] = uint32_t(uint64_t(a) * b);
            set_nz(r[destination]);
        }
        else if (operation == 14) {             // BICS: clear the bits set in b
            r[destination] = a & ~b;
            set_nz(r[destination]);
        }
        else {                                  // MVNS: flip all bits
            r[destination] = ~b;
            set_nz(r[destination]);
        }

        return true;
    }

    // ---- ADD / CMP / MOV with high registers, and BX / BLX ----
    // these can reach r8 to r15; only CMP changes the flags
    if ((hw & 0xfc00) == 0x4400) {
        unsigned operation = (hw >> 8) & 3;
        unsigned source = (hw >> 3) & 15;
        unsigned destination = (hw & 7) | ((hw >> 4) & 8);

        uint32_t a = r[destination];
        uint32_t b = r[source];

        // reading pc gives the current address + 4
        if (destination == 15)
            a = pc + 4u;

        if (source == 15)
            b = pc + 4u;

        if (operation == 3) {                   // BX / BLX
            if ((hw & 7) != 0)
                fault("UNDEFINED");

            // the target must be a Thumb address (bit 0 set)
            if ((b & 1) == 0)
                fault("INVSTATE");

            // BLX also saves the return address in lr
            if (hw & 0x0080)
                r[14] = (pc + 2u) | 1u;

            next = b & ~1u;
            branch_taken = true;
        }
        else if (operation == 1) {              // CMP: flags only
            subtract(a, b);
        }
        else {                                  // ADD or MOV, no flags
            uint32_t result;

            if (operation == 0)
                result = a + b;
            else
                result = b;

            if (destination == 15) {            // writing pc is a jump (bit 0 ignored)
                next = result & ~1u;
                branch_taken = true;
            }
            else if (destination == 13)         // sp must stay a multiple of 4
                r[13] = result & ~3u;
            else
                r[destination] = result;
        }

        return true;
    }

    // ---- ADR and ADD rd, sp, #number ----
    // rd = (pc or sp) + number * 4, no flags
    if ((hw & 0xf000) == 0xa000) {
        unsigned destination = (hw >> 8) & 7;
        uint32_t offset = (hw & 0xff) * 4u;
        uint32_t base;

        if (hw & 0x0800)
            base = r[13];                       // ADD rd, sp, #number
        else
            base = (pc + 4u) & ~3u;             // ADR: pc + 4 rounded down to 4

        r[destination] = base + offset;

        return true;
    }

    // ---- ADD sp / SUB sp by a number ----
    if ((hw & 0xff00) == 0xb000) {
        uint32_t offset = (hw & 0x7f) * 4u;

        if (hw & 0x0080)
            r[13] -= offset;
        else
            r[13] += offset;

        r[13] &= ~3u;                           // sp must stay a multiple of 4

        return true;
    }
    if ((hw & 0xff00) == 0xb200) {
        unsigned operation = (hw >> 6) & 3;
        unsigned source = (hw >> 3) & 7;
        unsigned destination = hw & 7;
        uint32_t value = r[source];

        if (operation == 0)                     // SXTH: copy bit 15 upward
            value = (value & 0x8000u) ? (value | 0xffff0000u) : (value & 0xffffu);
        else if (operation == 1)                // SXTB: copy bit 7 upward
            value = (value & 0x80u) ? (value | 0xffffff00u) : (value & 0xffu);
        else if (operation == 2)                // UXTH: keep the low 16 bits
            value &= 0xffffu;
        else                                    // UXTB: keep the low 8 bits
            value &= 0xffu;

        r[destination] = value;

        return true;
    }

    if ((hw & 0xffc0) == 0xba00) {
        unsigned source = (hw >> 3) & 7;
        unsigned destination = hw & 7;
        uint32_t value = r[source];

        r[destination] = (value >> 24) |
                         ((value >> 8) & 0x0000ff00u) |
                         ((value << 8) & 0x00ff0000u) |
                         (value << 24);

        return true;
    }
    if ((hw & 0xf000) == 0xd000) {
        unsigned condition = (hw >> 8) & 15;

        if (condition == 15)
            return false;

        if (condition == 14)
            fault("UNDEFINED");

        int32_t offset = hw & 0xff;

        if (offset >= 128)
            offset -= 256;

        if (condition_passed(condition)) {
            next = pc + 4u + uint32_t(offset * 2);
            branch_taken = true;
        }

        return true;
    }

    return false;
}

enum class MemMode {
    None, Literal, Register, Immediate, Stack, Multiple, Push, Pop
};

struct MemOp {
    MemMode mode = MemMode::None;
    const char* name = "";
    unsigned rd = 0, rn = 0, rm = 0, offset = 0, list = 0;
    int size = 4;
    bool load = false, sign = false;
};

MemOp decode_memory(uint16_t hw) {
    MemOp m;
    if ((hw & 0xf800) == 0x4800) {
        m.mode = MemMode::Literal; m.name = "ldr"; m.load = true;
        m.rd = (hw >> 8) & 7; m.rn = 15; m.offset = (hw & 255) * 4u;
    } else if ((hw & 0xf000) == 0x5000) {
        static const char* names[] = {
            "str", "strh", "strb", "ldrsb", "ldr", "ldrh", "ldrb", "ldrsh"
        };
        static const int sizes[] = {4, 2, 1, 1, 4, 2, 1, 2};
        unsigned op = (hw >> 9) & 7;
        m.mode = MemMode::Register; m.name = names[op]; m.size = sizes[op];
        m.load = op >= 3; m.sign = op == 3 || op == 7;
        m.rd = hw & 7; m.rn = (hw >> 3) & 7; m.rm = (hw >> 6) & 7;
    } else if ((hw & 0xe000) == 0x6000 || (hw & 0xf000) == 0x8000) {
        m.mode = MemMode::Immediate; m.load = (hw & 0x0800) != 0;
        m.size = (hw & 0xf000) == 0x8000 ? 2 : ((hw & 0x1000) ? 1 : 4);
        m.name = m.size == 4 ? (m.load ? "ldr" : "str") :
                 m.size == 2 ? (m.load ? "ldrh" : "strh") : (m.load ? "ldrb" : "strb");
        m.rd = hw & 7; m.rn = (hw >> 3) & 7; m.offset = ((hw >> 6) & 31) * m.size;
    } else if ((hw & 0xf000) == 0x9000) {
        m.mode = MemMode::Stack; m.load = (hw & 0x0800) != 0;
        m.name = m.load ? "ldr" : "str"; m.rn = 13;
        m.rd = (hw >> 8) & 7; m.offset = (hw & 255) * 4u;
    } else if ((hw & 0xf600) == 0xb400) {
        m.load = (hw & 0x0800) != 0;
        m.mode = m.load ? MemMode::Pop : MemMode::Push;
        m.name = m.load ? "pop" : "push"; m.rn = 13; m.list = hw & 255;
        if (hw & 0x0100) m.list |= 1u << (m.load ? 15 : 14);
    } else if ((hw & 0xf000) == 0xc000) {
        m.mode = MemMode::Multiple; m.load = (hw & 0x0800) != 0;
        m.name = m.load ? "ldmia" : "stmia"; m.rn = (hw >> 8) & 7; m.list = hw & 255;
    }
    return m;
}

bool execute_a(uint16_t hw, bool wide, uint32_t pc, uint32_t& next) {
    if (wide) return false;
    MemOp m = decode_memory(hw);
    if (m.mode == MemMode::None) return false;

    // Multiple transfers visit registers in ascending order.
    if (m.mode == MemMode::Multiple || m.mode == MemMode::Push || m.mode == MemMode::Pop) {
        if (!m.list) fault("UNDEFINED");

        unsigned count = 0;
        for (unsigned i = 0; i < 16; ++i)
            if (m.list & (1u << i)) ++count;

        data_accesses += count;         // one per register transferred
        const uint32_t base = r[m.rn];
        uint32_t addr = m.mode == MemMode::Push ? base - 4u * count : base;
        const uint32_t start = addr;

        for (unsigned i = 0; i < 16; ++i) {
            if (!(m.list & (1u << i))) continue;

            if (m.load) {
                uint32_t value = read_mem(addr, 4);

                if (i == 15) {
                    if (!(value & 1u)) fault("INVSTATE");
                    next = value & ~1u;
                    branch_taken = true;
                } else r[i] = value;

            } else write_mem(addr, r[i], 4);

            addr += 4u;
        }

        if (m.mode == MemMode::Push) r[13] = start;
        else if (m.mode == MemMode::Pop) r[13] = addr;
        else if (!m.load || !(m.list & (1u << m.rn))) r[m.rn] = addr;

        return true;
    }

    data_accesses += 1;                 // a single load or store
    uint32_t addr = m.mode == MemMode::Literal ? ((pc + 4u) & ~3u) : r[m.rn];
    addr += m.mode == MemMode::Register ? r[m.rm] : m.offset;

    if (m.load) {
        uint32_t value = read_mem(addr, m.size);

        if (m.sign && m.size == 1 && (value & 0x80u))
            value |= 0xffffff00u;

        if (m.sign && m.size == 2 && (value & 0x8000u))
            value |= 0xffff0000u;

        r[m.rd] = value;

    } else write_mem(addr, r[m.rd], m.size);

    return true;
}

// Member A: disassembly helper functions.

string reg_name(unsigned n) {
    if (n == 13) return "sp";
    if (n == 14) return "lr";
    if (n == 15) return "pc";
    if (n == 11) return "fp";
    if (n == 12) return "ip";
    if (n == 10) return "sl";
    return "r" + to_string(n);
}

string immediate(unsigned n) {
    return "#" + to_string(n);
}

string hex_address(uint32_t n) {
    char buf[16];
    snprintf(buf, sizeof buf, "%x", unsigned(n));
    return buf;
}

string register_list(unsigned bits) {
    string s = "{";

    for (unsigned i = 0; i < 16; ++i) {
        if (!(bits & (1u << i))) continue;
        if (s.size() > 1) s += ", ";
        s += reg_name(i);
    }

    return s + "}";
}

// Member A: instruction decoder for CP1.

string decode_thumb(uint16_t hw, uint16_t hw2, bool wide, uint32_t pc) {
    if (wide) {
        if ((hw & 0xf800) != 0xf000 || (hw2 & 0xd000) != 0xd000)
            return ".word";

        unsigned s = (hw >> 10) & 1, j1 = (hw2 >> 13) & 1, j2 = (hw2 >> 11) & 1;

        uint32_t offset = (s << 24) | ((1u ^ j1 ^ s) << 23) |
                          ((1u ^ j2 ^ s) << 22) |
                          ((hw & 0x3ffu) << 12) |
                          ((hw2 & 0x7ffu) << 1);

        if (s) offset |= 0xfe000000u;

        return "bl " + hex_address(pc + 4u + offset);
    }

    const string rd = reg_name(hw & 7);
    const string rn = reg_name((hw >> 3) & 7);
    const string rm = reg_name((hw >> 6) & 7);
    const string dest8 = reg_name((hw >> 8) & 7);

    if ((hw & 0xe000) == 0 && (hw & 0x1800) != 0x1800) {
        unsigned type = (hw >> 11) & 3, amount = (hw >> 6) & 31;

        if (type == 0 && !amount)
            return "movs " + rd + ", " + rn;

        if (!amount) amount = 32;

        const char* names[] = {"lsls", "lsrs", "asrs"};

        return string(names[type]) + " " + rd + ", " + rn + ", " + immediate(amount);
    }

    if ((hw & 0xf800) == 0x1800)
        return string(hw & 0x0200 ? "subs " : "adds ") + rd + ", " + rn + ", " +
               (hw & 0x0400 ? immediate((hw >> 6) & 7) : rm);

    if ((hw & 0xe000) == 0x2000) {
        const char* names[] = {"movs", "cmp", "adds", "subs"};

        return string(names[(hw >> 11) & 3]) + " " + dest8 + ", " + immediate(hw & 255);
    }

    if ((hw & 0xfc00) == 0x4000) {
        const char* names[] = {
            "ands", "eors", "lsls", "lsrs", "asrs", "adcs", "sbcs", "rors",
            "tst", "negs", "cmp", "cmn", "orrs", "muls", "bics", "mvns"
        };

        return string(names[(hw >> 6) & 15]) + " " + rd + ", " + rn;
    }

    if (hw == 0x46c0 || hw == 0xbf00) return "nop";

    if ((hw & 0xfc00) == 0x4400) {
        unsigned op = (hw >> 8) & 3;

        string src = reg_name((hw >> 3) & 15);
        string dst = reg_name((hw & 7) | ((hw >> 4) & 8));

        if (op == 3) {
            if (hw & 7) return ".short";
            return string(hw & 0x80 ? "blx " : "bx ") + src;
        }

        const char* names[] = {"add", "cmp", "mov"};

        return string(names[op]) + " " + dst + ", " + src;
    }

    MemOp m = decode_memory(hw);

    if (m.mode == MemMode::Push || m.mode == MemMode::Pop)
        return string(m.name) + " " + register_list(m.list);

    if (m.mode == MemMode::Multiple)
        return string(m.name) + " " + reg_name(m.rn) +
               (m.load && (m.list & (1u << m.rn)) ? "" : "!") + ", " + register_list(m.list);

    if (m.mode != MemMode::None)
        return string(m.name) + " " + reg_name(m.rd) + ", [" + reg_name(m.rn) + ", " +
               (m.mode == MemMode::Register ? reg_name(m.rm) : immediate(m.offset)) + "]";

    if ((hw & 0xf000) == 0xa000)
        return "add " + dest8 + ", " + (hw & 0x0800 ? "sp" : "pc") + ", " +
               immediate((hw & 255) * 4u);

    if ((hw & 0xff00) == 0xb000)
        return string(hw & 0x80 ? "sub sp, " : "add sp, ") +
               immediate((hw & 127) * 4u);

    if ((hw & 0xff00) == 0xb200) {
        const char* names[] = {"sxth", "sxtb", "uxth", "uxtb"};
        return string(names[(hw >> 6) & 3]) + " " + rd + ", " + rn;
    }

    if ((hw & 0xffc0) == 0xba00)
        return "rev " + rd + ", " + rn;

    if ((hw & 0xff00) == 0xdf00)
        return "svc " + to_string(hw & 255);

    if ((hw & 0xf000) == 0xd000) {
        const char* names[] = {
            "beq", "bne", "bcs", "bcc", "bmi", "bpl", "bvs", "bvc",
            "bhi", "bls", "bge", "blt", "bgt", "ble"
        };

        unsigned cond = (hw >> 8) & 15;

        if (cond >= 14) return ".short";

        int off = hw & 255;
        if (off & 128) off -= 256;

        return string(names[cond]) + " " + hex_address(pc + 4u + uint32_t(off * 2));
    }

    if ((hw & 0xf800) == 0xe000) {
        int off = hw & 2047;
        if (off & 1024) off -= 2048;

        return "b " + hex_address(pc + 4u + uint32_t(off * 2));
    }

    return ".short";
}



void execute_instruction(uint16_t hw, uint16_t hw2, bool wide,
                         uint32_t pc, uint32_t& next)
{
    if (execute_a(hw, wide, pc, next)) return; //only continue if the instruction cant be executed by a or b
    if (execute_b(hw, hw2, wide, pc, next)) return;

    if (wide) fault("UNDEFINED"); //undefined if not a or b and its 32 bit instruction

    else if ((hw & 0xf800) == 0xe000) {
        int32_t off = hw & 0x7ff;
        if (off & 0x400) off -= 0x800;
        next = pc + 4 + off * 2;
        branch_taken = true;

    } else if ((hw & 0xff00) == 0xdf00) {
        svc(hw & 0xff);

    } else if (hw == 0xbf00) {
        // NOP
    } else {
        fault("UNDEFINED");
    }
}

// Course cycle model: 1 per instruction, +1 per data access, +2 (M0) or
// +1 (M0+) for a taken branch, and +1 more for BL. A faulting instruction
// never gets here, so it adds nothing.
void add_cycles(bool is_bl)
{
    cycles += 1 + data_accesses;
    if (branch_taken)
        cycles += (cpu == "m0plus") ? 1 : 2;
    if (is_bl)
        cycles += 1;
}

void step()
{
    const uint32_t pc = r[15];
    const uint16_t hw = fetch_halfword(pc);
    const bool wide = (hw >> 11) >= 0x1d;
    const uint16_t hw2 = wide ? fetch_halfword(pc + 2u) : 0;
    uint32_t next = pc + (wide ? 4u : 2u);
    uint32_t before[16];
    if (trace_file) copy(r, r + 16, before);
    writes.clear();
    data_accesses = 0;
    branch_taken = false;
    execute_instruction(hw, hw2, wide, pc, next);
    r[13] &= ~3u;
    ++instret;
    add_cycles(wide);
    write_trace(pc, hw, hw2, wide, before);
    r[15] = next;
    if (exit_status >= 0) exit(exit_status); // EXIT retires and is traced
}

// Member A replaces this stub with the actual disassembly listing.

int disassemble() {
    for (const TextRange& range : text_ranges) {
        vector<uint32_t> literals;

        for (uint32_t pc = range.start; pc + 1u < range.end;) {

            if (find(literals.begin(), literals.end(), pc) != literals.end()
                && range.end - pc >= 4) {
                pc += 4;
                continue;
            }

            uint16_t hw = uint16_t(read_mem(pc, 2));
            bool wide = (hw >> 11) >= 0x1d;

            MemOp m = decode_memory(hw);

            if (!wide && m.mode == MemMode::Literal) {
                uint32_t target = ((pc + 4u) & ~3u) + m.offset;

                if (target > pc && target >= range.start &&
                    target < range.end && range.end - target >= 4)
                    literals.push_back(target);
            }

            pc += wide ? 4 : 2;
        }

        for (uint32_t pc = range.start; pc < range.end;) {

            if (find(literals.begin(), literals.end(), pc) != literals.end()
                && range.end - pc >= 4) {

                uint32_t word = read_mem(pc, 4);

                printf("%08x: %08x .word 0x%08x\n",
                       unsigned(pc), unsigned(word), unsigned(word));

                pc += 4;
                continue;
            }

            if (range.end - pc < 2) {
                unsigned byte = read_mem(pc, 1);

                printf("%08x: %02x .byte 0x%02x\n",
                       unsigned(pc), byte, byte);

                ++pc;
                continue;
            }

            uint16_t hw = uint16_t(read_mem(pc, 2));

            if ((hw >> 11) >= 0x1d && range.end - pc < 4) {

                printf("%08x: %04x .short 0x%04x\n",
                       unsigned(pc), unsigned(hw), unsigned(hw));

                pc += 2;
                continue;
            }

            bool wide = (hw >> 11) >= 0x1d && range.end - pc >= 4;
            uint16_t hw2 = wide ? uint16_t(read_mem(pc + 2, 2)) : 0;

            string decoded = decode_thumb(hw, hw2, wide, pc);

            printf("%08x: %04x", unsigned(pc), unsigned(hw));

            if (wide) printf("%04x", unsigned(hw2));

            if (decoded == ".short")
                printf(" .short 0x%04x\n", unsigned(hw));

            else if (decoded == ".word")
                printf(" .word 0x%08x\n", unsigned(hw) << 16 | unsigned(hw2));

            else
                printf(" %s\n", decoded.c_str());

            pc += wide ? 4 : 2;
        }
    }

    return 0;
}

bool parse_number(const char* s, uint64_t& out) {
    if (!*s || *s == '-' || *s == '+') return false;
    for (const char* p = s; *p; ++p) if (!digit(*p)) return false;
    errno = 0;
    char* end = nullptr;
    unsigned long long value = strtoull(s, &end, 10);
    if (errno == ERANGE || *end) return false;
    out = value;
    return true;
}

int usage(const char* name) {
    fprintf(stderr, "usage: %s [--disasm] [--trace FILE] [--max-instr N] [--seed N] [--cpu m0|m0plus] PROGRAM\n", name);
    return 2;
}

int main(int argc, char** argv)
{

#ifdef _WIN32
    _setmode(_fileno(stdin), _O_BINARY);
    _setmode(_fileno(stdout), _O_BINARY);
    _setmode(_fileno(stderr), _O_BINARY);
#endif

    const char* program = nullptr;
    const char* trace_path = nullptr;
    bool disasm = false;
    for (int i = 1; i < argc; ++i) {
        string arg = argv[i];
        if (arg == "--disasm") disasm = true;
        else if (arg == "--trace" || arg == "--max-instr" || arg == "--seed" || arg == "--cpu") {
            if (++i >= argc) return usage(argv[0]);
            if (arg == "--trace") trace_path = argv[i];
            else if (arg == "--cpu") {
                cpu = argv[i];
                if (cpu != "m0" && cpu != "m0plus") return usage(argv[0]);
            } else {
                uint64_t n;
                if (!parse_number(argv[i], n)) return usage(argv[0]);
                if (arg == "--max-instr") max_instr = n;
                else {
                    if (n > 0xffffffffull) return usage(argv[0]);
                    seed = uint32_t(n);
                }
            }
        } else {
            if (program || (!arg.empty() && arg[0] == '-')) return usage(argv[0]);
            program = argv[i];
        }
    }
    if (!program) return usage(argv[0]);
    load_dump(program);
    if (disasm) return disassemble();
    if (trace_path) {
        trace_file = fopen(trace_path, "wb");
        if (!trace_file) { perror(trace_path); return 2; }
    }

    reset();
    for (;;) {
        if (instret >= max_instr) {
            fprintf(stderr, "LIMIT at pc=0x%08x\n", unsigned(r[15]));
            return 254;
        }
        step();
    }
}
