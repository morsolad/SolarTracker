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
    
psect	calculation_code, class=CODE

Setup_Calc:
    movlw 0x01
    movwf Kp_fixed, A
    
    movlw 0xD1 ; setting up the inital angle value high byte
    movwf temp_H, a

    movlw 0x00 ; setting up the inital angle value low byte
    movwf temp_L, A
    return


;ADC values are 12 bit right justified
;just doing interger maths atm
    
    
    
Theta_sum_calc:
    ; --- add low bytes ---
    movf    ADC_Value1_L, W , A  ; W = ADC1_L
    addwf   ADC_Value0_L, W , A    ; W = ADC1_L + ADC0_L
    movwf   sum_L, A            ; store low byte

    ; --- add high bytes with carry ---
    movf    ADC_Value1_H, W, A  ; W = ADC1_H
    addwfc  ADC_Value0_H, W, A      ; W = ADC1_H + ADC0_H + carry from low byte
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
    btfsc Theta_H, 7
    goto Negatives
Positives:
    movlw 0x00
    movwf sign    
    ; --- Multiply low byte ---
Negatives:
    comf Theta_H, F
    comf Theta_L, F
    incfsz Theta_L
    incf Theta_H
    ;storing the sign
    movlw 0x01
    movwf sign
    ;may need to store sign flag
multiplicaiton:  
    movf    Theta_L, W, A
    mulwf   Kp_fixed, A       ; PRODL:PRODH = Theta_L * Kp_fixed
    movf    PRODL, W, A
    movwf   P_L, A            ; store low byte of result
    movf    PRODH, W, A
    movwf   Temp, A           ; store high byte from low*kp

    ; --- Multiply high byte ---
    movf    Theta_H, W, A
    mulwf   Kp_fixed ,A      ; PRODL:PRODH = Theta_H * Kp_fixed
    addwf   Temp, W, A        ; add high byte from low*kp multiplication
    movwf   P_H, A            ; store high byte of proportional term
;we need to chnage th sign back eventally
    return
    
Theta_calc:
    ; P_H, P_L is q8.8 fixed point
    
     movf P_L, w, A ; adding the low byte of the step to the old pulse width
     addwf temp_L, w, A
     movwf T_PWM_L, A
     
     movf P_H, A ;adding the high byte of the step to the old pulse width
     addwfc temp_H, w, A
     movwf T_PWM_H, A
     
     movff T_PWM_L, temp_L, A ; moving the new pulse width to the temp registor to be used for the next step 
     movff T_PWM_H, temp_H, A 

    return
   
clamp_PWM_H:
    movlw 0xC1;upper bound of the PWM range
    cpfsgt T_PWM_H, A ; goto lower bound check if in range
    goto clamp_PWM_L
    
    movwf T_PWM_H, A ; clamping the upper byte 
    ;NEED TO ADD UPPER BOUND FOR THE LOWERBYTLE???
clamp_PWM_L:
    movlw 0xB1;upper bound of the PWM range low byte
    cpfslt T_PWM_H, A ; goto lower bound check if in range
    return
    
    movwf T_PWM_H, A ; clamping the upper byte 
    return

calc_loop:
    call Theta_sum_calc
    call Theta_signed_calc
    call Proportional_Calc
    call Theta_calc
    call clamp_PWM_H
    ;movf ADC_Value1_L, W , A; need to make adc values for both 1 and 2 upadte.
    ;call UART_Transmit_Byte
    ;movf ADC_Value1_H, W, A
    ;call UART_Transmit_Byte
    
    ;goto	ADC_transmit		; goto current line in code
    ;movff   ADC_Value1_L, ADRESH
    ;movff   ADC_Value0_H, ADRESL
    ;movf	ADRESH, W, A
    ;call	LCD_Write_Hex
    ;movf	ADRESL, W, A
    ;call	LCD_Write_Hex
    return