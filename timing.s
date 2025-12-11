#include <xc.inc>
    global  Setup_clock, clock_loop
    extrn	Setup_pwm, generate_pulse
    extrn	ADC_Setup, ADC_Read, ADC_Read_1, panel_read
    extrn	calc_loop, Setup_Calc
psect udata_acs
    pulse_width_low: ds 1
    pulse_width_high: ds 1
    pulse_width: ds 1
psect	pwm_code, class=CODE

Setup_clock: 
    ; setup for timer 0
    movlw 0x13    ; prescaler 1:16, source FOSC/4
    movwf T0CON, A
    return

clock_loop:
     ;move preloaded timer lnegth to clock to make 20ms peroid
    movlw 0xB2  
    movwf TMR0H, A
    movlw 0x00
    movwf TMR0L, A
    
    BSF T0CON,7 , A ; start timer 0
    ;reading the LDR values
    call ADC_Read   ; reading LDR vals for calcultion
    call ADC_Read_1	; reading LDR vals for calcultion
    ;call panel_read ; data collection from solar pannel
    ;all Setup_Calc
    call calc_loop  ; performing calculation 
    
    
        
    movlw 0xFF
    movwf PORTE, A
    call generate_pulse ; generating the PWM pulse according to the pi calc
    movlw 0x00
    movwf PORTE, A
    
WaitOverflow:
    btfss   INTCON,2, A
    bra     WaitOverflow
    
    
    bcf T0CON,7, A   ; stop clcok
    bcf INTCON, 2, A ; clear timer overflow flag
 
    
    ;clear the clcok timer length 
    movlw 0x00 
    movwf TMR0H, A
    movlw 0x00
    movwf TMR0L, A
    
    ;repeat the loop
    bra clock_loop; 
    
    
    end
    
