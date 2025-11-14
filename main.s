#include <xc.inc>

extrn	UART_Setup, UART_Transmit_Message  ; external subroutines
extrn	LCD_Setup, LCD_Write_Message, LCD_Send_Byte_I, LCD_delay_ms
extrn   Keypad_lookup, Keypad_Setup
	
psect	udata_acs   ; reserve data space in access ram
counter:    ds 1    ; reserve one byte for a counter variable
delay_count:ds 1    ; reserve one byte for counter in the delay routine
    
psect	udata_bank4 ; reserve data anywhere in RAM (here at 0x400)
myArray:    ds 1 ; reserve 128 bytes for message data

psect	code, abs	
rst: 	org 0x0
 	goto	setup

	; ******* Programme FLASH read Setup Code ***********************
setup:	bcf	CFGS	; point to Flash program memory  
	bsf	EEPGD 	; access Flash program memory
	clrf myArray
	call	Keypad_Setup
	call	UART_Setup	; setup UART
	call	LCD_Setup	; setup UART
	goto	start
	
	; ******* Main programme ****************************************
start: 
	;lfsr	2, myArray
	call Keypad_lookup
	lfsr	2, myArray
	movff	TABLAT, POSTINC2
	movlw 0x01
	call	UART_Transmit_Message
	lfsr	2, myArray
	movlw	0x01	; output message to LCD
	;addlw	0xff		; don't send the final carriage return to LCD
	call	LCD_Write_Message


	goto	$		; goto current line in code

	; a delay subroutine if you need one, times around loop in delay_count
delay:	decfsz	delay_count, A	; decrement until zero
	bra	delay
	return
