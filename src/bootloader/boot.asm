org 0x7c00 ; directive to set origin
bits 16 ; start at 16 bit format 

%define ENDL 0x0D, 0x0A ; define a custom endline so we dont have to keep repeating the characters when we type


; setting up the boot sector to use fat file system
jmp short start ; jump to start of program
nop

bdb_oem:       db "MSWIN4.1" ; 8 bytes
bdb_bytes_per_sector: dw 512 ; bytes per sector
bdb_sectors_per_cluster: db 1 ; sectors per cluster
bdb_reserved_sectors: dw 1 ; reserved sectors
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
ebr_system_id: db "FAT12   " ; file system type 8 bytes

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
    push bx

.loop:
    lodsb ; loads the next character from ds:si into al and increments si
    or al, al  ; check for null terminator is the next char null?
    jz .done   ; if so, we are done

    mov ah, 0x0E ; BIOS teletype function
    mov bh, 0  ; page number
    int 0x10     ; call BIOS interupt to print character in al

    jmp .loop

.done:
    pop bx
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

    ; read from floppy disk the second sector (sector 1)
    mov [ebr_drive_number], dl ; store drive number passed by bios in our boot sector
    mov ax, 1 ; lba address of sector to read
    mov cl, 1 ; number of sectors to read
    mov bx, 0x7E00 ; data should be after boot loader at 0x7E00
    call disk_read

    mov si, msg_hello
    call puts
    
    cli
    hlt 

floppy_error:
    mov si, msg_read_failed
    call puts
    jmp wait_key_and_reboot 


wait_key_and_reboot:
    ; wait for a key press
    mov ah, 0
    int 16h

    ; reboot the system
    jmp 0FFFFh:0 ; jump to begining of bios to reboot


; sometimes halt does work as intended so we create 
; an infinite loop to halt our program
.halt:
    cli ; disable interrupts so cpu cant get out of halt state or do something unexpected
    hlt

; DISK routines
; convers an LBA assress to a CHS address
; params:
;   - ax: LBA address
; returns:
;   - cx [bits 0-5]: sector
;   - cx [bits 6-15]: cylinder
;  - dx [bits 0-7]: head

lba_to_chs:
    push ax
    push dx
    xor dx, dx ; clear dx i.e dx = 0
    div word [bdb_sectors_per_track] ; ax = LBA / sectors per track
                                     ; dx =  LBA % sectors per track 
    inc dx ; dx = (LBA % sectors per track + 1) = sector     
    mov cx, dx ; cx = sector


    xor dx, dx ; clear dx i.e dx = 0
    div word [bdb_heads] ; ax = (LBA / sectors per track) / heads = cylinder
                          ; dx = (LBA / sectors per track) % heads = head
    mov dh, dl ; dh = head
    mov ch, al ; cl = head
    shl ah, 6 ; ah = cylinder << 6
    or cl, ah ; cl = higher 2 bits of cylinder | sector

    pop ax 
    mov dl, al ; restore dl
    pop ax
    ret 

disk_read:
    ; params:
    ;  - ax: LBA address
    ;  - cl: number of sectors to read up to 128
    ;  - dl: drive number (0 = first floppy)
    ;  - es:bx - memory address to store read data
    push ax
    push bx
    push cx
    push dx
    push di

    push cx ;temporary save cl 
    call lba_to_chs ; compute chs
    pop ax ; al = drive number

    mov ah, 02h 
    mov di, 3 ; floppy are unreliable retry at least 3 times

.retry:
    pusha 
    stc  ; set carry flag some bios dont set it
    int 13h ; call bios disk service
    jnc .done ; if no error carry flag is clear

    popa
    call disk_reset

    dec di 
    test di, di 
    jnz .retry
.fail 
    ; after all attempt failed
    jmp floppy_error

.done:
    popa

    pop di
    pop dx
    pop cx
    pop bx
    pop ax
    ret

disk_reset:
    pusha
    mov ah, 0
    stc
    int 13h
    jc floppy_error
    popa
    ret

msg_hello: db "RUNNING MILO", ENDL, 0
msg_read_failed: db "DISK READ FAILED", ENDL, 0
times 510-($-$$) db 0
dw 0xAA55