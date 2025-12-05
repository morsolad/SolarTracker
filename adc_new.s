#include <xc.inc>

global  ADC_Setup, ADC_Read,ADC_Read_1, ADC_transmit, ADC_Value0_H, ADC_Value0_L, ADC_Value1_H, ADC_Value1_L 
extrn	UART_Setup, UART_Transmit_Message,UART_Transmit_Byte  ; external uart subroutines
extrn	LCD_Setup, LCD_Write_Message, LCD_Write_Hex, LCD_delay_x4us, LCD_delay_ms ; external LCD subroutines    
    
psect udata_bank4; reserve data anywhere in RAM (here at 0x400)
myArray:    ds 0x80 ; reserve 128 bytes for message data

psect	udata_acs   ; reserve data space in access ram
    counter:    ds 1    ; reserve one byte for a counter variable
    adc_trans: ds 2
    ADC_Value0_H: ds 1
    ADC_Value0_L: ds 1
    ADC_Value1_H: ds 1
    ADC_Value1_L: ds 1
    sum_H: ds 1
    sum_M: ds 1
    sum_L: ds 1
    
psect	adc_code, class=CODE
   
    
ADC_Setup:
	bsf	TRISA, PORTA_RA0_POSN, A  ; pin RA0==AN0 input
	;bsf	TRISA, PORTA_RA1_POSN, A ; pin RA1=AN1 input
	movlb	0x0f
	bsf	ANCON0, 0, A   ;ANSEL0;, 0	    ; set AN0 to analog
	;bsf	ANCON0, 1    ;bsf	ANSEL0, 1   ; set AN1 to analog
	movlb	0x04
	;movlw   0x01	    ; select AN0 for measurement
	;movwf   ADCON0, A   ; and turn ADC on
	movlw   0x30	    ; Select 4.096V positive reference
	movwf   ADCON1,	A   ; 0V for -ve reference and -ve input
	movlw   0xF6	    ; Right justified output
	movwf   ADCON2, A   ; Fosc/64 clock and acquisition times
	;lfsr	2, ADC_Value0_H	; Load FSR0 with address in RAM	

	return

	
ADC_Read:
	movlw   0x01	    ; select AN0 for measurement
	movwf   ADCON0, A   ; and turn ADC on
	bsf	GO	    ; Start conversion by setting GO bit in ADCON0
	call adc_loop
	movff   ADRESH, ADC_Value0_H, A
	movff   ADRESL, ADC_Value0_L, A ; ADRESL is the ouput registor from the ADC
	
	
	;DATA COLLECTION FOR VOLTAGE OF PANEL:WILL NEED ADC 3
	;movf T_PWM_H, W , A
	;call UART_Transmit_Byte
	;movf T_PWM_L, W, A
	;call UART_Transmit_Byte
    
    
	return

ADC_Read_1:
	movlw   0x05	    ; select AN0 for measurement
	movwf   ADCON0, A   ; and turn ADC on
	bsf	GO	    ; Start conversion by setting GO bit in ADCON0
	call adc_loop
	movff   ADRESH, ADC_Value1_H, A
	movff   ADRESL, ADC_Value1_L , A
	return

adc_loop:
	btfsc   GO	    ; check to see if finished
	bra	adc_loop
	return
ADC_transmit:		
    call ADC_Read
    movf ADC_Value0_H, W, A
    call UART_Transmit_Byte
    movf ADC_Value0_L, W, A
    call UART_Transmit_Byte
    
    
    
    
    
    movf	ADC_Value0_H, W, A
    call	LCD_Write_Hex
    movf	ADC_Value0_L, W, A
    call	LCD_Write_Hex

    call	ADC_Read_1
    movf	ADRESH, W, A
    call	LCD_Write_Hex
    movf	ADRESL, W, A
    call	LCD_Write_Hex
    
    
    
    ;lfsr	2, ADC_Value0_L
    ;movlw	ADC_Value0_L	; output message to UART
    ;call	UART_Transmit_Message
    ;goto	ADC_transmit		; goto current line in code
    return
	
    
    Theta_sum_calc:
    movlw 0x64
    movwf counter
    loop_sum:
    ; --- add low bytes ---
    movf    ADC_Value0_L, W , A  ; W = ADC1_L
    addwf   ADC_Value1_L, W , A    ; W = ADC1_L + ADC0_L
    movwf   sum_L, A            ; store low byte

    ; --- add high bytes with carry ---
    movf    ADC_Value0_H, W, A  ; W = ADC1_H
    addwfc  ADC_Value1_H, W, A      ; W = ADC1_H + ADC0_H + carry from low byte
    movwf  sum_H, A             ; store high byte
        
    return

end