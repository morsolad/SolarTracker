#include <xc.inc>

global calc_loop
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
    Temp: ds 1
    
psect	calculation_code, class=CODE

Setup_Calc:
    movlw 0xC0
    movwf Kp_fixed, A



Total_adc_vals:
    Theta_sum_calc:

    ; --- add low bytes ---
    movf    ADC_Value1_L, W, A     ; W = ADC1_L
    addwf   ADC_Value0_L, W , A     ; W = ADC1_L + ADC0_L
    movwf   sum_L            ; store low byte

    ; --- add high bytes with carry ---
    movf    ADC_Value1_H, W  , A    ; W = ADC1_H
    addwfc  ADC_Value0_H, W      ; W = ADC1_H + ADC0_H + carry from low byte
    movwf  sum_H             ; store high byte

    return


Theta_signed_calc:

    ; --- subtract low byte ---
    movf    ADC_Value1_L, W, A      ; W = ADC1_L
    subwf   ADC_Value0_L, W      ; W = ADC1_L - ADC0_L
    movwf   Theta_L              ; save low byte

    ; --- subtract high byte with borrow ---
    movf    ADC_Value1_H, W, A      ; W = ADC1_H
    subwfb  ADC_Value0_H, W      ; W = ADC1_H - ADC0_H - borrow
    movwf   Theta_H              ; save high byte

    return
    
Proportional_Calc:

    ; --- Multiply low byte ---
    
    movf    Theta_L, W, A
    mulwf   Kp_fixed       ; PRODL:PRODH = Theta_L * Kp_fixed
    movf    PRODL, W, A
    movwf   P_L            ; store low byte of result
    movf    PRODH, W, A
    movwf   Temp           ; store high byte from low*kp

    ; --- Multiply high byte ---
    movf    Theta_H, W, A
    mulwf   Kp_fixed       ; PRODL:PRODH = Theta_H * Kp_fixed
    addwf   Temp, W        ; add high byte from low*kp multiplication
    movwf   P_H            ; store high byte of proportional term

    return
    
calc_loop:
    call Theta_signed_calc
    call Proportional_Calc
    movf ADC_Value1_L, W , A; need to make adc values for both 1 and 2 upadte.
    ;call UART_Transmit_Byte
    movf ADC_Value1_H, W, A
    ;call UART_Transmit_Byte
    
    ;goto	ADC_transmit		; goto current line in code
    ;movff   ADC_Value1_L, ADRESH
    ;movff   ADC_Value0_H, ADRESL
    ;movf	ADRESH, W, A
    ;call	LCD_Write_Hex
    ;movf	ADRESL, W, A
    ;call	LCD_Write_Hex
    return