org 0x7c00 ; directive to set origin
bits 16 ; start at 16 bit format 

%define ENDL 0x0D, 0x0A ; define a custom endline so we dont have to keep repeating the characters when we type

; because i place puts before main i need to 
;jump to main which is the start of our program
start:
    jmp main


;prints a string to the screen
; params;
;  ds:si - pointer to null terminated string
puts:
    push si 
    push ax

.loop:
    lodsb ; loads the next character from ds:si into al and increments si
    or al, al  ; check for null terminator is the next char null?
    jz .done   ; if so, we are done

    mov ah, 0x0E ; BIOS teletype function
    mov bh, 0  ; page number
    ;mov bl, 7  ; text attribute (
    int 0x10     ; call BIOS interupt to print character in al

    jmp .loop

.done:
    pop ax
    pop si 
    ret

main: 
    ; set up the data segment
    mov ax, 0  ; cant write to ds/es until set
    mov ds, ax
    mov es, ax

    ;set up the stack
    mov ss, ax
    mov sp, 0x7c00 ; stack pointer at top of boot sector

    mov si, msg_hello
    call puts

    hlt 

; sometimes halt does work as intended so we create 
; an infinite loop to halt our program
.halt:
    jmp .halt


msg_hello: db "RUNNING MILO", ENDL, 0

times 510-($-$$) db 0
dw 0xAA55