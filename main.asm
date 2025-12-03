;***************************************************************************
; Vectrex Particle Effects Demo
; Cycle through effects with Button 1
;***************************************************************************

;***************************************************************************
; DEFINE SECTION
;***************************************************************************
 INCLUDE "VECTREX.I"


               BSS
               ORG $C880
current_mode       DS 1
frame_counter      DS 1
particle_count     DS 1
particle_index     DS 1
temp_angle         DS 1
temp_x             DS 1
temp_y             DS 1
wave_offset        DS 1
grid_x             DS 1
grid_y             DS 1
grid_rows          DS 1
grid_cols          DS 1
last_button_state   DS 1

; Math constants
PI_SCALED       EQU 157    ; pi * 50 for fixed point math
TWO_PI_SCALED   EQU 314    ; 2*pi * 50

; Gas Ball dot density controls (bump these up or down to change dots)
;To change dot density, just tweak GAS_CORE_DOTS and GAS_SHELL_DOTS.
;e.g. try GAS_CORE_DOTS EQU 6 / GAS_SHELL_DOTS EQU 14 for denser,
;or 3 / 8 for sparser.
GAS_CORE_DOTS   EQU 10    ; inner swirl dots
GAS_SHELL_DOTS  EQU 20  ; outer swirl dots

; Effect modes
MODE_ORB        EQU 0
MODE_ATOM       EQU 1
MODE_WAVES      EQU 2
MODE_FIREBALL       EQU 3
MODE_GASBALL    EQU 4
MAX_MODE        EQU MODE_GASBALL
;***************************************************************************
; HEADER SECTION
;***************************************************************************
                CODE
                ORG 0
                DB "g GCE 2024", $80
                DW music1
                DB $F8, $50, $20, -$50
                DB "PARTICLE EFFECTS",$80
                DB 0

;***************************************************************************
; CODE SECTION
;***************************************************************************
main:
                ; Initialize
                LDA #MODE_ORB
                STA current_mode
                CLR frame_counter
                CLR last_button_state
                
main_loop:
                JSR Wait_Recal
                JSR Intensity_5F
                
                ; Check for button press to change mode
                JSR Read_Btns
                ; A register contains button transitions
                ANDA #$01               ; Check button 1 of joypad 1
                BEQ check_mode          ; No button press, continue
                
                ; Button was pressed, increment mode
                LDA current_mode
                INCA
                CMPA #MAX_MODE+1
                BNE store_mode
                CLRA
store_mode:
                STA current_mode
                
check_mode:
                ; Draw based on current mode
                LDA current_mode
                BEQ draw_orb
                CMPA #MODE_ATOM
                BEQ draw_atom
                CMPA #MODE_WAVES
                BEQ draw_waves
                CMPA #MODE_FIREBALL
                BEQ draw_fireball
                CMPA #MODE_GASBALL
                BEQ draw_gas_ball

                
draw_orb:
                JSR draw_spinning_orb
                BRA frame_end
                
draw_atom:
                JSR draw_atom_effect
                BRA frame_end
                
draw_waves:
                JSR draw_wave_grid
                BRA frame_end

draw_fireball:
                JSR draw_fireball_effect
                BRA frame_end

draw_gas_ball:
                JSR draw_gas_ball_effect
                BRA frame_end
                
frame_end:
                ; Increment frame counter
                INC frame_counter
                
                BRA main_loop



;***************************************************************************
; Effect 1: Spinning Orb
; Multiple particles rotating around center in 3D-ish pattern
;***************************************************************************
draw_spinning_orb:
                LDA #50
                STA VIA_t1_cnt_lo
                
                ; Draw 16 particles in spinning pattern
                LDB #16
                STB particle_count
                CLR particle_index
                
orb_loop:
                ; Calculate angle based on particle index and frame
                LDA particle_index
                LSLA
                LSLA
                LSLA                    ; * 8
                ADDA frame_counter
                STA temp_angle
                
                ; Calculate X position (radius varies with time)
                LDA frame_counter
                LSRA
                ADDA temp_angle
                JSR calc_sine
                STA temp_x
                
                ; Calculate Y position
                LDA temp_angle
                ADDA #64                ; 90 degree offset
                JSR calc_cosine
                STA temp_y
                
                ; Move to position and draw dot
                LDA temp_y
                LDB temp_x
                JSR Moveto_d
                JSR Dot_here
                
                INC particle_index
                DEC particle_count
                BNE orb_loop
                
                RTS

;***************************************************************************
; Effect 2: Atom
; Nucleus with electrons orbiting in multiple planes
;***************************************************************************
draw_atom_effect:
                LDA #60
                STA VIA_t1_cnt_lo
                
                ; Draw nucleus (center dot, brighter)
                CLRA
                CLRB
                JSR Moveto_d
                JSR Intensity_7F
                JSR Dot_here
                JSR Intensity_5F
                
                ; Draw first electron ring (horizontal)
                LDA frame_counter
                STA temp_angle
                JSR calc_sine
                LDB #50
                JSR multiply_by_b       ; Scale by 50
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
                
                ; Draw second electron ring (vertical-ish plane)
                LDA frame_counter
                LSLA
                ADDA #85                ; Phase offset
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
                
                ; Draw third electron ring (different plane)
                LDA frame_counter
                NEGA
                LSRA
                ADDA #42                ; Different phase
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

