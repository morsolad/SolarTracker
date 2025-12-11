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
    
    counter:    ds 1    ; reserve one byte for a counter variable
    
    
    ; varibles the errors moved too so we dont need to recalculate
    Theta_L: ds 1
    Theta_H: ds 1
    
    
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
    movlw 0x01
    movwf Kp_fixed, A
    
    movlw 0xD1 ; setting up the inital angle value high byte
    movwf temp_H, A

    movlw 0x00 ; setting up the inital angle value low byte
    movwf temp_L, A
    
    movlw 0x00
    movwf TRISE, A
    
    
    return
 
    
    
    

ADC_Sum:
    ; Sum ADC values
    movf    ADC_Value0_L, W, A
    addwf   ADC_Value1_L, W, A
    movwf   sum_L, A

    movf    ADC_Value0_H, W, A
    addwfc  ADC_Value1_H, W, A
    movwf   sum_H, A

Division_Start:
    ; --- setup for division ---
    movlw   0x10
    movwf   counter, A

    clrf    result_L, A
    clrf    result_H, A
    clrf    decimal_L, A
    clrf    decimal_H, A

division:
    ; 32-bit left shift dividend: ADC0_H:ADC0_L:decimal_H:decimal_L
    rlcf    decimal_L, F, A
    rlcf    decimal_H, F, A
    rlcf    ADC_Value0_L, F, A
    rlcf    ADC_Value0_H, F, A

    ; 16-bit left shift quotient: result_H:result_L
    rlcf    result_L, F, A
    rlcf    result_H, F, A

    ; Compare dividend >= divisor (ADC0_H:ADC0_L >= sum_H:sum_L)
    movf    sum_H, W, A
    subwf   ADC_Value0_H, W, A
    btfsc   STATUS, 0, A
    goto    HighGE
    btfsc   STATUS, 2, A
    goto    HighEqual
    goto    No_Subtract

HighEqual:
    movf    sum_L, W, A
    subwf   ADC_Value0_L, W, A
    btfsc   STATUS, 0, A
    goto    Do_Subtract
    goto    No_Subtract

HighGE:
    goto    Do_Subtract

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
    ; subtract low byte
    movlw   0x80
    subwf   result_L, F, A      ; result_L = result_L - 0x80

    ; subtract high byte with borrow
    movlw   0x00
    subwfb  result_H, F, A      ; result_H = result_H - 0 - borrow
    
    
    ;movf result_H, W , A
    ;call UART_Transmit_Byte
    ;movf result_L, W, A
    ;call UART_Transmit_Byte 
    
    
    
    movlw 0x7F
    cpfseq result_L, A
    bra contine

    movlw 0x00
    movwf result_L, A 
    

    

    

    
    
    contine:
    movff result_H, Theta_H
    movff result_L, Theta_L
    
    
    
    comf Theta_L, F, A
    comf Theta_H, F, A    
    movlw 0x01
    addwf Theta_L, F,A
    movlw 0x00
    addwfc Theta_H, F, A
    
    
    ;movf result_H, W , A
    ;call UART_Transmit_Byte
    ;movf result_L, W, A
    ;call UART_Transmit_Byte
    return

    
Proportional_Calc:
check_sign:
    btfsc Theta_H, 7, A
    goto Negatives
Positives:
    movlw 0x01
    movwf sign, A   
    goto multiplication
    ; --- Multiply low byte ---
Negatives:
    comf Theta_L, F, A
    comf Theta_H, F, A    
    movlw 0x01
    addwf Theta_L, F,A
    movlw 0x00
    addwfc Theta_H, F, A
    ;storing the sign
    movlw 0x00
    movwf sign, A
    ;may need to store sign flag
multiplication:  
    call Check_Deadzone
    movf    Theta_L, W, A
    mulwf   Kp_fixed, A          ; PRODL:PRODH = Theta_L * Kp_fixed

    movf    PRODL, W, A
    movwf   P_L, A               ; fractional low byte
    movf    PRODH, W, A
    movwf   Temp, A              ; fractional high byte

    ; -------------------------
    ; Multiply Theta_H * Kp
    ; -------------------------
    movf    Theta_H, W, A
    mulwf   Kp_fixed, A          ; PRODL:PRODH = Theta_H * Kp_fixed

    ; PRODL is the *low* byte of the integer contribution
    ; PRODH is the *high* byte of the integer contribution

    ; Add fractional carry into integer low byte
    movf    Temp, W, A           ; HIGH(Theta_L * Kp)
    addwf   PRODL, F, A          ; add into integer low byte
                                 ; carry goes into PRODH automatically

    ; Store corrected result
    movf    PRODL, W, A
    movwf   P_H, A               ; proper high byte for P now

    movf    PRODH, W, A
    movwf   Temp2, A             ; OPTIONAL: only if you need overflow
                                 ; otherwise PRODH can be ignored
