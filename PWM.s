#include <xc.inc>
    global  Setup_pwm, generate_pulse
extrn	LCD_Setup, LCD_Write_Message, LCD_Write_Hex, LCD_delay_ms
    ;take a2 byte ipnut
    ;mpa the input between 1 and 2 ms
    ;raise portd high
    ;run a clock at small time increments
   ; ones the numnber of incremnst match th eneedtime stop
   ;make port d low
psect udata_acs
    pulse_width_low: ds 1
    pulse_width_high: ds 1
    pulse_width: ds 1
psect	pwm_code, class=CODE

Setup_pwm: 
    movlw 10000011        ; prescaler 1:2 ? adjust if needed
    ;movwf T0CON ,A
    movlw 0x00
    movwf LATD, A
    movlw 0x00
    movwf TRISD, A
    movlw 0xFF
    movwf pulse_width_low
    movlw 0xFF
    movwf pulse_width_high 
    movlw 0x00
    movwf pulse_width
    return

   
generate_pulse:
    movlw 0xFF
    movwf pulse_width

    subwf pulse_width_low, a
    

    movwf TMR0L, A ;move timer lnegth to clock
    movwf pulse_width_high
    movwf TMR0H, A
    BSF T0CON,7 , A ; start timer
    movlw 0xFF ; turn on lat D
    movwf LATD, A
WaitOverflow:
    btfss   INTCON,2, A
    bra     WaitOverflow

    movlw 0x00 ; turn off latD
    movwf LATD, A
    
    
    bcf     T0CON,7, A   ; stop clcok
    bcf INTCON, 2 ; clear timer flag

    movlw 0x00  ;clear the clcok timer length 
    movwf TMR0H
    movlw 0x00
    movwf TMR0L
    return    
    