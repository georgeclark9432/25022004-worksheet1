%include "asm_io.inc"

%define NAME_SIZE 64

segment .data
name_prompt     db      "Enter your name: ", 0
count_prompt    db      "How many times should I welcome you? (51-99): ", 0
welcome_msg     db      "Welcome, ", 0
error_msg       db      "Error: the number must be greater than 50 and less than 100.", 0

segment .bss
name            resb    NAME_SIZE

segment .text
        global  asm_main
asm_main:
        enter   0,0
        pusha

        mov     eax, name_prompt
        call    print_string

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

        mov     eax, count_prompt
        call    print_string
        call    read_int

        cmp     eax, 50
        jle     bad_count
        cmp     eax, 100
        jge     bad_count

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
        jmp     done

bad_count:
        mov     eax, error_msg
        call    print_string
        call    print_nl

done:
        popa
        mov     eax, 0
        leave
        ret
