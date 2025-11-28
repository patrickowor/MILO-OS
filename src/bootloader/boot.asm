org 0x7c00 ; directive to set origin
bits 16 ; start at 16 bit format 

%define ENDL 0x0D, 0x0A ; define a custom endline so we dont have to keep repeating the characters when we type


; setting up the boot sector to use fat file system
jmp short start ; jump to start of program
nop

bdb_oem:       db "MSWIN4.1" ; 8 bytes
bdb_bytes_per_sector: dw 512 ; bytes per sector
bdb_sectors_per_cluster: db 1 ; sectors per cluster
br_reserved_sectors: dw 1 ; reserved sectors
bdb_fat_count:     db 2 ; number of FATs
bdb_dir_entries_count: dw 0E0h ; max root dir entries
bdb_total_sectors: dw 2880 ; total sectors 2880 * 512 = 1.44MB
bdb_media_descriptor_type: db 0F0h ; media descriptor  3.5 inch floppy disk
bdb_sectors_per_fat: dw 9 ; sectors per FAT
bdb_sectors_per_track: dw 18 ; sectors per track
bdb_heads: dw 2 ; number of heads/sides
bdb_hidden_sectors: dd 0 ; hidden sectors
bdb_large_sector_count: dd 0 ; total sectors if btotal_sectors_16 is 0

; extended boot record
ebr_drive_number: db 0 ; drive number
                  db 0 ; reserved
ebr_signature:    db 29h ; extended boot signature
ebr_volume_id: db 12h, 34h, 56h, 78h ; volume ID 4 bytes you can put anything you want
ebr_volume_label: db "MILO OS    " ; volume label 11 bytes
erb_system_id: db "FAT12   " ; file system type 8 bytes

; end of fat filesystem setup sector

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

msg_hello: db "RUNNING MILO", ENDL, 0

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




times 510-($-$$) db 0
dw 0xAA55