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
    mov si, msg         ; Load address of message into SI

.print_loop:
    lodsb               ; Load byte at DS:SI into AL and increment SI
    test al, al         ; Check for null
    jz .done_printing   ; If null
    mov ah, 0x0E        ; BIOS teletype function
    mov bh, 0x00        ; Page number
    mov bl, 0x07        ; Text attribute
    int 0x10            ; Call BIOS video interrupt
    jmp .print_loop     ; Repeat

.done_printing:
.hang:
    hlt                 ; Halt CPU
    jmp .hang           ; Infinite loop

msg db 'MBR OK!', 13, 10, 0 ; Message to print
; 13 is return to front of line
; 10 is new line
; 0 is null

times 510-($-$$) db 0   ; Loop to fill up to 510 bytes
dw 0xAA55               ; Boot sector signature