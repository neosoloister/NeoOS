; src/boot/boot.asm
; MBR / Boot sector (BIOS)

BITS 16
ORG 0x7C00

start:
    cli                 ; Disable interrupts
    xor ax, ax          ; Clear AX
    mov ds, ax          ; Set DS to 0
    mov es, ax          ; Set ES to 0
    mov ss, ax          ; Set SS to 0
    mov sp, 0x7C00      ; Create stack at 0x7C00
    sti                 ; Enable interrupts
    cld                 ; Clear direction flag

    mov [boot_drive], dl; Store boot drive number
    mov si, msg_mbr     ; Load address of MBR message
    call print_string   ; Call print string procedure

    jmp load_stage_2   ; Load stage 2 bootloader
    
load_stage_2:
    xor ax, ax          ; Clear AX
    mov es, ax          ; Set ES to 0
    mov bx, 0x8000      ; Buffer at 0x0000:0x8000

    mov ah, 0x02        ; BIOS read sectors function
    mov al, 0x04        ; Read 4 sectors
    mov ch, 0x00        ; Cylinder 0
    mov cl, 0x02        ; Sector 2 (first sector is 1)
    mov dh, 0x00        ; Head 0
    mov dl, [boot_drive]; Load boot drive number
    int 0x13            ; Call BIOS disk interrupt
    jc disk_error       ; Jump if carry flag set (error)

    jmp 0x0000:0x8000   ; Jump to loaded stage 2 bootloader

disk_error:
    mov si, msg_err     ; Load address of error message
    call print_string  ; Error message
    jmp hang           ; Hang the system

hang:
    hlt                 ; Halt CPU
    jmp hang           ; Infinite loop

print_string:
.loop:
    lodsb               ; Load byte at DS:SI into AL and increment SI
    test al, al         ; Check for null
    jz .done            ; If null
    mov ah, 0x0E        ; BIOS teletype function
    mov bh, 0x00        ; Page number
    mov bl, 0x07        ; Text attribute
    int 0x10            ; Call BIOS video interrupt
    jmp .loop           ; Repeat
.done:
    ret

boot_drive db 0         ; Boot drive number storage
msg_mbr db 'MBR OK!', 13, 10, 0     ; Message to print
msg_err db "DISK ERR", 13, 10, 0    ; Disk error message
; 13 is return to front of line
; 10 is new line
; 0 is null

times 510-($-$$) db 0   ; Loop to fill up to 510 bytes
dw 0xAA55               ; Boot sector signature