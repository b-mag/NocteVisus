;***************************************************************************
; ORBITAL & ROTATING EFFECTS - Crumble, Breathe, Orbit, Atom, Spinning Orb
;***************************************************************************

; Effect 2: Crumble
;***************************************************************************
draw_crumble_effect:
                LDA #45
                STA VIA_t1_cnt_lo
                
                LDB #20
                STB particle_count
                CLR particle_index
                
crumble_loop:
                LDA particle_index
                LSLA
                LSLA
                LSLA
                ADDA particle_index
                STA temp_angle
                
                LDA temp_angle
                JSR calc_sine
                LDB #10
                JSR multiply_by_b
                STA temp_x
                
                LDA temp_angle
                JSR calc_cosine
                LDB #10
                JSR multiply_by_b
                
                PSHS A
                LDA frame_counter
                LSRA
                SUBA particle_index
                ANDA #$1F
                CMPA #20
                BLT crumble_fall_ok
                LDA #20
crumble_fall_ok:
                NEGA
                ADDA ,S+
                STA temp_y
                
                LDA frame_counter
                SUBA particle_index
                ANDA #$1F
                CMPA #10
                BLT crumble_bright
                CMPA #18
                BLT crumble_dim
                JSR Intensity_3F
                JSR Intensity_3F
                BRA crumble_draw
crumble_dim:
                JSR Intensity_3F
                BRA crumble_draw
crumble_bright:
                JSR Intensity_7F
                
crumble_draw:
                LDA temp_y
                LDB temp_x
                JSR Moveto_d
                JSR Dot_here
                
                INC particle_index
                DEC particle_count
                BNE crumble_loop
                
                JSR Intensity_5F
                RTS

;***************************************************************************
; Effect 3: Breathe
;***************************************************************************
draw_breathe_effect:
                LDA #50
                STA VIA_t1_cnt_lo
                
                LDB #10
                STB particle_count
                CLR particle_index
                
breathe_loop:
                LDA particle_index
                LSLA
                LSLA
                LSLA
                LSLA
                ADDA particle_index
                STA temp_angle
                
                LDA frame_counter
                ADDA particle_index
                ADDA particle_index
                ADDA particle_index
                ANDA #$3F
                STA temp_phase
                
                LDA particle_index
                CMPA #8
                BLT breathe_tight
                
                LDA temp_phase
                CMPA #32
                BLT breathe_loose_exp
                SUBA #32
                NEGA
                ADDA #31
breathe_loose_exp:
                LSRA
                LSRA
                CMPA #8
                BLT breathe_rad_set
                LDA #8
                BRA breathe_rad_set
                
breathe_tight:
                LDA temp_phase
                CMPA #32
                BLT breathe_tight_exp
                SUBA #32
                NEGA
                ADDA #31
breathe_tight_exp:
                LSRA
                LSRA
                LSRA
                CMPA #5
                BLT breathe_rad_set
                LDA #5
                
breathe_rad_set:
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
                
                LDA temp_radius
                CMPA #3
                BLT breathe_dim
                JSR Intensity_7F
                BRA breathe_draw
breathe_dim:
                JSR Intensity_5F
                
breathe_draw:
                LDA temp_y
                LDB temp_x
                JSR Moveto_d
                JSR Dot_here
                
                INC particle_index
                DEC particle_count
                BNE breathe_loop
                
                JSR Intensity_5F
                RTS

;***************************************************************************
; Effect 6: Orbit
;***************************************************************************
draw_orbit_effect:
                LDA #50
                STA VIA_t1_cnt_lo
                
                LDB #12
                STB particle_count
                CLR particle_index
                
orbit_loop:
                LDA particle_index
                ANDA #$03
                STA temp_speed
                
                LDA particle_index
                LSLA
                LSLA
                LSLA
                LSLA
                
                LDB temp_speed
                CMPB #2
                BLT orbit_forward
                
                LDB frame_counter
                NEGB
                LSLB
                PSHS  B
                ADDA  ,S+
                BRA orbit_calc_pos
                
orbit_forward:
                LDB frame_counter
                ADDB temp_speed
                PSHS  B
                ADDA  ,S+
                
orbit_calc_pos:
                STA temp_angle
                
                LDA temp_angle
                JSR calc_sine
                LDB #15
                JSR multiply_by_b
                STA temp_x
                
                LDA temp_angle
                JSR calc_cosine
                LDB #15
                JSR multiply_by_b
                STA temp_y
                
                LDA particle_index
                ANDA #$03
                CMPA #$01
                BEQ orbit_bright
                JSR Intensity_5F
                BRA orbit_draw
orbit_bright:
                JSR Intensity_7F
                
orbit_draw:
                LDA temp_y
                LDB temp_x
                JSR Moveto_d
                JSR Dot_here
                
                INC particle_index
                DEC particle_count
                BNE orbit_loop
                
                JSR Intensity_5F
                RTS

;***************************************************************************
; Effect: Spinning Orb
;***************************************************************************
draw_spinning_orb:
                LDA #50
                STA VIA_t1_cnt_lo
                
                LDB #16
                STB particle_count
                CLR particle_index
                
orb_loop:
                LDA particle_index
                LSLA
                LSLA
                LSLA
                ADDA frame_counter
                STA temp_angle
                
                LDA frame_counter
                LSRA
                ADDA temp_angle
                JSR calc_sine
                STA temp_x
                
                LDA temp_angle
                ADDA #64
                JSR calc_cosine
                STA temp_y
                
                LDA temp_y
                LDB temp_x
                JSR Moveto_d
                JSR Dot_here
                
                INC particle_index
                DEC particle_count
                BNE orb_loop
                
                RTS

;***************************************************************************
; Effect: Atom
;***************************************************************************
draw_atom_effect:
                LDA #60
                STA VIA_t1_cnt_lo
                
                ; Draw nucleus
                CLRA
                CLRB
                JSR Moveto_d
                JSR Intensity_7F
                JSR Dot_here
                JSR Intensity_5F
                
                ; First electron ring
                LDA frame_counter
                STA temp_angle
                JSR calc_sine
                LDB #50
                JSR multiply_by_b
                STA temp_x
                
                LDA temp_angle
                ADDA #64
                JSR calc_sine
                LDB #50
                JSR multiply_by_b
                STA temp_y
                
                LDA temp_y
                LDB temp_x
                JSR Moveto_d
                JSR Dot_here
                
                ; Second electron ring
                LDA frame_counter
                LSLA
                ADDA #85
                STA temp_angle
                
                JSR calc_sine
                LDB #40
                JSR multiply_by_b
                STA temp_x
                
                LDA temp_angle
                ADDA #64
                JSR calc_sine
                LDB #30
                JSR multiply_by_b
                STA temp_y
                
                LDA temp_y
                LDB temp_x
                JSR Moveto_d
                JSR Dot_here
                
                ; Third electron ring
                LDA frame_counter
                NEGA
                LSRA
                ADDA #42
                STA temp_angle
                
                JSR calc_sine
                LDB #35
                JSR multiply_by_b
                STA temp_x
                
                LDA temp_angle
                ADDA #64
                JSR calc_sine
                LDB #45
                JSR multiply_by_b
                STA temp_y
                
                LDA temp_y
                LDB temp_x
                JSR Moveto_d
                JSR Dot_here
                
                RTS