;***************************************************************************
; Effect 3: Wave Grid
; 8x6 grid of dots with wave motion for depth/water effect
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
                ; wave = sin(x + y + time)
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
                ; X = (grid_x - 4) * 12
                LDA grid_x
                SUBA #4
                LDB #12
                JSR multiply_by_b
                STA temp_x
                
                ; Y = (grid_y - 3) * 12 + wave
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
                
                ; Vary intensity based on wave height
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
; Effect: Fireball (tight, within radius ~30, fewer dots)
;***************************************************************************
draw_fireball_effect:
                LDA #45
                STA VIA_t1_cnt_lo      ; frame duration for this effect

                ;---------------------------
                ; Core: very small bright cluster
                ;---------------------------
                LDB #4                 ; 4 core particles
                STB particle_count
                CLR particle_index

fire_core_loop:
                ; angle = particle_index * 16 + frame_counter * 3
                LDA particle_index
                LSLA                    ; *2
                LSLA                    ; *4
                LSLA                    ; *8
                LSLA                    ; *16
                ADDA frame_counter
                ADDA frame_counter
                ADDA frame_counter
                STA temp_angle

                ; radius_scale (1..2) with a tiny bit of jitter
                LDA particle_index
                ADDA frame_counter
                JSR calc_sine           ; -127..127
                ADDA #128               ; 0..255
                LSRA
                LSRA
                LSRA                    ; 0..31
                ANDA #1                 ; 0..1
                ADDA #1                 ; 1..2
                STA wave_offset         ; radius scale

                ; X = (sin(angle) >>2) * radius /4  => within ~±30
                LDA temp_angle
                JSR calc_sine           ; -127..127
                ASRA                    ; /2
                ASRA                    ; /4  (~±31)
                LDB wave_offset
                JSR multiply_by_b       ; (A * B) /4
                STA temp_x

                ; Y = (cos(angle+phase) >>2) * radius /4
                LDA temp_angle
                ADDA #64                ; phase shift for asymmetry
                JSR calc_cosine
                ASRA
                ASRA                    ; shrink to ~±31
                LDB wave_offset
                JSR multiply_by_b
                STA temp_y

                ; Move and draw bright core dot
                LDA temp_y
                LDB temp_x
                JSR Moveto_d
                JSR Intensity_7F
                JSR Dot_here
                JSR Intensity_5F        ; restore default

                INC particle_index
                DEC particle_count
                BNE fire_core_loop

                ;---------------------------
                ; Shell: slightly larger flickery halo
                ;---------------------------
                LDB #8                  ; 8 shell particles
                STB particle_count
                CLR particle_index

fire_shell_loop:
                ; angle = particle_index * 20 + frame_counter * 2
                LDA particle_index
                LSLA                    ; *2
                STA temp_angle          ; temp_angle = 2*i
                LSLA                    ; *4
                LSLA                    ; *8
                ADDA temp_angle         ; *10
                LSLA                    ; *20
                ADDA frame_counter
                ADDA frame_counter
                STA temp_angle

                ; radius_scale (1..4) with more jitter
                LDA particle_index
                ADDA frame_counter
                ADDA frame_counter
                JSR calc_sine           ; -127..127
                ADDA #128               ; 0..255
                LSRA
                LSRA
                LSRA                    ; 0..31
                ANDA #3                 ; 0..3
                ADDA #1                 ; 1..4
                STA wave_offset

                ; X = (sin(angle) >>2) * radius /4
                LDA temp_angle
                JSR calc_sine
                ASRA
                ASRA                    ; ~±31
                LDB wave_offset
                JSR multiply_by_b
                STA temp_x

                ; Y = (cos(angle+phase) >>2) * radius /4
                LDA temp_angle
                ADDA #64
                JSR calc_cosine
                ASRA
                ASRA
                LDB wave_offset
                JSR multiply_by_b
                STA temp_y

                ; Move and draw with flickering intensity
                LDA temp_y
                LDB temp_x
                JSR Moveto_d

                LDA wave_offset
                CMPA #3
                BLT fire_shell_dim
                JSR Intensity_7F        ; "hotter" bits
                BRA fire_shell_draw
fire_shell_dim:
                JSR Intensity_3F        ; dimmer sparks

fire_shell_draw:
                JSR Dot_here
                JSR Intensity_5F

                INC particle_index
                DEC particle_count
                BNE fire_shell_loop

                RTS

;***************************************************************************
; Effect: Gas Ball
; Swirling gaseous ball constrained to radius ~30
;***************************************************************************
draw_gas_ball_effect:
                LDA #45
                STA VIA_t1_cnt_lo      ; frame duration for this effect

                ;---------------------------
                ; Core swirl: tight, near center
                ;---------------------------
                LDB #GAS_CORE_DOTS
                STB particle_count
                CLR particle_index

