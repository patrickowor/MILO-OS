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
; ----------------------------
; After GDT and protected-mode entry
; ----------------------------
[bits 32]
long_mode_start:
    ; Enable PAE in CR4 (bit 5)
    mov eax, cr4
    or eax, 1 << 5
    mov cr4, eax

    ; Prepare simple page tables in low memory addresses
    ; We'll place PML4 at 0x90000, PDPT at 0x91000, PD at 0x92000.
    ; These addresses must be 4K aligned (they are).
    mov ebx, 0x00090000  ; EBX = PML4 base
    ; zero the first 3 pages (PML4, PDPT, PD)
    xor edi, edi
    mov ecx, 4096/4
    mov eax, 0
zero_loop:
    mov [ebx + edi*4], eax
    inc edi
    loop zero_loop

    ; Set PML4[0] -> PDPT | present | rw
    mov eax, 0x00091003
    mov [0x00090000], eax

    ; Set PDPT[0] -> PD | present | rw
    mov eax, 0x00092003
    mov [0x00091000], eax

    ; Fill PD entries (2MB pages) to identity-map first 4MB
    ; PD entry format: physical_base | flags. Flags: present (1) + rw (2) + PS (1<<7)
    mov edi, 0              ; PD index
    mov ebx, 0x00092000     ; PD base
    mov esi, 0              ; physical frame base (increments by 2MB)
.PD_FILL:
    ; compute value = phys_base | flags (0x83 -> present + rw + PS)
    mov eax, esi
    or eax, 0x83
    mov [ebx + edi*8], eax  ; PD entries are 8 bytes on x86_64, but we only set low dword (works for low memory)
    ; Also clear high dword to be safe
    mov dword [ebx + edi*8 + 4], 0

    add esi, 0x200000       ; +2MB
    inc edi
    cmp edi, 2              ; map first two entries = 4 MB (enough for small kernels)
    jl .PD_FILL

    ; Set CR3 to PML4 physical base
    mov eax, 0x00090000
    mov cr3, eax

    ; Enable Long Mode (LME) in EFER MSR (MSR 0xC0000080) - read/modify/write via RDMSR/WRMSR
    mov ecx, 0xC0000080
    rdmsr
    ; EAX = low dword of EFER, set bit 8 (LME)
    or eax, 1 << 8
    wrmsr

    ; Enable paging (CR0.PG = bit 31)
    mov eax, cr0
    or eax, 1 << 31
    mov cr0, eax

    ; Now do a far jump into long mode 64-bit code
    jmp 08h:long_mode64   ; GDT selector 0x08 points to code descriptor for long mode

; ----------------------------
; 64-bit mode entry
; ----------------------------
[bits 64]
long_mode64:
    ; Setup a stack
    mov rbp, 0
    mov rsp, 0x0008F000

    ; Now call kernel at virtual/physical address 0x100000
    mov rax, 0x0000000000100000
    jmp rax

    ; If kernel returns, just spin
.hang:
    hlt
    jmp .hang

times 510-($-$$) db 0
dw 0xAA55
