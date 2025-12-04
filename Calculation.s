#include <xc.inc>

global calc_loop, Setup_Calc, T_PWM_L, T_PWM_H
extrn	UART_Setup, UART_Transmit_Message, UART_Transmit_Byte  ; external uart subroutines
extrn	LCD_Setup, LCD_Write_Message, LCD_Write_Hex ; external LCD subroutines 
extrn	ADC_Value0_H, ADC_Value0_L, ADC_Value1_H, ADC_Value1_L

psect	udata_acs   ; reserve data space in access ram
    counter:    ds 1    ; reserve one byte for a counter variable
    adc_trans: ds 2
    Theta_L: ds 1
    Theta_H: ds 1
    sum_H: ds 1
    sum_L: ds 1
    P_L: ds 1
    P_H: ds 1
    Kp_fixed: ds 1
    T_PWM_L: ds 1
    T_PWM_H: ds 1
    temp_H: ds 1  ; q8.8
    temp_L: ds 1
    Temp: ds 1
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
    

    ;movlw 0x00 ; setting up the inital angle value low byte
    ;movwf ADC_Value0_L, A

    ;movlw 0x00 ; setting up the inital angle value low byte
    ;movwf ADC_Value0_H, A

    ;movlw 0x10 ; setting up the inital angle value low byte
    ;movwf ADC_Value1_L, A

    ;movlw 0x10 ; setting up the inital angle value low byte
    ;movwf ADC_Value1_H, A
    return


;ADC values are 12 bit right justified
;just doing interger maths atm
    
    
    
Theta_sum_calc:
    ; --- add low bytes ---
    movf    ADC_Value0_L, W , A  ; W = ADC1_L
    addwf   ADC_Value1_L, W , A    ; W = ADC1_L + ADC0_L
    movwf   sum_L, A            ; store low byte

    ; --- add high bytes with carry ---
    movf    ADC_Value0_H, W, A  ; W = ADC1_H
    addwfc  ADC_Value1_H, W, A      ; W = ADC1_H + ADC0_H + carry from low byte
    movwf  sum_H, A             ; store high byte
        
    return


Theta_signed_calc:
    ; --- subtract low byte ---
    movf    ADC_Value1_L, W, A      ; W = ADC1_L
    subwf   ADC_Value0_L, W  ,A    ; W = ADC1_L - ADC0_L
    movwf   Theta_L , A             ; save low byte

    ; --- subtract high byte with borrow ---
    movf    ADC_Value1_H, W, A      ; W = ADC1_H
    subwfb  ADC_Value0_H, W, A      ; W = ADC1_H - ADC0_H - borrow
    movwf   Theta_H, A              ; save high byte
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
    call Theta_sum_calc
    call Theta_signed_calc
    call Proportional_Calc
    call Theta_calc
    call clamp_PWM_lowbound
    ;movf T_PWM_H, W , A; need to make adc values for both 1 and 2 upadte.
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