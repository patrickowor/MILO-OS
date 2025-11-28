org 0x7c00 ; directive to set origin
bits 16 ; start at 16 bit format 

main: 
    ; set up the data segment
    mov ax, 0  ; cant write to ds/es until set
    mov ds, ax
    mov es, ax

    ;set up the stack
    mov ss, ax
    mov sp, 0x7c00 ; stack pointer at top of boot sector

    hlt 

.halt:
    jmp .halt



times 510-($-$$) db 0
dw 0xAA55