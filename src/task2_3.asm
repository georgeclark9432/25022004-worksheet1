%include "asm_io.inc"

%define SIZE 100

segment .data
start_prompt    db      "Enter the start of the range (1-100): ", 0
end_prompt      db      "Enter the end of the range (1-100): ", 0
range_error     db      "Error: the range must satisfy 1 <= start <= end <= 100.", 0
sum_msg1        db      "Sum of elements ", 0
sum_msg2        db      " to ", 0
sum_msg3        db      ": ", 0

segment .bss
array           resd    SIZE
range_start     resd    1
range_end       resd    1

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

        mov     eax, start_prompt
        call    print_string
        call    read_int
        mov     [range_start], eax

        mov     eax, end_prompt
        call    print_string
        call    read_int
        mov     [range_end], eax

        mov     eax, [range_start]
        cmp     eax, 1
        jl      bad_range
        cmp     eax, [range_end]
        jg      bad_range
        cmp     dword [range_end], SIZE
        jg      bad_range

        mov     ebx, 0
        mov     ecx, [range_start]
        dec     ecx
sum_loop:
        add     ebx, [array + ecx*4]
        inc     ecx
        cmp     ecx, [range_end]
        jl      sum_loop

        mov     eax, sum_msg1
        call    print_string
        mov     eax, [range_start]
        call    print_int
        mov     eax, sum_msg2
        call    print_string
        mov     eax, [range_end]
        call    print_int
        mov     eax, sum_msg3
        call    print_string
        mov     eax, ebx
        call    print_int
        call    print_nl
        jmp     done

bad_range:
        mov     eax, range_error
        call    print_string
        call    print_nl

done:
        popa
        mov     eax, 0
        leave
        ret
