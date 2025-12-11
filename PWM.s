#include <xc.inc>
    global  Setup_pwm, generate_pulse, interrupt
extrn	T_PWM_L, T_PWM_H
    extrn UART_Transmit_Byte
    
psect	pwm_code, class=CODE

Setup_pwm:
    ; Pulling all pins on port D low
    movlw 0x00
    movwf LATD, A
    
    ; Turning portD for output
    movlw 0x00
    movwf TRISD, A 
    
    
    BSF INTCON, 7, A ; global interupts on
    BSF INTCON, 6, A ; glbal peripherail interupts
    BSF PIE1, 0, A ; enable interrupts for timer 1
   
    ; setup for timer 1 was on 11110000 
    movlw 00010000 ; prescaler 1:2, source FOSC/4
    movwf T1CON ,A
    
    return

   
generate_pulse:
    ; move the pulse width form calcualtions into the inital value for timer 1
    movff T_PWM_H, TMR1H, A
    movff T_PWM_L, TMR1L, A
    
    BSF T1CON,0 , A ; start timer 1
    bsf LATD, 1, A ; Set lat D pin 1 voltage high

    return
    
interrupt:
    bcf PIR1, 0,  A ; clears timer 1 intterupt flag
    bcf LATD, 1, A ; Set lat D pin 1 voltage low
    bcf T1CON,0 , A ; stops timer 1
    retfie
    