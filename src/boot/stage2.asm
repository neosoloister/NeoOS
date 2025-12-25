; =================================
; Stage 2 Bootloader + simple CMDs
; Real Mode (16-bit), BIOS only
; =================================

BITS 16
ORG 0x8000

start:
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x9000
    sti
    cld

    mov si, msg_stage2
    call print_string

main_loop:
    mov si, cmd_prompt
    call print_string

    mov di, cmd_buffer         ; input buffer write ptr
    xor cx, cx                 ; input length = 0

read_key:
    xor ah, ah
    int 0x16                   ; wait key: AL=ascii

    cmp al, 13                 ; Enter?
    je do_enter

    cmp al, 8                  ; Backspace?
    je do_backspace

    cmp al, 32                 ; ignore non-printable
    jb read_key

    cmp cx, CMD_BUF_MAX-1      ; keep space for 0
    jae read_key

    stosb                      ; save char
    inc cx
    call putc                  ; echo char
    jmp read_key

do_backspace:
    cmp cx, 0
    je read_key

    mov al, 8                  ; move cursor back
    call putc
    mov al, ' '                ; erase
    call putc
    mov al, 8                  ; move back again
    call putc

    dec di                     ; remove from buffer
    dec cx
    jmp read_key

do_enter:
    mov al, 0                  ; end string
    stosb

    mov si, newline
    call print_string

    ; if empty line -> just new prompt
    cmp byte [cmd_buffer], 0
    je main_loop

    ; ---- command: help
    mov si, cmd_buffer
    mov di, cmd_help
    call streq
    cmp al, 1
    je cmd_do_help

    ; ---- command: restart
    mov si, cmd_buffer
    mov di, cmd_restart
    call streq
    cmp al, 1
    je cmd_do_restart

    ; ---- command: reboot (same as restart)
    mov si, cmd_buffer
    mov di, cmd_reboot
    call streq
    cmp al, 1
    je cmd_do_restart

    ; ---- command: shutdown
    mov si, cmd_buffer
    mov di, cmd_shutdown
    call streq
    cmp al, 1
    je cmd_do_shutdown

    ; ---- command: poweroff (same as shutdown)
    mov si, cmd_buffer
    mov di, cmd_poweroff
    call streq
    cmp al, 1
    je cmd_do_shutdown

    ; ---- command: clear
    mov si, cmd_buffer
    mov di, cmd_clear
    call streq
    cmp al, 1
    je cmd_do_clear

    ; ---- command: cls (same as clear)
    mov si, cmd_buffer
    mov di, cmd_cls
    call streq
    cmp al, 1
    je cmd_do_clear


    ; ---- command: echo <text>
    mov si, cmd_buffer
    mov di, cmd_echo_prefix     ; "echo "
    call starts_with
    cmp al, 1
    je cmd_do_echo

    ; unknown command
    mov si, msg_unknown
    call print_string
    jmp main_loop

; ======================
; COMMAND HANDLERS
; ======================

cmd_do_help:
    mov si, msg_help
    call print_string
    jmp main_loop

cmd_do_echo:
    ; print everything after "echo "
    mov si, cmd_buffer
    add si, 5                   ; skip 'e''c''h''o'' '
    call print_string
    mov si, newline
    call print_string
    jmp main_loop

cmd_do_restart:
    mov si, msg_restarting
    call print_string
    int 0x19                    ; BIOS bootstrap (reboot)
    ; if BIOS returns (rare), halt
    jmp hang

cmd_do_shutdown:
    mov si, msg_shutting_down
    call print_string

    call apm_poweroff           ; try APM power off
    ; if it fails, we end here:
    mov si, msg_shutdown_fail
    call print_string
    jmp hang

cmd_do_clear:
    call clear_screen     ; clear screen
    jmp main_loop         ; show prompt again

hang:
    cli
.hlt_loop:
    hlt
    jmp .hlt_loop

