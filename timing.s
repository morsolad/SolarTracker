#include <xc.inc>
    global  Setup_clock, clock_loop
    extrn	Setup_pwm, generate_pulse
    extrn	ADC_Setup, ADC_Read, ADC_Read_1,  ADC_transmit
    extrn	calc_loop
psect udata_acs
    pulse_width_low: ds 1
    pulse_width_high: ds 1
    pulse_width: ds 1
psect	pwm_code, class=CODE

Setup_clock: 

    movlw 0x12	    ; prescaler 1:16 , 1:8 also achieves same effect 
    movwf T0CON ,A

    ; setting port F for output
    movlw 0x00
    movwf TRISF, A
    return

clock_loop:
    movlw 0xB2  
    movwf TMR0H, A
    movlw 0x00
    movwf TMR0L, A ;move timer lnegth to clock
    BSF T0CON,7 , A ; start timer

WaitOverflow:
    btfss   INTCON,2, A
    bra     WaitOverflow
    bcf T0CON,7, A   ; stop clcok
    bcf INTCON, 2, A ; clear timer flag
    call ADC_Read   ; reading LDR vals for calcultion
  
    ;DATA COLLECTION FOR VOLAGE OF PANEL:
    ;movf T_PWM_H, W , A
    ;call UART_Transmit_Byte
    ;movf T_PWM_L, W, A
    ;call UART_Transmit_Byte
  
    call ADC_Read_1	; reading LDR vals for calcultion
    call calc_loop  ; performing calculation 
    call generate_pulse
 
    movlw 0x00  ;clear the clcok timer length 
    movwf TMR0H, A
    movlw 0x00
    movwf TMR0L, A
    bra clock_loop
    
    
    end
    
