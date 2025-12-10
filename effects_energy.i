;***************************************************************************
; ENERGY & WAVE EFFECTS - Waves, Wave Grid, Bright Burst, Fireball, Gas Ball
;***************************************************************************
; Grid / energy tuning
WAVE_GRID_MAX_DOTS   EQU 48     ; up to 8x6 grid dots, adjustable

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
; Effect: Wave Grid (updated)
;  - 8x6 grid with wave motion
;  - Constrained to 20x20 area (X,Y each in -10..+10)
;  - Uses WAVE_GRID_MAX_DOTS as maximum dot count
;***************************************************************************
draw_wave_grid:
                LDA   #40
                STA   VIA_t1_cnt_lo

                ; maximum number of dots that can be drawn this frame
                LDB   #WAVE_GRID_MAX_DOTS
                STB   particle_count
                CLR   particle_index

                CLR   grid_y
                LDA   #6
                STA   grid_rows

grid_row_loop:
                CLR   grid_x
                LDA   #8
                STA   grid_cols

grid_col_loop:
                ; stop early if we've reached the max dot count
                LDA   particle_index
                CMPA  particle_count
                LBHS   wave_grid_done

                ; --------------------------------------------------
                ; Compute wave offset based on grid position + frame
                ; --------------------------------------------------
                ; temp_angle = grid_x*8
                LDA   grid_x
                LSLA
                LSLA
                LSLA
                STA   temp_angle

                ; temp_angle += grid_y*4
                LDA   grid_y
                LSLA
                LSLA
                ADDA  temp_angle
                STA   temp_angle

                ; temp_angle += frame_counter*2
                LDA   frame_counter
                LSLA
                ADDA  temp_angle
                STA   temp_angle

                ; wave_offset = sin(temp_angle) / 4  (about -2..+2)
                LDA   temp_angle
                JSR   calc_sine
                LSRA
                LSRA
                STA   wave_offset

                ; --------------------------------------------------
                ; Base X position: map grid_x (0..7) into about -10..+10
                ;   n = grid_x - 3  -> -3..4
                ;   x = n * 3       -> -9..12
                ; --------------------------------------------------
                LDA   grid_x
                SUBA  #3
                STA   temp_x            ; n
                LDA   temp_x
                ASLA                    ; 2n
                ADDA  temp_x            ; 3n
                ; clamp to -10..+10
                CMPA  #10
                BLE   wg_x_hi_ok
                LDA   #10
wg_x_hi_ok:
                CMPA  #-10
                BGE   wg_x_lo_ok
                LDA   #-10
wg_x_lo_ok:
                STA   temp_x

                ; --------------------------------------------------
                ; Base Y position: map grid_y (0..5) into about -10..+10
                ;   n = grid_y - 2  -> -2..3
                ;   y = n * 4       -> -8..12
                ; then add wave_offset
                ; --------------------------------------------------
                LDA   grid_y
                SUBA  #2
                STA   temp_y            ; n
                LDA   temp_y
                ASLA
                ASLA                    ; *4
                ADDA  wave_offset
                ; clamp to -10..+10
                CMPA  #10
                BLE   wg_y_hi_ok
                LDA   #10
wg_y_hi_ok:
                CMPA  #-10
                BGE   wg_y_lo_ok
                LDA   #-10
wg_y_lo_ok:
                STA   temp_y

                ; --------------------------------------------------
                ; Intensity varies with wave offset
                ; --------------------------------------------------
                LDA   wave_offset
                BMI   wg_low_intensity
                JSR   Intensity_5F
                BRA   wg_intensity_done
wg_low_intensity:
                JSR   Intensity_3F
wg_intensity_done:

                ; Draw this grid dot
                LDA   temp_y
                LDB   temp_x
                JSR   Moveto_d
                JSR   Dot_here

                ; count this dot toward our max
                INC   particle_index

                INC   grid_x
                DEC   grid_cols
                BNE   grid_col_loop

                INC   grid_y
                DEC   grid_rows
                BNE   grid_row_loop

wave_grid_done:
                ; restore default brighter intensity
                JSR   Intensity_5F
                RTS



;***************************************************************************
; Effect 8: Bright Burst (remixed)
;  - Radial burst of energy
;  - Short cycle using frame_counter & $0F
;***************************************************************************
draw_bright_burst:
                LDA   #55
                STA   VIA_t1_cnt_lo

                ; very bright for this effect
                JSR   Intensity_7F

                LDB   #16                 ; 16 burst rays
                STB   particle_count
                CLR   particle_index

                ; base radius from frame_counter (0..15 -> 2..10)
                LDA   frame_counter
                ANDA  #$0F
                ADDA  #2
                CMPA  #10
                BLE   bright_rad_ok
                LDA   #10
bright_rad_ok:
                STA   temp_radius