;we need to chnage th sign back eventally also this can only do up to 16 bits if theres a carry we need anew space...  
sign_revert:
    btfsc   sign, 0,A
    return
    
    comf P_L, F, A
    comf P_H, F, A    
    movlw 0x01
    addwf P_L, F,A
    movlw 0x00
    addwfc P_H, F, A
 
    ;converting the error back to it origional sign for use in the proportional term
    comf Theta_L, F, A
    comf Theta_H, F, A    
    movlw 0x01
    addwf Theta_L, F,A
    movlw 0x00
    addwfc Theta_H, F, A

    return

    
Check_Deadzone:
    ; Deadzone threshold = 0x10
    movlw   0x00
    cpfseq  Theta_H, A             ; high byte must be 0
    goto DZ_Exit                  ; abs >= 256 ? outside DZ

    movlw   0x07
    cpfslt  Theta_L, A               ; skip if Temp < 5
    goto DZ_Exit                  ; outside DZ

    clrf    Theta_H, A
    clrf    Theta_L, A

DZ_Exit:
    return   

    
    
    
Intergral_term: 
    ; P_H, P_L is q8.8 fixed point
     movff temp_L, old_temp_L, A
     movf temp_L, W, A ; adding the low byte of the step to the old pulse width

     addwf P_L, W, A
     movwf T_PWM_L, A
 
     movlw 0x00

     movff temp_H, old_temp_H, A
     
     
     movf temp_H,W,  A ;adding the high byte of the step to the old pulse width
     addwfc P_H, W, A
     movwf T_PWM_H, A
     
     movff T_PWM_L, temp_L, A ; moving the new pulse width to the temp registor to be used for the next step   
     movff T_PWM_H, temp_H, A 
     
     ;btfsc   STATUS, 0
     ;bra limit
     
    return
    

Proportional_term_addon:
     movf T_PWM_L, W, A
     addwf P_L, W, A
     movwf T_PWM_L, A
 
     movf T_PWM_H,W,  A ;adding the high byte of the step to the old pulse width
     addwfc P_H, W, A
     movwf T_PWM_H, A
     
     ;btfsc   STATUS, 0
     ;bra limit
     
    movff T_PWM_H, temp_H, A    
    movff T_PWM_L, temp_L, A

     
     
; its this way round as a larger preload means a shorter timer and therefore a lower bound
clamp_PWM_and_anti_windup:
    movlw 0xE7;upper bound of the PWM range
    cpfsgt T_PWM_H, A ; goto lower bound check if in range
    goto clamp_PWM_highbound
    
    movwf T_PWM_H, A ; clamping the upper byte 
    movlw 0x00
    movwf T_PWM_L, A
    ;NEED TO ADD UPPER BOUND FOR THE LOWERBYTLE???
    movff old_temp_H, temp_H, A    
    movff old_temp_L, temp_L, A
clamp_PWM_highbound:
    movlw 0xC1;upper bound of the PWM range low byte
    cpfslt T_PWM_H, A ; goto lower bound check if in range
    return
    
    movwf T_PWM_H, A ; clamping the upper byte 
    movlw 0x00
    movwf T_PWM_L, A
    movff old_temp_H, temp_H, A    
    movff old_temp_L, temp_L, A
    return

 
    
    
    
Intergral_part:
    call ADC_Sum
	;DATA COLLECTION FOR VOLTAGE OF PANEL:WILL NEED ADC 3
    call Theta_signed_calc_ratio
    movlw 0x02
    movwf Kp_fixed, A
    call Proportional_Calc
    call Intergral_term 
    return
    
    
    
Proportional_Part:
    movlw 0x08
    movwf Kp_fixed, A
    call Proportional_Calc   
    return
    
    
calc_loop:

    movf ADC_Value0_H, W , a
    call UART_Transmit_Byte
    movf ADC_Value0_L, W, A
    call UART_Transmit_Byte   

    movf ADC_Value1_H, W , a
    call UART_Transmit_Byte
    movf ADC_Value1_L, W, A
    call UART_Transmit_Byte   
    ;movlw 0xFF
    ;movwf PORTE, A
    
    call Proportional_Part

    call Intergral_part
    call clamp_PWM_and_anti_windup   
    movf T_PWM_H, W , a
    call UART_Transmit_Byte
    movf T_PWM_L, W, A
    call UART_Transmit_Byte     
    ;movlw 0x00
    ;movwf PORTE, A
       
    ;movf T_PWM_H, W , A
    ;call UART_Transmit_Byte
    ;movf T_PWM_L, W, A
    ;call UART_Transmit_Byte
    ;goto	ADC_transmit		; goto current line in code
    ;movff   ADC_Value1_L, ADRESH
    ;movff   ADC_Value0_H, ADRESL
    ;movf	ADRESH, W, A
    ;call	LCD_Write_Hex
    ;movf	ADRESL, W, A
    ;call	LCD_Write_Hex
    return