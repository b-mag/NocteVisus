;***************************************************************************
; PARTICLE EFFECTS - Fountain, Spray, Dissolve
;***************************************************************************

; Effect 1: Fountain
;***************************************************************************
draw_fountain_effect:
                LDA #50
                STA VIA_t1_cnt_lo
                
                LDB #8
                STB particle_count
                CLR particle_index
                
fountain_loop:
                LDA frame_counter
                SUBA particle_index
                SUBA particle_index
                ANDA #$1F
                STA temp_phase
                
                LDA temp_phase
                CMPA #16
                BLT fountain_rising
                
                SUBA #16
                NEGA
                ADDA #15
                SUBA #35
                STA temp_y
                BRA fountain_calc_x
                
fountain_rising:
                NEGA
                ADDA #15
                STA temp_y
                
fountain_calc_x:
                LDA particle_index
                LSLA
                LSLA
                SUBA #16
                
                LDB temp_phase
                CMPB #8
                BLT fountain_no_flare
                CMPB #24
                BGT fountain_no_flare
                TSTA
                BMI fountain_flare_left
                INCA
                INCA
                BRA fountain_no_flare
fountain_flare_left:
                DECA
                DECA
                
fountain_no_flare:
                STA temp_x
                
                LDA temp_phase
                CMPA #20
                BLT fountain_bright
                JSR Intensity_3F
                BRA fountain_draw
fountain_bright:
                JSR Intensity_7F
                
fountain_draw:
                LDA temp_y
                LDB temp_x
                JSR Moveto_d
                JSR Dot_here
                
                INC particle_index
                DEC particle_count
                BNE fountain_loop
                
                JSR Intensity_5F
                RTS

;***************************************************************************
; Effect 4: Spray
; 100-dot directional-ish spray, constrained to a 10x10 square
;***************************************************************************
draw_spray_effect:
                ; Set a reasonably short scale so all dots fit timing-wise
                LDA #50
                STA VIA_t1_cnt_lo

                ; Use up to 100 dots for the spray
                LDB #100
                STB particle_count
                CLR particle_index

                ; Slightly dimmer dots for the spray itself
                JSR Intensity_3F

spray_loop:
                ; temp_phase = (frame_counter + particle_index) & $1F
                LDA frame_counter
                ADDA particle_index
                ANDA #$1F
                STA temp_phase

                ; -------------------------------
                ; Compute Y position
                ;   Y starts near 0 and rises a bit,
                ;   but is clamped to a 10x10 square.
                ;   temp_y = ((temp_phase & $0F) - 8) clamped to [-5,5]
                ; -------------------------------
                LDA temp_phase
                ANDA #$0F        ; 0..15
                SUBA #8          ; -8..7

                ; Clamp high to +5
                CMPA #5
                BLE spray_y_hi_ok
                LDA #5
spray_y_hi_ok:
                ; Clamp low to -5
                CMPA #-5
                BGE spray_y_lo_ok
                LDA #-5
spray_y_lo_ok:
                STA temp_y

                ; -------------------------------
                ; Compute X position
                ;   X is a pseudo-random spread based on
                ;   index and frame, also clamped to [-5,5].
                ; -------------------------------
                LDB particle_index
                ADDB frame_counter
                ANDB #$0F        ; 0..15
                SUBB #8          ; -8..7

                ; Clamp high to +5
                CMPB #5
                BLE spray_x_hi_ok
                LDB #5
spray_x_hi_ok:
                ; Clamp low to -5
                CMPB #-5
                BGE spray_x_lo_ok
                LDB #-5
spray_x_lo_ok:
                STB temp_x

                ; Move and draw the dot
                LDA temp_y
                LDB temp_x
                JSR Moveto_d
                JSR Dot_here

                ; Next dot
                INC particle_index
                DEC particle_count
                BNE spray_loop

                ; Restore brighter global intensity for the rest of the frame
                JSR Intensity_5F
                RTS


;***************************************************************************
; Effect 7: Dissolve
; 16 dots in 4x4 grid, dots drop one by one, then reset
;***************************************************************************
draw_dissolve_effect:
                LDA #50
                STA VIA_t1_cnt_lo
                
                ; Calculate how many dots have dropped
                LDA frame_counter
                LSRA
                LSRA
                ANDA #$1F
                CMPA #16
                BLT dissolve_drops_ok
                LDA #16
dissolve_drops_ok:
                STA drop_count
                
                LDB #16
                STB particle_count
                CLR particle_index
                
dissolve_loop:
                ; Check if this dot has dropped yet
                LDA particle_index
                CMPA drop_count
                BGE dissolve_draw_dot
                BRA dissolve_next
                
dissolve_draw_dot:
                ; Calculate grid position (4x4)
                LDA particle_index
                ANDA #$03
                STA grid_x
                
                LDA particle_index
                LSRA
                LSRA
                STA grid_y
                
                ; Calculate X: grid_x * 6 - 9
                LDA grid_x
                LSLA
                STA temp_x
                LSLA
                ADDA temp_x
                SUBA #9
                STA temp_x
                
                ; Calculate Y: grid_y * 6 - 9
                LDA grid_y
                LSLA
                STA temp_y
                LSLA
                ADDA temp_y
                SUBA #9
                STA temp_y
                
                ; Dim dots that are about to drop
                LDA particle_index
                ADDA #1
                CMPA drop_count
                BEQ dissolve_dim
                JSR Intensity_7F
                BRA dissolve_do_draw
dissolve_dim:
                JSR Intensity_3F
                
dissolve_do_draw:
                LDA temp_y
                LDB temp_x
                JSR Moveto_d
                JSR Dot_here
                
dissolve_next:
                INC particle_index
                DEC particle_count
                BNE dissolve_loop
                
                JSR Intensity_5F
                RTS