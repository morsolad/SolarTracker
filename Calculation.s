#include <xc.inc>

global calc_loop, Setup_Calc, T_PWM_L, T_PWM_H
extrn	UART_Setup, UART_Transmit_Message, UART_Transmit_Byte  ; external uart subroutines
extrn	LCD_Setup, LCD_Write_Message, LCD_Write_Hex ; external LCD subroutines 
extrn	ADC_Value0_H, ADC_Value0_L, ADC_Value1_H, ADC_Value1_L

psect	udata_acs   ; reserve data space in access ram
	
    decimal_H: ds 1
    decimal_L: ds 1
    int_H: ds 1
    int_L: ds 1
    result_H: ds 1
    result_L: ds 1
    sum_L: ds 1
    sum_H: ds 1
	
    counter:    ds 1    ; reserve one byte for a counter variable
    adc_trans: ds 2
    Theta_L: ds 1
    Theta_H: ds 1
    P_L: ds 1
    P_H: ds 1
    Kp_fixed: ds 1
    T_PWM_L: ds 1
    T_PWM_H: ds 1
    temp_H: ds 1  ; q8.8
    temp_L: ds 1
    Temp: ds 1
    Temp2: ds 1
    sign: ds 1
    old_temp_L: ds 1
    old_temp_H: ds 1
    
psect	calculation_code, class=CODE

Setup_Calc:
    movlw 0x1
    movwf Kp_fixed, A
    
    movlw 0xD1 ; setting up the inital angle value high byte
    movwf temp_H, A

    movlw 0x00 ; setting up the inital angle value low byte
    movwf temp_L, A
    

    movlw 0x10 ; setting up the inital angle value low byte
    movwf ADC_Value0_L, A

    movlw 0x10 ; setting up the inital angle value low byte
    movwf ADC_Value0_H, A

    movlw 0x10 ; setting up the inital angle value low byte
    movwf ADC_Value1_L, A

    movlw 0x10 ; setting up the inital angle value low byte
    movwf ADC_Value1_H, A
    return


;ADC values are 12 bit right justified
;just doing interger maths atm
    
 ; we take the adc vlaues as q1
 ; 
    
 
 
 
calculate_ratios:
    ; --- add low bytes ---
    movf    ADC_Value0_L, W, A
    addwf   ADC_Value1_L, W, A
    movwf   sum_L, A

    ; --- add high bytes with carry ---
    movf    ADC_Value0_H, W, A
    addwfc  ADC_Value1_H, W, A
    movwf   sum_H, A

    movlw   0x10
    movwf   counter, A
    clrf    result_L, A
    clrf    result_H, A
    clrf    decimal_L, A
    clrf    decimal_H, A

    movff   ADC_Value0_H, int_H
    movff   ADC_Value0_L, int_L

division:
    ; -------- 32-bit left shift: decimal_L ? decimal_H ? int_L ? int_H
    rlcf    decimal_L, F, A
    rlcf    decimal_H, F, A
    rlcf    int_L,     F, A
    rlcf    int_H,     F, A

    ; -------- shift quotient left
    rlcf    result_L, F, A
    rlcf    result_H, F, A

    ; -------- compare int_H:int_L >= sum_H:sum_L

    ; high-byte compare: compute int_H - sum_H
    movf    sum_H, W, A
    subwf   int_H, W, A          ; W = int_H - sum_H

    ; if C = 1 ? int_H >= sum_H
    btfsc   STATUS, 0            ; carry bit
    bra     HighGE               ; int_H > sum_H ? subtract allowed

    ; if C = 0 AND Z = 0 ? int_H < sum_H ? no subtract
    btfsc   STATUS, 2            ; zero bit?
    bra     HighEqual            ; equal ? check low byte
    bra     No_Subtract

HighEqual:
    ; high bytes equal, now compare low bytes
    movf    sum_L, W, A
    subwf   int_L, W, A          ; W = int_L - sum_L

    btfsc   STATUS, 0            ; C = 1 ? int_L >= sum_L
    bra     Do_Subtract
    bra     No_Subtract

HighGE:
    ; int_H > sum_H, so subtraction must happen
    bra     Do_Subtract

Do_Subtract:
    movf    sum_L, W, A
    subwf   int_L, F, A
    movf    sum_H, W, A
    subwfb  int_H, F, A

    ; set quotient bit
    bsf     result_L, 0, A

No_Subtract:
    decfsz  counter, F, A
    bra     division

    return
    
    
 
