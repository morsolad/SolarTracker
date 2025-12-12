#include <xc.inc>

global calc_loop, Setup_Calc, T_PWM_L, T_PWM_H
extrn	UART_Setup, UART_Transmit_Message, UART_Transmit_Byte  ; external uart subroutines
extrn	LCD_Setup, LCD_Write_Message, LCD_Write_Hex ; external LCD subroutines 
extrn	ADC_Value0_H, ADC_Value0_L, ADC_Value1_H, ADC_Value1_L

psect	udata_acs   ; reserve data space in access ram
    ; varible used in ratio calculation
    decimal_H: ds 1
    decimal_L: ds 1
    result_H: ds 1
    result_L: ds 1
    sum_L: ds 1
    sum_H: ds 1
    Temp1: ds 1
    Temp2: ds 1    
    
    counter:    ds 1    ; reserve one byte for a counter variabl
    
    
    ;varible used in the multiplicatoin subroutine
    P_L: ds 1
    P_H: ds 1
    Kp_fixed: ds 1
    sign: ds 1
    Temp: ds 1
    
    T_PWM_L: ds 1
    T_PWM_H: ds 1
    
    
    ;varibles used in the intergral error calc
    temp_H: ds 1  ; q8.8
    temp_L: ds 1
    old_temp_L: ds 1
    old_temp_H: ds 1    
 
    
psect	calculation_code, class=CODE

Setup_Calc:
    movlw 0xD4 ; setting up the inital timer preload value high byte
    movwf temp_H, A

    movlw 0x00 ; setting up the inital timer preload value low byte
    movwf temp_L, A
    
    return
 
    
    
    

ADC_Sum:
    ; Suming the ADC values
    movf    ADC_Value0_L, W, A
    addwf   ADC_Value1_L, W, A
    movwf   sum_L, A

    movf    ADC_Value0_H, W, A
    addwfc  ADC_Value1_H, W, A
    movwf   sum_H, A

Division_Start:
    ; setup for division
    movlw   0x10
    movwf   counter, A

    clrf    result_L, A
    clrf    result_H, A
    clrf    decimal_L, A
    clrf    decimal_H, A

division:
    ; 32-bit left shift of: ADC0_H:ADC0_L:decimal_H:decimal_L
    rlcf    decimal_L, F, A
    rlcf    decimal_H, F, A
    rlcf    ADC_Value0_L, F, A
    rlcf    ADC_Value0_H, F, A

    ; 16-bit left shift quotient of result_H:result_L
    rlcf    result_L, F, A
    rlcf    result_H, F, A

    ; Compareing if ADC0_H:ADC0_L >= sum_H:sum_L
    movf    sum_H, W, A
    subwf   ADC_Value0_H, W, A
    btfsc   STATUS, 0, A
    goto    Do_Subtract
    btfsc   STATUS, 2, A
    goto    HighEqual
    goto    No_Subtract

HighEqual:
    movf    sum_L, W, A
    subwf   ADC_Value0_L, W, A
    btfsc   STATUS, 0, A
    goto    Do_Subtract
    goto    No_Subtract

Do_Subtract:
    movf    sum_L, W, A
    subwf   ADC_Value0_L, F, A
    movf    sum_H, W, A
    subwfb  ADC_Value0_H, F, A
    bsf     result_L, 0, A
No_Subtract:
    decfsz  counter, F, A
    goto    division

    ; Convert Q16.0 -> Q8.8
    movf    result_H, W, A
    movwf   Temp1, A
    movf    result_L, W, A
    movwf   Temp2, A
    movf    Temp1, W, A
    movwf   result_L, A
    clrf    result_H, A
    return

    
    
;subroutine calculates the error of the ratio from 0.5 in q8.8 ie 0x0080
    
Theta_signed_calc_ratio:
    ;subtract 0.5 from low byte on the ratio
    movlw   0x80
    subwf   result_L, F, A

    ; subtract high byte of ratio with borrow
    movlw   0x00
    subwfb  result_H, F, A
    
    
    ;Removing 0x7F from our vlaues as it occurs due to rounding and error from our division subroutine
    movlw 0x7F
    cpfseq result_L, A
    bra contine

    movlw 0x00
    movwf result_L, A 


    contine:
    ; reversing the sign as we want it too movw towards light
    comf result_L, F, A
    comf result_H, F, A    
    movlw 0x01
    addwf result_L, F,A
    movlw 0x00
    addwfc result_H, F, A
    return

;subroutine calculates multiples the error by kp_fixed
Proportional_Calc:

check_sign: ; checking sign as we must do multiplication on absolute values
    btfsc result_H, 7, A
    goto Negatives
Positives:
    ;storing the sign
    movlw 0x01
    movwf sign, A   
    goto multiplication
Negatives:
    ;taking the absolute value
    comf result_L, F, A
    comf result_H, F, A    
    movlw 0x01
    addwf result_L, F,A
    movlw 0x00
    addwfc result_H, F, A
    ;storing the sign
    movlw 0x00
    movwf sign, A
