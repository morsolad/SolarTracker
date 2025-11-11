#include <xc.inc>
    
global  KeyPad_Setup, KeyPad_Transmit_Message

psect	udata_acs   ; reserve data space in access ram
KeyPad_counter: ds    1	    ; reserve 1 byte for variable KeyPad_counter
Keypad_val: ds	1   ;reserve 1 byte for value pressed on keypad
Kepyad_row: ds 1    ;reserve 1 byte for keypad row value
Keypad_column: ds 1	;reserve 1 byte for keypad column value

psect	KeyPad_code,class=CODE
KeyPad_Setup:
    bsf REPU
    clrf LATE
    
Read_KeyPad:
    
    movlw 0x0F
    movwf TRISE
    mov
    return

KeyPad_Transmit_Message:	    ; Message stored at FSR2, length stored in W
    movwf   KeyPad_counter, A
KeyPad_Loop_message:
    movf    POSTINC2, W, A
    call    KeyPad_Transmit_Byte
    decfsz  KeyPad_counter, A
    bra	    KeyPad_Loop_message
    return

KeyPad_Transmit_Byte:	    ; Transmits byte stored in W
    btfss   TX1IF	    ; TX1IF is set when TXREG1 is empty
    bra	    KeyPad_Transmit_Byte
    movwf   TXREG1, A
    return