; ======================
; TEXT OUTPUT
; ======================

; print_string: DS:SI -> 0-terminated string
print_string:
.next:
    lodsb
    test al, al
    jz .done
    call putc
    jmp .next
.done:
    ret

; putc: print char in AL
putc:
    mov ah, 0x0E
    mov bh, 0x00
    mov bl, 0x07
    int 0x10
    ret

; ======================
; STRING HELPERS
; ======================

; streq:
;   DS:SI = string A
;   DS:DI = string B
;   returns AL=1 if equal else AL=0
streq:
.compare:
    mov al, [si]
    mov bl, [di]
    cmp al, bl
    jne .no
    cmp al, 0
    je .yes
    inc si
    inc di
    jmp .compare
.yes:
    mov al, 1
    ret
.no:
    mov al, 0
    ret

; starts_with:
;   DS:SI = string
;   DS:DI = prefix
;   returns AL=1 if string starts with prefix else AL=0
starts_with:
.loop:
    mov al, [di]
    cmp al, 0
    je .yes                 ; prefix ended -> success
    cmp al, [si]
    jne .no
    inc si
    inc di
    jmp .loop
.yes:
    mov al, 1
    ret
.no:
    mov al, 0
    ret

; ======================
; POWER OFF (APM)
; ======================
; apm_poweroff:
; tries BIOS APM to power off
; if it works -> machine turns off (no return)
; if it fails -> returns
apm_poweroff:
    pusha

    ; check APM present
    mov ax, 0x5300
    xor bx, bx
    int 0x15
    jc .fail

    ; connect to APM (real mode)
    mov ax, 0x5301
    xor bx, bx
    int 0x15
    jc .fail

    ; enable power management for all devices
    mov ax, 0x5308
    mov bx, 0x0001           ; device = all
    mov cx, 0x0001           ; enable
    int 0x15
    ; ignore carry here (some BIOS)

    ; set power state = off
    mov ax, 0x5307
    mov bx, 0x0001           ; device = all
    mov cx, 0x0003           ; state = off
    int 0x15
    ; if success, PC should power off now

.fail:
    popa
    ret

; ----------------------
; clear_screen
; ----------------------
; clears screen and moves cursor to top-left
clear_screen:
    pusha

    mov ax, 0x0600        ; scroll up
    mov bh, 0x07          ; white on black
    mov cx, 0x0000        ; top-left corner
    mov dx, 0x184F        ; bottom-right (80x25)
    int 0x10              ; BIOS video

    mov ah, 0x02          ; set cursor position
    mov bh, 0x00          ; page 0
    mov dh, 0             ; row 0
    mov dl, 0             ; col 0
    int 0x10              ; BIOS video

    popa
    ret

; ======================
; DATA
; ======================

cmd_prompt      db "NeoOS> ",0
msg_stage2      db "Stage 2 OK!",13,10,0
newline         db 13,10,0

msg_unknown     db "Unknown command. Type 'help'.",13,10,0
msg_restarting  db "Restarting...",13,10,0
msg_shutting_down db "Shutting down...",13,10,0
msg_shutdown_fail db "Power off failed. System halted.",13,10,0

msg_help db \
"Commands:",13,10,\
"  help                 - show this",13,10,\
"  echo <text>          - print text",13,10,\
"  clear / cls          - clear screen",13,10,\
"  restart / reboot     - reboot PC",13,10,\
"  shutdown / poweroff  - power off (APM)",13,10,0

; command strings
cmd_help        db "help",0
cmd_echo_prefix db "echo ",0
cmd_restart     db "restart",0
cmd_reboot      db "reboot",0
cmd_shutdown    db "shutdown",0
cmd_poweroff    db "poweroff",0
cmd_clear   db "clear",0
cmd_cls     db "cls",0

CMD_BUF_MAX     equ 64
cmd_buffer      times CMD_BUF_MAX db 0