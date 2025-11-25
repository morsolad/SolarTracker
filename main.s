#include <xc.inc>

extrn	UART_Setup, UART_Transmit_Message  ; external uart subroutines
extrn	LCD_Setup, LCD_Write_Message, LCD_Write_Hex, LCD_delay_ms ; external LCD subroutines
extrn	ADC_Setup, ADC_Read, ADC_transmit		   ; external ADC subroutines
extrn	Setup_pwm, generate_pulse
psect	udata_acs   ; reserve data space in access ram
counter:    ds 1    ; reserve one byte for a counter variable
delay_count:ds 1    ; reserve one byte for counter in the delay routine
adc_trans: ds 2
pulse_width: ds 2
    
psect	udata_bank4 ; reserve data anywhere in RAM (here at 0x400)
myArray:    ds 0x80 ; reserve 128 bytes for message data

psect	code, abs	
rst: 	org 0x0
 	goto	setup

	; ******* Programme FLASH read Setup Code ***********************
setup:	bcf	CFGS	; point to Flash program memory  
	bsf	EEPGD 	; access Flash program memory
	call	UART_Setup	; setup UART
	call	LCD_Setup	; setup UART
	call	ADC_Setup	; setup ADC
	goto	start
	
	; ******* Main programme ****************************************
start: 	
    call Setup_pwm
    call generate_pulse
    
    
    call Setup_pwm
    call generate_pulse
    call LCD_delay_ms
    
    call Setup_pwm
    call generate_pulse
    call LCD_delay_ms
    call Setup_pwm
    call generate_pulse   
    call LCD_delay_ms
    call Setup_pwm
    call generate_pulse
    call LCD_delay_ms 
    call Setup_pwm
    call generate_pulse
    Call ADC_transmit