gas_core_loop:
                ; angle = particle_index * 16 + frame_counter * 3
                LDA particle_index
                LSLA                    ; *2
                LSLA                    ; *4
                LSLA                    ; *8
                LSLA                    ; *16
                ADDA frame_counter
                ADDA frame_counter
                ADDA frame_counter
                STA temp_angle

                ; radius_scale ~ 1..2 with a tiny jitter
                LDA frame_counter
                ADDA particle_index
                JSR calc_sine           ; -127..127
                ADDA #128               ; 0..255
                LSRA
                LSRA
                LSRA                    ; 0..31
                ANDA #1                 ; 0..1
                ADDA #1                 ; 1..2
                STA wave_offset         ; radius scale

                ; X = (sin(angle) >> 2) * radius / 4 => inside ~±30
                LDA temp_angle
                JSR calc_sine           ; -127..127
                ASRA                    ; /2
                ASRA                    ; /4  (~±31)
                LDB wave_offset
                JSR multiply_by_b       ; (A * B) /4
                STA temp_x

                ; Y = (cos(angle) >> 2) * radius /4
                LDA temp_angle
                JSR calc_cosine
                ASRA
                ASRA
                LDB wave_offset
                JSR multiply_by_b
                STA temp_y

                ; Move and draw with soft flicker
                LDA temp_y
                LDB temp_x
                JSR Moveto_d

                ; Simple flicker based on index+time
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
                JSR Intensity_5F        ; restore default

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
                ; angle = particle_index * 12 + frame_counter * 2
                LDA particle_index
                LSLA                    ; *2
                STA temp_angle          ; temp_angle = 2*i
                LSLA                    ; *4
                ADDA temp_angle         ; *6
                LSLA                    ; *12
                ADDA frame_counter
                ADDA frame_counter
                STA temp_angle

                ; radius_scale ~ 2..4 with a bit more jitter
                LDA frame_counter
                ADDA particle_index
                ADDA #64                ; phase shift so core & shell don't sync
                JSR calc_sine           ; -127..127
                ADDA #128               ; 0..255
                LSRA
                LSRA
                LSRA                    ; 0..31
                ANDA #3                 ; 0..3
                CMPA #2                 ; clamp so result is 0..2
                BLS gas_rad_ok
                LDA #2
gas_rad_ok:
                ADDA #2                 ; 2..4
                STA wave_offset

                ; X = (sin(angle) >> 2) * radius /4
                LDA temp_angle
                JSR calc_sine
                ASRA
                ASRA
                LDB wave_offset
                JSR multiply_by_b
                STA temp_x

                ; Y = (cos(angle) >> 2) * radius /4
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

                ; Outer layer flicker: mostly dim, some hot specks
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


;***************************************************************************
; Math helpers
;***************************************************************************

; Simple sine approximation (input in A, output in A)
; Input: angle (0-255)
; Output: sine value (-127 to 127)
calc_sine:
                PSHS A                  ; Save original angle
                TFR A,B                 ; Copy angle to B
                ANDB #$3F               ; Mod 64 (quarter circle)
                
                ; Check quadrant using original angle in A
                CMPA #64
                BLT sine_q1
                CMPA #128
                BLT sine_q2
                CMPA #192
                BLT sine_q3
                
                ; Quadrant 4 (negative, decreasing)
                LDB #64
                SUBB 0,S                ; 64 - (angle & 63)
                ANDB #$3F
                JSR sine_table_lookup
                NEGA
                BRA sine_done
                
sine_q3:
                ; Quadrant 3 (negative, increasing)
                SUBB #64
                JSR sine_table_lookup
                NEGA
                BRA sine_done
                
sine_q2:
                ; Quadrant 2 (positive, decreasing)
                LDB #64
                SUBB 0,S
                ANDB #$3F
                JSR sine_table_lookup
                BRA sine_done
                
sine_q1:
                ; Quadrant 1 (positive, increasing)
                JSR sine_table_lookup
                
sine_done:
                PULS B                  ; Clean up stack (discard saved angle)
                RTS

; Look up sine value from simplified table
sine_table_lookup:
                CMPB #32
                BLT sine_first_half
                ; Second half of quarter circle (decreasing)
                LDA #64
                SUBA #0
                SUBB #0
sine_first_half:
                ; Simple linear approximation: value = B * 2
                TFR B,A
                LSLA                    ; * 2
                RTS

; Cosine = sine(angle + 90 degrees)
calc_cosine:
                ADDA #64
                JSR calc_sine
                RTS

; A = value (signed), B = scale (0..127)
; Returns A ? (A * B) / 4
; Destroys: B, condition codes

multiply_by_b:
                TSTA
                BEQ mult_zero           ; 0 * anything = 0
                TSTB
                BEQ mult_zero           ; anything * 0 = 0

                PSHS A                  ; save original value
                CLRA                    ; accumulator = 0

mult_loop:
                ADDA ,S                 ; add original value
                DECB
                BNE mult_loop

                ASRA                    ; divide by 4
                ASRA
                PULS B                  ; discard saved value into B
                RTS

mult_zero:
                CLRA
                RTS
 

;***************************************************************************
; DATA SECTION
;***************************************************************************


;***************************************************************************
                END main
;***************************************************************************