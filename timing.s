#include <xc.inc>
    global  Setup_clock, clock_loop
    extrn	Setup_pwm, generate_pulse
    extrn	ADC_Setup, ADC_Read, ADC_transmit
psect udata_acs
    pulse_width_low: ds 1
    pulse_width_high: ds 1
    pulse_width: ds 1
psect	pwm_code, class=CODE

Setup_clock: 
    movlw 11110000          ; prescaler 1:2 ? adjust if needed
    movwf T1CON ,A
    movlw 0x00
    movwf TRISF
    return

clock_loop:
    BCF T1CON,0
    movlw 0x00
    movwf TMR1H, A
    movlw 0x00
    movwf TMR1L, A ;move timer lnegth to clock
    BSF T1CON,0 , A ; start timer

WaitOverflow:
    btfss   PIR1, 0,  A
    bra     WaitOverflow
    bcf T1CON,0, A   ; stop clcok
    bcf PIR1, 0 ; clear timer flag
    call Setup_pwm
    call generate_pulse
    call ADC_transmit
    
    
    movwf TMR0L, A
    movf PORTF
    
    
    
    
    movlw 0x00  ;clear the clcok timer length 
    movwf TMR1H
    movlw 0x00
    movwf TMR1L
    bra clock_loop
    
    
    end
    
