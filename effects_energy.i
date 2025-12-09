;***************************************************************************
; ENERGY & WAVE EFFECTS - Waves, Wave Grid, Bright Burst, Fireball, Gas Ball
;***************************************************************************

;***************************************************************************
; Effect 5: Waves - Grid with wave distortion (water surface view)
;***************************************************************************
draw_waves_effect:
                LDA #50
                STA VIA_t1_cnt_lo
                
                LDB #20
                STB particle_count
                CLR particle_index
                
waves_loop:
                ; Calculate grid position (4 cols x 5 rows)
                LDA particle_index
                ANDA #$03
                STA grid_x
                
                LDA particle_index
                LSRA
                LSRA
                STA grid_y
                
                ; Base X position
                LDA grid_x
                LSLA
                STA temp_x
                LSLA
                ADDA temp_x
                LSLA
                SUBA #18
                
                ; Add wave distortion to X
                PSHS A
                LDA grid_x
                ADDA grid_y
                ADDA frame_counter
                JSR calc_sine
                ASRA
                ASRA
                ASRA
                ADDA ,S+
                STA temp_x
                
                ; Base Y position
                LDA grid_y
                LSLA
                LSLA
                LSLA
                SUBA #16
                
                ; Add wave distortion to Y
                PSHS A
                LDA grid_x
                LSLA
                ADDA grid_y
                ADDA frame_counter
                ADDA #32
                JSR calc_sine
                ASRA
                ASRA
                ASRA
                ADDA ,S+
                STA temp_y
                
                ; Calculate intensity
                LDA grid_x
                ADDA grid_y
                ADDA frame_counter
                JSR calc_sine
                TSTA
                BMI waves_check_neg
                CMPA #40
                BLT waves_dim
                JSR Intensity_7F
                BRA waves_draw
waves_check_neg:
                NEGA
                CMPA #40
                BLT waves_dim
                JSR Intensity_7F
                BRA waves_draw
waves_dim:
                JSR Intensity_5F
                
waves_draw:
                LDA temp_y
                LDB temp_x
                JSR Moveto_d
                JSR Dot_here
                
                INC particle_index
                DEC particle_count
                BNE waves_loop
                
                JSR Intensity_5F
                RTS

;***************************************************************************
; Effect: Wave Grid (8x6 grid with wave motion for depth/water effect)
;***************************************************************************
draw_wave_grid:
                LDA #40
                STA VIA_t1_cnt_lo
                
                CLR grid_y
                LDA #6
                STA grid_rows
                
grid_row_loop:
                CLR grid_x
                LDA #8
                STA grid_cols
                
grid_col_loop:
                ; Calculate wave offset
                LDA grid_x
                LSLA
                LSLA
                ADDA grid_y
                LSLA
                LSLA
                ADDA frame_counter
                JSR calc_sine
                STA wave_offset
                
                ; Calculate screen position
                LDA grid_x
                SUBA #4
                LDB #12
                JSR multiply_by_b
                STA temp_x
                
                LDA grid_y
                SUBA #3
                LDB #12
                JSR multiply_by_b
                ADDA wave_offset
                STA temp_y
                
                ; Draw dot
                LDA temp_y
                LDB temp_x
                JSR Moveto_d
                
                ; Vary intensity
                LDA wave_offset
                CMPA #0
                BMI lower_intensity
                JSR Intensity_5F
                BRA draw_grid_dot
lower_intensity:
                JSR Intensity_3F
draw_grid_dot:
                JSR Dot_here
                JSR Intensity_5F
                
                INC grid_x
                DEC grid_cols
                BNE grid_col_loop
                
                INC grid_y
                DEC grid_rows
                BNE grid_row_loop
                
                RTS

;***************************************************************************
; Effect 8: Bright Burst
;***************************************************************************
draw_bright_burst:
                LDA #55
                STA VIA_t1_cnt_lo
                
                JSR Intensity_7F
                CLRA
                CLRB
                JSR Moveto_d
                JSR Dot_here
                
                LDB #8
                STB particle_count
                CLR particle_index
                
bright_loop:
                LDA particle_index
                LSLA
                LSLA
                LSLA
                LSLA
                LSLA
                STA temp_angle
                
                LDA frame_counter
                LSRA
                CMPA #12
                BLT bright_rad_ok
                LDA #12
bright_rad_ok:
                STA temp_radius
                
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
                
                JSR Intensity_7F
                
                LDA temp_y
                LDB temp_x
                JSR Moveto_d
                JSR Dot_here
                
                INC particle_index
                DEC particle_count
                BNE bright_loop
                
                JSR Intensity_5F
                RTS

;***************************************************************************
; Effect: Fireball (tight, within radius ~30, fewer dots)
;***************************************************************************
draw_fireball_effect:
                LDA #45
                STA VIA_t1_cnt_lo

                ;---------------------------
                ; Core: very small bright cluster
                ;---------------------------
                LDB #4
                STB particle_count
                CLR particle_index

