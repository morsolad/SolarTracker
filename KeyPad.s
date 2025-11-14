#include <xc.inc>
extrn	LCD_Setup, LCD_Write_Message, LCD_Send_Byte_I, LCD_delay_ms
    
global Keypad_lookup,Keypad_Setup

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

indexmap:
    db '00010001b','00010010b','00010100b','00011000b'
    db '00100001b','00100010b','00100100b','00101000b'
    db '01000001b','01000010b','01000100b','01001000b'
    db '10000001b','10000010b','10000100b','10001000b'

    ALIGN 2


    
psect	Keypad_code,class=CODE
Keypad_Setup:
    bsf REPU
    clrf LATE, A
    movlw 0x00
    movwf LATE
    bcf	CFGS	; point to Flash program memory  
    bsf	EEPGD 	; access Flash program memory
    return
    
Read_Keypad_Rows:
    movlw 0x0F
    movwf TRISE, A
    call LCD_delay_ms
    movlw 0xF0
    movwf LATE
    call LCD_delay_ms  
    clrf Keypad_row, A
    movff PORTE, Keypad_row
    return
    
 Read_Keypad_Columns:
    
    movlw 0xF0
    movwf TRISE, A
    call LCD_delay_ms
    movlw 0x0F
    movwf LATE
    call LCD_delay_ms
    clrf Keypad_row, A
    movff PORTE, Keypad_column
    return
    
Keypad_indexing:
    call Read_Keypad_Rows
    call Read_Keypad_Columns
    movf Keypad_row
    andlw 0xF0
    movwf row_temp
    movf Keypad_column
    andlw 0x0F
    iorwf row_temp 
    movwf Keypad_index

move:
    movlw 0x0F
    movf Keypad_counter
    addlw low(indexmap)	; address of data in PM
    movwf TBLPTRL, A	; load low byte to TBLPTRL
    movf  Keypad_index, W      ; index 0?15
    movlw  low highword(indexmap)         ; add base address of table --- the pointer
    movwf TBLPTRU, A	; load upper bits to TBLPTRU
    movlw high(indexmap)
    movwf TBLPTRH              ; set high byte of table pointer
loop:
    tblrd*+                    ; read table entry, auto-increment pointer    
    movf TABLAT
    xorwf Keypad_index
    movf Keypad_index
    movlw 0x0
    CPFSEQ Keypad_index
    call decrease
    return
decrease:    
    DECFSZ Keypad_counter, f
    bra loop
    return
  
 

    
Keypad_lookup:
    call Keypad_indexing
    movf Keypad_counter
    addlw low(KeyMap)	; address of data in PM
    movwf TBLPTRL, A	; load low byte to TBLPTRL
    movf  Keypad_index, W      ; index 0?15
    movlw  low highword(KeyMap)         ; add base address of table --- the pointer
    movwf TBLPTRU, A	; load upper bits to TBLPTRU
    movlw high(KeyMap)
    movwf TBLPTRH              ; set high byte of table pointer
    tblrd*+                    ; read table entry, auto-increment pointer
    ;movff	TABLAT, POSTINC0; move data from TABLAT to (FSR0), inc FSR0	
    ;movf  TABLAT, W            ; W = ASCII value
    return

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