multiplication:
    call Check_Deadzone ;checking the error is large enough tonot be noise
    ; mulitply the low byte by Kp_fixed
    movf    result_L, W, A
    mulwf   Kp_fixed, A          
    movf    PRODL, W, A
    movwf   P_L, A              
    movf    PRODH, W, A
    movwf   Temp, A             

    ; mulitply the high byte by Kp_fixed and add the high byte of the low byte multplication
    movf    result_H, W, A
    mulwf   Kp_fixed, A        
    addwf    Temp, W, A       
    
    ;Store the result in a new varible so we can reuse theta for other calculations 
    movf    PRODL, W, A
    movwf   P_H, A             

    movf    PRODH, W, A
    movwf   Temp2, A
sign_revert:
    ;checking the origional sign to negative if it was initally negative
    btfsc   sign, 0,A
    return; if positive initally return
    
    ;converting the product sign if negative
    comf P_L, F, A
    comf P_H, F, A    
    movlw 0x01
    addwf P_L, F,A
    movlw 0x00
    addwfc P_H, F, A
 
    ;converting the error back to it origional sign for use again
    comf result_L, F, A
    comf result_H, F, A    
    movlw 0x01
    addwf result_L, F,A
    movlw 0x00
    addwfc result_H, F, A

    return

    
Check_Deadzone:
    ; Deadzone threshold = 0x000D
    
    
    ; checking if high byte is 0x00
    movlw   0x00
    cpfseq  result_H, A
    goto DZ_Exit         

    ; if high byte=0x00 checking if low byte is less than 0x0D
    movlw   0x0D
    cpfslt  result_L, A 
    goto DZ_Exit

    ; if less than 0x0D clear the values so they are not used
    clrf    result_H, A
    clrf    result_L, A

; exit for after clearing or no deadzone needed
DZ_Exit:
    return   

    
    
; this subrountine claculates the intergral contrbution for the PI    
Intergral_term: 
    
    ;moving the current value of the pulse width to a varible to calculate with
     movff temp_L, old_temp_L, A
     movff temp_H, old_temp_H, A
     ;adding the low byte of the calculated value to the old pulse width
     movf temp_L, W, A 
     addwf P_L, W, A
     
     ;moving this value to the new pulse width
     movwf T_PWM_L, A
     
     ;clearing the  registor
     movlw 0x00
     
     ;adding the high byte of the calculated value to the old pulse width
     movf temp_H,W,  A
     addwfc P_H, W, A
     
     ;moving this value to the new pulse width
     movwf T_PWM_H, A
     
     
     ; moving the new pulse width to the temp registor to be used for the next step  
     movff T_PWM_L, temp_L, A 
     movff T_PWM_H, temp_H, A 
    return
    

Proportional_term_addon:
    
    ; moving the pulse width and adding the low byte of the calculated proportional term
     movf T_PWM_L, W, A
     addwf P_L, W, A
     movwf T_PWM_L, A
 
     ;adding the high byte of the calculated proportional term to the pulse width
     movf T_PWM_H,W,  A 
     addwfc P_H, W, A
     movwf T_PWM_H, A
     
     
clamp_PWM_and_anti_windup:
    movlw 0xE7 ;loading the upper bound of the timer preload, (smallest pulse)
    cpfsgt T_PWM_H, A ; check if the high byte is greater than this
    goto clamp_PWM_lowbound ; if lower check the lower bound of the preload
    
    ;moving the upper bound ot the high byte of the pulse width (clamping)
    movwf T_PWM_H, A
    
    ;moving 0x00 to the low byte
    movlw 0x00
    movwf T_PWM_L, A
    
    ; reverting the intergral term to the value it was before this term was added (anti-windup)
    movff old_temp_H, temp_H, A    
    movff old_temp_L, temp_L, A
clamp_PWM_lowbound:
    
    movlw 0xC1 ;loading the lower bound of the timer preload (longest pulse)
    cpfslt T_PWM_H, A ;check if the high byte is less than this
    return ; if less then return no clamping done
    
    ;moving the lower bound to the high byte of the pulse width (clamping)
    movwf T_PWM_H, A 
    
    ;moving 0x00 to the low byte
    movlw 0x00
    movwf T_PWM_L, A
    
    ;reverting the intergral term to the value it was before this term was added (anti-windup)
    movff old_temp_H, temp_H, A    
    movff old_temp_L, temp_L, A
    return

 
    
    
    
Intergral_part:
    ;calcualting the ratio of the 2 LDRs and computing its error from 0.5
    call ADC_Sum
    call Theta_signed_calc_ratio
    
    ;loading in the factor for the Intergral contrbution 
    movlw 0x02
    movwf Kp_fixed, A
    ;Multiplying the number and adding it to the sum of all previous intergrated erro
    call Proportional_Calc
    call Intergral_term 
    return
    
Proportional_Part:
    ;loading in the factor for the Proportional contrbution
    movlw 0x05
    movwf Kp_fixed, A
    
    ;Multiplying the number and adding it to the vlaue form the intergal
    call Proportional_Calc 
    call Proportional_term_addon
    return
    
    
calc_loop:
    ;calculating and adding the intergral and proportional part
    call Intergral_part
    call Proportional_Part
    
    ;limiting the time length generated from PI to the range accpected for the PWM module
    call clamp_PWM_and_anti_windup     
    return