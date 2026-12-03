# Worksheet 1 – An echo of Assembler

UFCFWK-15-2 Operating Systems

This repo contains 32-bit x86 assembly programs written with NASM. Each program defines a function `asm_main`, which is called from a small C driver (`src/driver.c`). Input and output use the `asm_io` library from the *PC Assembly Language* book.

## Repository layout

```
README.md
Makefile
src/
    asm_io.inc      macros and extern declarations for the I/O library
    asm_io.asm      the I/O library (print_int, read_int, print_string, ...)
    driver.c        C main() that calls asm_main
    task1.asm       Task 1: add two integers from memory
    task1_2.asm     Task 1: read two integers and print their sum
    task2_1.asm     Task 2: welcome message printed 51–99 times
    task2_2.asm     Task 2: array of 1..100 and its sum
    task2_3.asm     Task 2: sum of a range of the array chosen by the user
```

## Building and running

```
make              # builds every program
make src/task1    # builds just one program
make clean        # removes object files and executables
./src/task1       # runs a program
```

The programs are 32-bit, so the server needs `nasm` and a `gcc` that supports `-m32`.

### How a program is put together

Every program is built from three object files that are linked together:

```
nasm -f elf -I src/ src/task1.asm -o src/task1.o
gcc  -m32 -c src/driver.c -o src/driver.o
nasm -f elf -I src/ src/asm_io.asm -o src/asm_io.o
gcc  -m32 -no-pie -z noexecstack src/task1.o src/driver.o src/asm_io.o -o src/task1
```

1. `nasm -f elf` turns the assembly into a 32-bit ELF object file.
2. `gcc -m32 -c` compiles the C driver into a 32-bit object file.
3. The last `gcc` call links them. `driver.o` calls `asm_main` in `task1.o`, which calls the `asm_io` routines, which call C's `printf` and `scanf`.

---

## Task 1

### `task1.asm` – adding two integers in memory (slide 18)

The two numbers live in the `.data` segment (initialised data). The result goes in `.bss`, which holds space that is reserved but not initialised.

```nasm
segment .data
integer1        dd      15
integer2        dd      6

segment .bss
result          resd    1
```

`dd` ("define double word") stores a 4-byte value. `resd 1` reserves room for one 4-byte value.

```nasm
        mov     eax, [integer1]
        add     eax, [integer2]
        mov     [result], eax
        call    print_int
```

The square brackets mean "the value stored at this address". So `mov eax, [integer1]` loads 15 into EAX, and `add` adds 6 to it. The answer is stored in `result`. `print_int` prints whatever is in EAX.

Every program uses the same setup and cleanup around its own code:

```nasm
        enter   0,0
        pusha
        ...
        popa
        mov     eax, 0
        leave
        ret
```

`enter` sets up a stack frame and `pusha` saves all the general-purpose registers. At the end, `popa` restores the registers so the C code finds them as it left them. `mov eax, 0` sets the return value (a C function returns its result in EAX), so `main` gets 0 for "success".

**Output**

```
$ ./src/task1
21
```

![task1 running](screenshots/task1.png)

### `task1_2.asm` – reading input (slide 22)

This version asks for both numbers with `read_int`, which leaves the number it reads in EAX.

```nasm
        mov     eax, msg1
        call    print_string
        call    read_int
        mov     [integer1], eax
```

The key difference to notice is between a label used on its own and the same label in brackets:

| Code | Meaning |
|---|---|
| `mov eax, msg1` | EAX = the **address** of the string (a pointer), which is what `print_string` needs |
| `mov eax, [integer1]` | EAX = the **value** stored at `integer1`, which is what `print_int` needs |

Strings are defined with `db` and end with a `0` byte, because `print_string` stops at the first zero (a null-terminated string, like in C):

```nasm
msg1            db      "Enter a number: ", 0
```

**Output**

```
$ ./src/task1_2
Enter a number: 7
Enter a number: 35
The sum of 7 and 35 is: 42
```

![task1_2 running](screenshots/task1_2.png)

