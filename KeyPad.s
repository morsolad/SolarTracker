#include <xc.inc>
extrn	LCD_Setup, LCD_Write_Message, LCD_Send_Byte_I, LCD_delay_ms
    
global Keypad_lookup,loop_keypad,Keypad_Setup

psect	udata_acs   ; reserve data space in access ram
Keypad_counter: ds    1	    ; reserve 1 byte for variable KeyPad_counter
Keypad_val: ds	1   ;reserve 1 byte for value pressed on keypad
Keypad_index: ds 1 ; reserve 1 byte for the inedx
Keypad_row: ds 1    ;reserve 1 byte for keypad row value
Keypad_column: ds 1	;reserve 1 byte for keypad column value
row_temp: ds 1

    
psect Keypad_Table, class=CODE

KeyMap:
    db '1','2','3','F'
    db '4','5','6','E'
    db '7','8','9','D'
    db 'A','0','B','C'

    
psect	Keypad_code,class=CODE
Keypad_Setup:
    bsf REPU
    clrf LATE, A
    
Read_Keypad_Rows:   
    movlw 0x0F
    movwf TRISE, A
    clrf Keypad_row, A
    
    movff Keypad_row, PORTE
    return
    
 Read_Keypad_Columns:
    movlw 0xF0
    movwf TRISE, A
    clrf Keypad_column, A
    
    movff Keypad_column, PORTE
    return
    
Keypad_indexing:
    call Read_Keypad_Rows
    call Read_Keypad_Columns
    movf Keypad_row, A
    andlw 0xF0
    sublw 0x04 ; making it an inex fierst step subtract one
    addwf Keypad_row, A
    addwf Keypad_row, A
    addwf Keypad_row, A;end of index thig
    movwf row_temp
    
    movf Keypad_column
    andlw 0x0F
    sublw 0x01
    addwf row_temp
    ;iorwf row_temp
    movwf Keypad_index
    return

    
Keypad_lookup:
    call Keypad_indexing
    movf  Keypad_index, W      ; index 0?15
    addlw  low(KeyMap)         ; add base address of table --- the pointer
    movwf TBLPTRL              ; set low byte of table pointer
    movlw high(KeyMap)
    movwf TBLPTRH              ; set high byte of table pointer
    tblrd*+                    ; read table entry, auto-increment pointer
    movf  TABLAT, W            ; W = ASCII value
    return
    
loop_keypad:
    call LCD_Setup
    call Keypad_lookup
    call LCD_Write_Message

;KeyPad_Transmit_Message:	    ; Message stored at FSR2, length stored in W
;    movwf   KeyPad_counter, A
;KeyPad_Loop_message:
;    movf    POSTINC2, W, A
;    call    KeyPad_Transmit_Byte
;    decfsz  KeyPad_counter, A
;    bra	    KeyPad_Loop_message
;    return

;KeyPad_Transmit_Byte:	    ; Transmits byte stored in W
;    btfss   TX1IF	    ; TX1IF is set when TXREG1 is empty
;    bra	    KeyPad_Transmit_Byte
;    movwf   TXREG1, A
;    return



