#include <xc.inc>

global  ADC_Setup, ADC_Read, ADC_transmit 
extrn	UART_Setup, UART_Transmit_Message  ; external uart subroutines
extrn	LCD_Setup, LCD_Write_Message, LCD_Write_Hex ; external LCD subroutines    
    
    psect	udata_bank4 ; reserve data anywhere in RAM (here at 0x400)
myArray:    ds 0x80 ; reserve 128 bytes for message data

psect	udata_acs   ; reserve data space in access ram
    counter:    ds 1    ; reserve one byte for a counter variable
    adc_trans: ds 2
    
psect	adc_code, class=CODE
   
    
ADC_Setup:
	bsf	TRISA, PORTA_RA0_POSN, A  ; pin RA0==AN0 input
	;bsf	TRISA, PORTA_RA1_POSN, A ; pin RA1=AN1 input
	movlb	0x0f
	bsf	ANCON0, 0   ;ANSEL0;, 0	    ; set AN0 to analog
	;bsf	ANCON0, 1    ;bsf	ANSEL0, 1   ; set AN1 to analog
	movlb	0x04
	;movlw   0x01	    ; select AN0 for measurement
	;movwf   ADCON0, A   ; and turn ADC on
	movlw   0x30	    ; Select 4.096V positive reference
	movwf   ADCON1,	A   ; 0V for -ve reference and -ve input
	movlw   0xF6	    ; Right justified output
	movwf   ADCON2, A   ; Fosc/64 clock and acquisition times
	lfsr	0, adc_trans	; Load FSR0 with address in RAM	

	return

	
ADC_Read:
	movlw   0x01	    ; select AN0 for measurement
	movwf   ADCON0, A   ; and turn ADC on
	bsf	GO	    ; Start conversion by setting GO bit in ADCON0
	call adc_loop
	return

ADC_Read_1:
	movlw   0x05	    ; select AN0 for measurement
	movwf   ADCON0, A   ; and turn ADC on
	bsf	GO	    ; Start conversion by setting GO bit in ADCON0
	call adc_loop
	return

adc_loop:
	btfsc   GO	    ; check to see if finished
	bra	adc_loop
	return
ADC_transmit:		
    call	ADC_Read
    movf	ADRESH, W, A
    call	LCD_Write_Hex
    movf	ADRESL, W, A
    call	LCD_Write_Hex
    call	ADC_Read_1
    movf	ADRESH, W, A
    call	LCD_Write_Hex
    movf	ADRESL, W, A
    call	LCD_Write_Hex
    ;movwf	POSTINC0
    ;movlw	adc_trans	; output message to UART
    ;lfsr	2, adc_trans
    ;call	UART_Transmit_Message
    ;goto	ADC_transmit		; goto current line in code
    return
	
end