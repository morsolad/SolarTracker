#include <xc.inc>
    global  Setup_pwm, generate_pulse, interrupt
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
    movlw 0x00
    movwf LATD, A
    movlw 0x00
    movwf TRISD, A
    

    movlw 10000011        ; prescaler 1:2 ? adjust if needed
    movwf T0CON ,A
    
    ;bcf INTCON, 5   
    bsf TMR0IE ; enable Timer2 interrupt
    bsf GIE   ; enable global interrupts
    
    
    

    movlw 0xFF
    movwf pulse_width_low
    movlw 0xFF
    movwf pulse_width_high 
    movlw 0xFF
    movwf pulse_width
    
    ;bsf INTCON, 5  ; enable peripheral interrupts
    
    return

   
generate_pulse:
    movlw 0x00
    movwf pulse_width
    subwf pulse_width_low, a
    movwf TMR0L, A ;move timer lnegth to clock
    movwf pulse_width_high
    movwf TMR0H, A
    

    bcf T0CON, 2
    BSF T0CON,7 , A ; start timer
    movlw 0xFF ; turn on lat D
    movwf LATD, A
    return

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
    
interrupt:
    bcf     INTCON, 2        ; Clear Timer2 interrupt flag
    bcf     LATD, 1             ; Set output pin low
    bcf     T0CON, 7       ; Stop Timer2
    retfie
    