%include "asm_io.inc"

%define SIZE 100

segment .data
sum_msg         db      "Sum of the array (1 to 100): ", 0

segment .bss
array           resd    SIZE

segment .text
        global  asm_main
asm_main:
        enter   0,0
        pusha

        mov     ecx, 0
init_loop:
        mov     eax, ecx
        inc     eax
        mov     [array + ecx*4], eax
        inc     ecx
        cmp     ecx, SIZE
        jl      init_loop

        mov     ebx, 0
        mov     ecx, 0
sum_loop:
        add     ebx, [array + ecx*4]
        inc     ecx
        cmp     ecx, SIZE
        jl      sum_loop

        mov     eax, sum_msg
        call    print_string
        mov     eax, ebx
        call    print_int
        call    print_nl

        popa
        mov     eax, 0
        leave
        ret
