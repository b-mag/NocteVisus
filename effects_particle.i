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
;***************************************************************************
draw_spray_effect:
                LDA #50
                STA VIA_t1_cnt_lo
                
                LDA frame_counter
                LSLA
                STA spray_direction
                
                LDB #8
                STB particle_count
                CLR particle_index
                
spray_loop:
                LDA particle_index
                ADDA frame_counter
                ANDA #$0F
                STA temp_radius
                
                LDA spray_direction
                ADDA particle_index
                ADDA particle_index
                ADDA particle_index
                SUBA #12
                STA temp_angle
                
                LDA temp_angle
                JSR calc_sine
                LDB temp_radius
                JSR multiply_by_b
                STA temp_x
                
                LDA temp_angle
                JSR calc_cosine
                LDB temp_radius
                JSR multiply_by_b
                STA temp_y
                
                LDA temp_radius
                CMPA #8
                BLT spray_bright
                JSR Intensity_3F
                BRA spray_draw
spray_bright:
                JSR Intensity_7F
                
spray_draw:
                LDA temp_y
                LDB temp_x
                JSR Moveto_d
                JSR Dot_here
                
                INC particle_index
                DEC particle_count
                BNE spray_loop
                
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