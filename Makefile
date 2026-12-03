CC       = gcc
CFLAGS   = -m32
LDFLAGS  = -m32 -no-pie -z noexecstack
ASM      = nasm
ASMFLAGS = -f elf -I $(SRC)/
SRC      = src

PROGRAMS = $(SRC)/task1 $(SRC)/task1_2 $(SRC)/task2_1 $(SRC)/task2_2 $(SRC)/task2_3
COMMON   = $(SRC)/driver.o $(SRC)/asm_io.o

all: $(PROGRAMS)

$(PROGRAMS): %: %.o $(COMMON)
	$(CC) $(LDFLAGS) $^ -o $@

$(SRC)/%.o: $(SRC)/%.asm $(SRC)/asm_io.inc
	$(ASM) $(ASMFLAGS) $< -o $@

$(SRC)/driver.o: $(SRC)/driver.c
	$(CC) $(CFLAGS) -c $< -o $@

clean:
	rm -f $(SRC)/*.o $(PROGRAMS)

.PHONY: all clean