---

## Task 2 – loops and conditionals

Assembly has no `if`, `for` or `while`. Every loop and condition is built from a compare (`cmp`) followed by a conditional jump (`jl`, `jg`, `je`, ...). `cmp a, b` works out `a - b` and sets the flags without saving the result. The jump then reads those flags.

All the comparisons below use the **signed** jumps (`jl`, `jle`, `jg`, `jge`) because the user can type negative numbers. The unsigned versions (`jb`, `ja`) would treat -5 as a huge positive number.

### `task2_1.asm` – welcome message

The program asks for a name and a count. If the count is greater than 50 and less than 100, it prints the welcome message that many times. Otherwise it prints an error.

**Reading the name.** `asm_io` can only read one character at a time (`read_char`), so the name is read in a loop until the user presses Enter. Each character is stored in a 64-byte buffer reserved in `.bss`:

```nasm
        mov     edi, name
read_name:
        call    read_char
        cmp     eax, -1
        je      name_done
        cmp     al, 10
        je      name_done
        cmp     edi, name + NAME_SIZE - 1
        jae     read_name
        mov     [edi], al
        inc     edi
        jmp     read_name
name_done:
        mov     byte [edi], 0
```

- EDI is used as a pointer to the next free byte in the buffer.
- The loop stops at a newline (ASCII 10) or at end of input (`read_char` returns -1).
- If the buffer is full, the loop carries on reading but throws the characters away. This stops a long name from writing past the end of the buffer.
- Finally a `0` byte is written after the last character, so the name is a proper null-terminated string for `print_string`.

The C equivalent is:

```c
char *p = name;
int c;
while ((c = getchar()) != EOF && c != '\n') {
    if (p < name + NAME_SIZE - 1)
        *p++ = c;
}
*p = '\0';
```

**Checking the number.** The condition `count > 50 && count < 100` is turned around: the code jumps to the error if *either* half is false.

```nasm
        cmp     eax, 50
        jle     bad_count
        cmp     eax, 100
        jge     bad_count
```

**Printing it `count` times.** The `loop` instruction decrements ECX and jumps back if ECX is not zero, so ECX is set to the count first:

```nasm
        mov     ecx, eax
welcome_loop:
        mov     eax, welcome_msg
        call    print_string
        mov     eax, name
        call    print_string
        mov     eax, '!'
        call    print_char
        call    print_nl
        loop    welcome_loop
```

This only works because the `asm_io` routines save and restore every register, so `print_string` does not change ECX.

**Output**

```
$ ./src/task2_1
Enter your name: George
How many times should I welcome you? (51-99): 51
Welcome, George!
Welcome, George!
...                     (51 lines in total)

$ ./src/task2_1
Enter your name: George
How many times should I welcome you? (51-99): 100
Error: the number must be greater than 50 and less than 100.
```

Tested with 50 and 100 (both rejected, because the limits are exclusive), 51 and 99 (accepted), and a negative number (rejected).

![task2_1 running](screenshots/task2_1.png)

### `task2_2.asm` – array of 100 elements

`%define SIZE 100` works like `#define` in C, so the size is written once. The array is 100 double words (400 bytes) in `.bss`:

```nasm
array           resd    SIZE
```

**Initialising it to 1..100.** This is the C loop `for (i = 0; i < SIZE; i++) array[i] = i + 1;` written in assembly:

```nasm
        mov     ecx, 0
init_loop:
        mov     eax, ecx
        inc     eax
        mov     [array + ecx*4], eax
        inc     ecx
        cmp     ecx, SIZE
        jl      init_loop
```

`[array + ecx*4]` is the address of `array[i]`. Each element is 4 bytes, so element `i` starts `i * 4` bytes after the start of the array. x86 can do this multiply-and-add inside the brackets (this is called scaled-index addressing).

**Summing it.** This loop has the same shape, with EBX keeping the running total:

```nasm
        mov     ebx, 0
        mov     ecx, 0
sum_loop:
        add     ebx, [array + ecx*4]
        inc     ecx
        cmp     ecx, SIZE
        jl      sum_loop
```