Theta_signed_calc:
        
    ;DATA COLLECTION FOR VOLAGE OF PANEL:
    ; --- subtract low byte ---
    movf    ADC_Value1_L, W, A      ; W = ADC1_L
    subwf   ADC_Value0_L, W  ,A    ; W = ADC1_L - ADC0_L
    movwf   Theta_L , A             ; save low byte

    ; --- subtract high byte with borrow ---
    movf    ADC_Value1_H, W, A      ; W = ADC1_H
    subwfb  ADC_Value0_H, W, A      ; W = ADC1_H - ADC0_H - borrow
    movwf   Theta_H, A              ; save high byte
    return
 
Theta_signed_calc_ratio:
    ; subtract low byte
    movlw   0x80
    subwf   result_L, F, A      ; result_L = result_L - 0x80

    ; subtract high byte with borrow
    movlw   0x00
    subwfb  result_H, F, A      ; result_H = result_H - 0 - borrow
    
    
    movff result_H, Theta_H
    movff result_L, Theta_L
    return

    
    

CompareThreshold:
    ;-----------------------------------------
    ; Deadzone threshold = 5
    ;-----------------------------------------
    movlw   0x00
    cpfseq  Theta_H, A             ; high byte must be 0
    goto DZ_Exit                  ; abs >= 256 ? outside DZ

    movlw   0xFA
    cpfslt  Theta_L, A               ; skip if Temp < 5
    goto DZ_Exit                  ; outside DZ

    clrf    Theta_H, A
    clrf    Theta_L, A

DZ_Exit:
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
    call CompareThreshold
    movf    Theta_L, W, A
    mulwf   Kp_fixed, A       ; PRODL:PRODH = Theta_L * Kp_fixed
    movf    PRODL, W, A
    movwf   P_L, A            ; store low byte of result
    movf    PRODH, W, A
    movwf   Temp, A           ; store high byte from low*kp

    ; --- Multiply high byte ---
    movf    Theta_H, W, A
    mulwf   Kp_fixed ,A      ; PRODL:PRODH = Theta_H * Kp_fixed
    movf PRODL, W, A
    addwf   Temp, W, A        ; add high byte from low*kp multiplication
    movwf P_H, A    
    movlw 0x00
    addwfc PRODH, F, A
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

    return

    
   
    
Theta_calc:
    ; P_H, P_L is q8.8 fixed point
     movff temp_L, old_temp_L, A
     movf temp_L, w, A ; adding the low byte of the step to the old pulse width

     addwf P_L, w, A
     movwf T_PWM_L, A
     
     movlw 0x00

     movff temp_H, old_temp_H, A
     movf temp_H,w,  A ;adding the high byte of the step to the old pulse width
     addwfc P_H, w, A
     movwf T_PWM_H, A
 
     movff T_PWM_L, temp_L, A ; moving the new pulse width to the temp registor to be used for the next step 
     movff T_PWM_H, temp_H, A 
    return
   
    
; its this way round as a larger preload means a shorter timer and therefore a lower bound
clamp_PWM_lowbound:
    movlw 0xF1;upper bound of the PWM range
    cpfsgt T_PWM_H, A ; goto lower bound check if in range
    goto clamp_PWM_highbound
    
    movwf T_PWM_H, A ; clamping the upper byte 
    movlw 0x00
    movwf T_PWM_L, A
    ;NEED TO ADD UPPER BOUND FOR THE LOWERBYTLE???
    movff old_temp_H, temp_H, A    
    movff old_temp_L, temp_L, A
clamp_PWM_highbound:
    movlw 0xB1;upper bound of the PWM range low byte
    cpfslt T_PWM_H, A ; goto lower bound check if in range
    return
    
    movwf T_PWM_H, A ; clamping the upper byte 
    movlw 0x00
    movwf T_PWM_L, A
    movff old_temp_H, temp_H, A    
    movff old_temp_L, temp_L, A
    return

calc_loop:
    ;call calculate_ratios
    ;call Theta_signed_calc_ratio
    call Theta_signed_calc
    call CompareThreshold
    call Proportional_Calc
    call Theta_calc
    call clamp_PWM_lowbound

    

    
    ;goto	ADC_transmit		; goto current line in code
    ;movff   ADC_Value1_L, ADRESH
    ;movff   ADC_Value0_H, ADRESL
    ;movf	ADRESH, W, A
    ;call	LCD_Write_Hex
    ;movf	ADRESL, W, A
    ;call	LCD_Write_Hex
    return