fire_core_loop:
                LDA particle_index
                LSLA
                LSLA
                LSLA
                LSLA
                ADDA frame_counter
                ADDA frame_counter
                ADDA frame_counter
                STA temp_angle

                LDA particle_index
                ADDA frame_counter
                JSR calc_sine
                ADDA #128
                LSRA
                LSRA
                LSRA
                ANDA #1
                ADDA #1
                STA wave_offset

                LDA temp_angle
                JSR calc_sine
                ASRA
                ASRA
                LDB wave_offset
                JSR multiply_by_b
                STA temp_x

                LDA temp_angle
                ADDA #64
                JSR calc_cosine
                ASRA
                ASRA
                LDB wave_offset
                JSR multiply_by_b
                STA temp_y

                LDA temp_y
                LDB temp_x
                JSR Moveto_d
                JSR Intensity_7F
                JSR Dot_here
                JSR Intensity_5F

                INC particle_index
                DEC particle_count
                BNE fire_core_loop

                ;---------------------------
                ; Shell: slightly larger flickery halo
                ;---------------------------
                LDB #8
                STB particle_count
                CLR particle_index

fire_shell_loop:
                LDA particle_index
                LSLA
                STA temp_angle
                LSLA
                LSLA
                ADDA temp_angle
                LSLA
                ADDA frame_counter
                ADDA frame_counter
                STA temp_angle

                LDA particle_index
                ADDA frame_counter
                ADDA frame_counter
                JSR calc_sine
                ADDA #128
                LSRA
                LSRA
                LSRA
                ANDA #3
                ADDA #1
                STA wave_offset

                LDA temp_angle
                JSR calc_sine
                ASRA
                ASRA
                LDB wave_offset
                JSR multiply_by_b
                STA temp_x

                LDA temp_angle
                ADDA #64
                JSR calc_cosine
                ASRA
                ASRA
                LDB wave_offset
                JSR multiply_by_b
                STA temp_y

                LDA temp_y
                LDB temp_x
                JSR Moveto_d

                LDA wave_offset
                CMPA #3
                BLT fire_shell_dim
                JSR Intensity_7F
                BRA fire_shell_draw
fire_shell_dim:
                JSR Intensity_3F

fire_shell_draw:
                JSR Dot_here
                JSR Intensity_5F

                INC particle_index
                DEC particle_count
                BNE fire_shell_loop

                RTS

;***************************************************************************
; Effect: Gas Ball (Swirling gaseous ball constrained to radius ~30)
;***************************************************************************
draw_gas_ball_effect:
                LDA #45
                STA VIA_t1_cnt_lo

                ;---------------------------
                ; Core swirl: tight, near center
                ;---------------------------
                LDB #GAS_CORE_DOTS
                STB particle_count
                CLR particle_index

gas_core_loop:
                LDA particle_index
                LSLA
                LSLA
                LSLA
                LSLA
                ADDA frame_counter
                ADDA frame_counter
                ADDA frame_counter
                STA temp_angle

                LDA frame_counter
                ADDA particle_index
                JSR calc_sine
                ADDA #128
                LSRA
                LSRA
                LSRA
                ANDA #1
                ADDA #1
                STA wave_offset

                LDA temp_angle
                JSR calc_sine
                ASRA
                ASRA
                LDB wave_offset
                JSR multiply_by_b
                STA temp_x

                LDA temp_angle
                JSR calc_cosine
                ASRA
                ASRA
                LDB wave_offset
                JSR multiply_by_b
                STA temp_y

                LDA temp_y
                LDB temp_x
                JSR Moveto_d

                LDA frame_counter
                ADDA particle_index
                ANDA #$10
                BEQ gas_core_dim
                JSR Intensity_7F
                BRA gas_core_draw
gas_core_dim:
                JSR Intensity_3F

gas_core_draw:
                JSR Dot_here
                JSR Intensity_5F

                INC particle_index
                DEC particle_count
                BNE gas_core_loop

                ;---------------------------
                ; Shell swirl: larger, still within radius ~30
                ;---------------------------
                LDB #GAS_SHELL_DOTS
                STB particle_count
                CLR particle_index

gas_shell_loop:
                LDA particle_index
                LSLA
                STA temp_angle
                LSLA
                ADDA temp_angle
                LSLA
                ADDA frame_counter
                ADDA frame_counter
                STA temp_angle

                LDA frame_counter
                ADDA particle_index
                ADDA #64
                JSR calc_sine
                ADDA #128
                LSRA
                LSRA
                LSRA
                ANDA #3
                CMPA #2
                BLS gas_rad_ok
                LDA #2
gas_rad_ok:
                ADDA #2
                STA wave_offset

                LDA temp_angle
                JSR calc_sine
                ASRA
                ASRA
                LDB wave_offset
                JSR multiply_by_b
                STA temp_x

                LDA temp_angle
                JSR calc_cosine
                ASRA
                ASRA
                LDB wave_offset
                JSR multiply_by_b
                STA temp_y

                LDA temp_y
                LDB temp_x
                JSR Moveto_d

                LDA frame_counter
                ADDA particle_index
                ANDA #$18
                CMPA #$10
                BNE gas_shell_dim
                JSR Intensity_7F
                BRA gas_shell_draw
gas_shell_dim:
                JSR Intensity_3F

gas_shell_draw:
                JSR Dot_here
                JSR Intensity_5F

                INC particle_index
                DEC particle_count
                BNE gas_shell_loop

                RTS