**Output**

```
$ ./src/task2_2
Sum of the array (1 to 100): 5050
```

5050 is correct: 1 + 2 + … + 100 = 100 × 101 / 2.

![task2_2 running](screenshots/task2_2.png)

### `task2_3.asm` – sum of a range

This extends `task2_2`. After filling the array, it asks for a start and end position (1–100) and sums just that part of the array.

**Validation.** A range is valid only if `1 <= start <= end <= 100`. Each part is checked, and any failure jumps to the error message:

```nasm
        mov     eax, [range_start]
        cmp     eax, 1
        jl      bad_range
        cmp     eax, [range_end]
        jg      bad_range
        cmp     dword [range_end], SIZE
        jg      bad_range
```

`dword` is needed in the last `cmp` because neither operand is a register, so NASM cannot otherwise tell how big the value in memory is.

**Summing the range.** The user types 1-based positions but the array index starts at 0, so ECX starts at `start - 1`. The loop runs while ECX is less than `end`, so the last index added is `end - 1`, which is position `end`.

```nasm
        mov     ebx, 0
        mov     ecx, [range_start]
        dec     ecx
sum_loop:
        add     ebx, [array + ecx*4]
        inc     ecx
        cmp     ecx, [range_end]
        jl      sum_loop
```

**Output**

```
$ ./src/task2_3
Enter the start of the range (1-100): 10
Enter the end of the range (1-100): 20
Sum of elements 10 to 20: 165

$ ./src/task2_3
Enter the start of the range (1-100): 20
Enter the end of the range (1-100): 10
Error: the range must satisfy 1 <= start <= end <= 100.
```

Tested ranges: 1–100 (5050), 10–20 (165), 50–50 (50), 1–1 (1) and 100–100 (100). These were all rejected: 0–5, 5–101, 20–10 and -3–4.

![task2_3 running](screenshots/task2_3.png)

---

## Task 3 – Makefile

The `Makefile` in the root of the repo builds every program. `all` is the first rule, so running plain `make` builds everything.

```make
PROGRAMS = $(SRC)/task1 $(SRC)/task1_2 $(SRC)/task2_1 $(SRC)/task2_2 $(SRC)/task2_3
COMMON   = $(SRC)/driver.o $(SRC)/asm_io.o

all: $(PROGRAMS)
```

Instead of writing one rule per program, a **static pattern rule** builds every program the same way. `%` matches the program name, so `src/task1` depends on `src/task1.o` plus the two shared object files:

```make
$(PROGRAMS): %: %.o $(COMMON)
	$(CC) $(LDFLAGS) $^ -o $@
```

`$^` means "all the prerequisites" and `$@` means "the target".

A **pattern rule** says how to turn any `.asm` file into a `.o` file. `$<` is the first prerequisite, the `.asm` file:

```make
$(SRC)/%.o: $(SRC)/%.asm $(SRC)/asm_io.inc
	$(ASM) $(ASMFLAGS) $< -o $@
```

`asm_io.inc` is listed as a prerequisite, so if it changes every program is reassembled. Running `make` twice in a row prints `Nothing to be done for 'all'`, because make compares file timestamps and only rebuilds what is out of date.

Some flags needed explaining:

| Flag | Why |
|---|---|
| `-I src/` | NASM looks for `%include` files relative to the folder it is run from, not the folder of the `.asm` file. Running make from the repo root needs this so `asm_io.inc` is found. |
| `-no-pie` | Modern gcc builds position-independent executables by default. The assembly uses fixed addresses such as `[integer1]`, which gives "relocation in read-only section" warnings unless PIE is turned off. |
| `-z noexecstack` | The `.asm` files don't say whether the stack should be executable. This marks it as non-executable and removes the linker's warning about it. |

`clean` is marked `.PHONY` because it is an action rather than a file. Without that, a file named `clean` in the folder would stop the rule from ever running.

![make building every program](screenshots/make.png)