bright_loop:
                ; angle = particle_index*16 + frame_counter*4
                LDA   particle_index
                LSLA
                LSLA
                LSLA
                LSLA                      ; *16
                STA   temp_angle

                LDA   frame_counter
                LSLA
                LSLA                      ; *4
                ADDA  temp_angle
                STA   temp_angle

                ; Y = sin(angle) * radius
                LDA   temp_angle
                JSR   calc_sine
                LDB   temp_radius
                JSR   multiply_by_b
                STA   temp_y

                ; X = cos(angle) * radius
                LDA   temp_angle
                ADDA  #64
                JSR   calc_sine
                LDB   temp_radius
                JSR   multiply_by_b
                STA   temp_x

                ; Outer bright dot
                LDA   temp_y
                LDB   temp_x
                JSR   Moveto_d
                JSR   Dot_here

                ; Inner secondary dot at half distance for extra glow
                LDA   temp_y
                ASRA
                LDB   temp_x
                ASRB
                JSR   Moveto_d
                JSR   Dot_here

                INC   particle_index
                DEC   particle_count
                BNE   bright_loop

                ; restore normal intensity
                JSR   Intensity_5F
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
; Effect 12: Gas Ball (remixed)
;  - Dense, swirling gas confined to a small circular region
;  - Uses GAS_CORE_DOTS and GAS_SHELL_DOTS from main.asm
;***************************************************************************
draw_gas_ball_effect:
                LDA   #45
                STA   VIA_t1_cnt_lo

                ;=========================
                ; Core swirl (tight center)
                ;=========================
                LDB   #GAS_CORE_DOTS
                STB   particle_count
                CLR   particle_index

gas_core_loop:
                ; angle = particle_index*16 + frame_counter*3
                LDA   particle_index
                LSLA
                LSLA
                LSLA
                LSLA                      ; *16
                STA   temp_angle

                LDA   frame_counter
                LSLA                      ; *2
                ADDA  frame_counter       ; +1 -> *3
                ADDA  temp_angle
                STA   temp_angle

                ; radius = 2 + (particle_index & 3)   -> 2..5
                LDA   particle_index
                ANDA  #3
                ADDA  #2
                STA   temp_radius

                ; Y = sin(angle) * radius
                LDA   temp_angle
                JSR   calc_sine
                LDB   temp_radius
                JSR   multiply_by_b
                STA   temp_y

                ; X = cos(angle) * radius
                LDA   temp_angle
                ADDA  #64
                JSR   calc_sine
                LDB   temp_radius
                JSR   multiply_by_b
                STA   temp_x

                ; Keep core within radius 10 (it will naturally be small)
                JSR   limit_radius_10

                JSR   Intensity_5F
                LDA   temp_y
                LDB   temp_x
                JSR   Moveto_d
                JSR   Dot_here

                INC   particle_index
                DEC   particle_count
                BNE   gas_core_loop

                ;=========================
                ; Outer shell swirl
                ;=========================
                LDB   #GAS_SHELL_DOTS
                STB   particle_count
                CLR   particle_index

gas_shell_loop:
                ; angle = particle_index*12 + frame_counter*2
                LDA   particle_index
                LSLA
                LSLA
                LSLA                      ; *8
                STA   temp_angle

                LDA   particle_index
                LSLA
                LSLA                      ; *4
                ADDA  temp_angle          ; *12
                STA   temp_angle

                LDA   frame_counter
                LSLA                      ; *2
                ADDA  temp_angle
                STA   temp_angle

                ; radius = 5 + (particle_index & 3) + small breathing term
                LDA   particle_index
                ANDA  #3
                ADDA  #5
                STA   temp_radius

                ; breathing: (frame_counter >> 3) & 1
                LDA   frame_counter
                LSRA
                LSRA
                LSRA
                ANDA  #1
                ADDA  temp_radius
                STA   temp_radius

                ; Y = sin(angle) * radius
                LDA   temp_angle
                JSR   calc_sine
                LDB   temp_radius
                JSR   multiply_by_b
                STA   temp_y

                ; X = cos(angle) * radius
                LDA   temp_angle
                ADDA  #64
                JSR   calc_sine
                LDB   temp_radius
                JSR   multiply_by_b
                STA   temp_x

                ; Add tiny jitter using frame_counter xor index
                LDA   frame_counter
                EORA  particle_index
                ANDA  #3                  ; 0..3
                SUBA  #1                  ; -1..2
                ADDA  temp_y
                STA   temp_y

                LDA   frame_counter
                EORA  particle_index
                LSRA
                ANDA  #3
                SUBA  #1                  ; -1..2
                ADDA  temp_x
                STA   temp_x

                ; Confine to radius 10
                JSR   limit_radius_10

                ; Slightly dimmer shell
                JSR   Intensity_3F
                LDA   temp_y
                LDB   temp_x
                JSR   Moveto_d
                JSR   Dot_here

                INC   particle_index
                DEC   particle_count
                BNE   gas_shell_loop

                ; restore normal intensity
                JSR   Intensity_5F
                RTS
