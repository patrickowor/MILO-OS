; boot/boot.asm
[bits 16]
org 0x7c00

; print "Booting Zig OS..." in BIOS teletype mode
mov si, msg
.print_loop:
    lodsb
    cmp al, 0
    je .done
    mov ah, 0x0E
    int 0x10
    jmp .print_loop
.done:

; load GDT and jump to 64-bit
cli
lgdt [gdt_desc]
mov eax, cr0
or eax, 1
mov cr0, eax
jmp 08h:long_mode_start

msg: db "Booting Zig OS...",0

align 8
gdt:
    dq 0
    dq 0x00af9a000000ffff
    dq 0x00af92000000ffff
gdt_desc:
    dw gdt_desc - gdt - 1
    dd gdt

[bits 32]
long_mode_start:
    mov eax, cr4
    or eax, 1 << 5
    mov cr4, eax

    mov ecx, 0xC0000080
    rdmsr
    or eax, 1 << 8
    wrmsr

    mov eax, cr0
    or eax, 1 << 31
    mov cr0, eax

    jmp 08h:long_mode64

[bits 64]
long_mode64:
    mov rsp, 0x90000
    ; Call kernel at physical address 0x100000 (where linker.ld places it)
    mov rax, 0x100000
    call rax
    jmp $

times 510-($-$$) db 0
dw 0xAA55
