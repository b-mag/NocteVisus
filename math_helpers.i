;***************************************************************************
; SHARED MATH HELPER ROUTINES
; Used by all effects for trigonometry and multiplication
;***************************************************************************

; Simple sine approximation (input in A, output in A)
; Input: angle (0-255)
; Output: sine value (-127 to 127)
calc_sine:
                PSHS A
                TFR A,B
                ANDB #$3F
                
                CMPA #64
                BLT sine_q1
                CMPA #128
                BLT sine_q2
                CMPA #192
                BLT sine_q3
                
                LDB #64
                SUBB 0,S
                ANDB #$3F
                JSR sine_table_lookup
                NEGA
                BRA sine_done
                
sine_q3:
                SUBB #64
                JSR sine_table_lookup
                NEGA
                BRA sine_done
                
sine_q2:
                LDB #64
                SUBB 0,S
                ANDB #$3F
                JSR sine_table_lookup
                BRA sine_done
                
sine_q1:
                JSR sine_table_lookup
                
sine_done:
                PULS B
                RTS

sine_table_lookup:
                CMPB #32
                BLT sine_first_half
                LDA #64
                SUBA #0
                SUBB #0
sine_first_half:
                TFR B,A
                LSLA
                RTS

; Cosine calculation (just sine with 90 degree phase shift)
calc_cosine:
                ADDA #64
                JSR calc_sine
                RTS

; Multiply A by B, result in A (divided by 4 for scaling)
; Preserves B on stack if needed
multiply_by_b:
                TSTA
                BEQ mult_zero
                TSTB
                BEQ mult_zero
                
                PSHS A
                CLRA
                
mult_loop:
                ADDA ,S
                DECB
                BNE mult_loop
                
                ASRA
                ASRA
                PULS B
                RTS
                
mult_zero:
                CLRA
                RTS