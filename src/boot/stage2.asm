; src/boot/stage2.asm
; Stage 2 - loaded by MBR to 0x0000:0x8000

BITS 16
ORG 0x8000

start:
    cli                 ; Disable interrupts
    xor ax, ax          ; Clear AX    
    mov ds, ax          ; Set DS to 0
    mov es, ax          ; Set ES to 0
    mov ss, ax          ; Set SS to 0
    mov sp, 0x9000      ; Create stack at 0x9000
    sti                 ; Enable interrupts
    cld                 ; Clear direction flag

    mov si, msg_stage2  ; Load address of Stage 2 message
    call print_string   ; Call print string procedure

hang:
    hlt                 ; Halt CPU
    jmp hang            ; Infinite loop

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

msg_stage2 db "Stage 2 OK!", 13, 10, 0