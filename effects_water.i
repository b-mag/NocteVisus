;***************************************************************************
; WATER TILE EFFECTS - 10x10 grid manipulations for water-like patterns
; All effects keep dots within the tile bounds (or slightly larger where noted)
; Uses absolute positioning (Moveto_d + Dot_here) for efficiency
;***************************************************************************

; Tuning constants for water tile effects
RIPPLE_MAX_DOTS      EQU 100   ; Max dots for ripple pulse
SWIRL_MAX_DOTS       EQU 100   ; Max dots for circular swirl
COMPRESS_MAX_DOTS    EQU 100   ; Max dots for wave compress
FLOW_MAX_DOTS        EQU 100   ; Max dots for diagonal flow
VORTEX_MAX_DOTS      EQU 100   ; Max dots for vortex pull
CROSS_MAX_DOTS       EQU 100   ; Max dots for cross wave

;***************************************************************************
; Water Effect 1: RIPPLE PULSE (updated)
; Middle dot breathes, outer rings move with a radial-like wave
; - Max 100 dots
; - All motion kept in a 10x10 square (X,Y = -5..+4)
;***************************************************************************
draw_water_ripple:
                LDA   #40
                STA   VIA_t1_cnt_lo

                LDB   #RIPPLE_MAX_DOTS
                STB   particle_count
                CLR   particle_index

                CLR   grid_y
                LDA   #10
                STA   grid_rows

ripple_row_loop:
                CLR   grid_x
                LDA   #10
                STA   grid_cols

ripple_col_loop:
                ; Early-out if we've reached the max dot count
                LDA   particle_index
                CMPA  particle_count
                LBHS   ripple_done

                ; local_x = grid_x - 5  (range -5..+4)
                LDA   grid_x
                SUBA  #5
                STA   temp_x

                ; local_y = grid_y - 5
                LDA   grid_y
                SUBA  #5
                STA   temp_y

                ; Compute r ? |local_x| + |local_y|
                ; |local_x| -> temp_angle
                LDA   temp_x
                BMI   ripple_absx_neg
                STA   temp_angle
                BRA   ripple_absx_done
ripple_absx_neg:
                NEGA
                STA   temp_angle
ripple_absx_done:

                ; |local_y| -> temp_radius
                LDA   temp_y
                BMI   ripple_absy_neg
                STA   temp_radius
                BRA   ripple_absy_done
ripple_absy_neg:
                NEGA
                STA   temp_radius
ripple_absy_done:

                ; r = |x| + |y|  (0..10)
                LDA   temp_angle
                ADDA  temp_radius
                STA   wave_offset      ; r

                ; phase = frame_counter*4 - r*2
                LDA   frame_counter
                LSLA
                LSLA                  ; *4
                STA   temp_angle

                LDA   wave_offset
                LSLA                  ; *2
                STA   temp_radius

                LDA   temp_angle
                SUBA  temp_radius      ; phase
                JSR   calc_sine        ; A = sin(phase)
                ASRA
                ASRA
                ASRA                  ; small displacement (~-4..+3)
                STA   wave_offset

                ; new_y = local_y + wave_offset (clamped to -5..+4)
                LDA   temp_y
                ADDA  wave_offset
                CMPA  #4
                BLE   ripple_y_hi_ok
                LDA   #4
ripple_y_hi_ok:
                CMPA  #-5
                BGE   ripple_y_lo_ok
                LDA   #-5
ripple_y_lo_ok:
                STA   temp_y

                ; X remains local_x (already -5..+4)

                ; Draw this dot
                LDA   temp_y
                LDB   temp_x
                JSR   Moveto_d
                JSR   Intensity_5F
                JSR   Dot_here

                INC   particle_index

                INC   grid_x
                DEC   grid_cols
                BNE   ripple_col_loop

                INC   grid_y
                DEC   grid_rows
                BNE   ripple_row_loop

ripple_done:
                RTS

;***************************************************************************
; Water Effect 2: CIRCULAR SWIRL (remixed)
; Spiral-like swirl using up to SWIRL_MAX_DOTS points
; - Dots rotate around center with expanding radius
; - Constrained to radius ~= 10 via limit_radius_10
;***************************************************************************
draw_water_swirl:
                LDA   #40
                STA   VIA_t1_cnt_lo

                LDB   #SWIRL_MAX_DOTS
                STB   particle_count
                CLR   particle_index

swirl_loop:
                LDA   particle_index
                CMPA  particle_count
                BHS   swirl_done

                ; angle = index*6 + frame_counter*5
                LDA   particle_index
                LSLA                      ; *2
                ADDA  particle_index      ; *3
                LSLA                      ; *6
                STA   temp_angle

                LDA   frame_counter
                LSLA                      ; *2
                ADDA  frame_counter       ; *3
                ADDA  frame_counter       ; *4
                ADDA  frame_counter       ; *5
                ADDA  temp_angle
                STA   temp_angle

                ; radius = 2 + (index >> 3), capped at 10
                LDA   particle_index
                LSRA
                LSRA
                LSRA                      ; /8
                ADDA  #2
                CMPA  #10
                BLE   swirl_rad_ok
                LDA   #10
swirl_rad_ok:
                STA   temp_radius

                ; Position in swirl
                LDA   temp_angle
                JSR   calc_sine
                LDB   temp_radius
                JSR   multiply_by_b
                STA   temp_y

                LDA   temp_angle
                ADDA  #64
                JSR   calc_sine
                LDB   temp_radius
                JSR   multiply_by_b
                STA   temp_x

                ; Ensure within radius ~10
                JSR   limit_radius_10

                LDA   temp_y
                LDB   temp_x
                JSR   Moveto_d
                JSR   Intensity_5F
                JSR   Dot_here

                INC   particle_index
                BRA   swirl_loop

swirl_done:
                RTS

;***************************************************************************
; Water Effect 3: WAVE COMPRESS (updated)
; Horizontal compression/expansion toward center
; - Uses COMPRESS_MAX_DOTS
; - Kept roughly inside 20x20 area (X,Y ~ -10..+10)
;***************************************************************************
draw_water_compress:
                LDA   #40
                STA   VIA_t1_cnt_lo

                LDB   #COMPRESS_MAX_DOTS
                STB   particle_count
                CLR   particle_index

                ; Compute amplitude for this frame (0..3)
                LDA   frame_counter
                ANDA  #$1F              ; 0..31
                CMPA  #$10
                BLO   comp_phase_keep

                ; reflect A: A = 0x1F - A (avoid SUBB A)
                STA   temp_speed
                LDA   #$1F
                SUBA  temp_speed
                BRA   comp_phase_done

comp_phase_keep:
                ; A already in 0..15 here

comp_phase_done:
                LSRA
                LSRA                      ; /4 -> 0..3
                STA   wave_offset         ; frame-wide amplitude

                ; direction flag: 0 = compress, non-zero = expand
                LDA   frame_counter
                ANDA  #$10
                STA   temp_phase

                CLR   grid_y
                LDA   #10
                STA   grid_rows

compress_row_loop:
                CLR   grid_x
                LDA   #10
                STA   grid_cols

compress_col_loop:
                ; Stop if we've hit max dots
                LDA   particle_index
                CMPA  particle_count
                LBHS   compress_done

                ; dx = grid_x - 5 (tile-space)
                LDA   grid_x
                SUBA  #5
                STA   temp_x             ; dx in -5..+4

                ; dy = grid_y - 5
                LDA   grid_y
                SUBA  #5
                STA   temp_y             ; dy in -5..+4

                ; Adjust dx toward or away from 0 based on temp_phase
                LDA   temp_x
                BEQ   comp_x_zero        ; center column stays

                LDB   wave_offset
                BEQ   comp_x_zero        ; no movement if amplitude 0

                ; direction: compress or expand
                LDA   temp_phase
                BEQ   comp_do_compress

                ; ----- expand: move away from center -----
                LDA   temp_x
                BMI   comp_expand_neg

                ; positive side expand: dx += amplitude
comp_expand_pos_loop:
                LDA   temp_x
                ADDA  #1
                STA   temp_x
                DECB
                BEQ   comp_x_clamp
                BRA   comp_expand_pos_loop

comp_expand_neg:
                ; negative side expand: dx -= amplitude
comp_expand_neg_loop:
                LDA   temp_x
                SUBA  #1
                STA   temp_x
                DECB
                BEQ   comp_x_clamp
                BRA   comp_expand_neg_loop

comp_do_compress:
                ; compress: move toward 0
                ; reload amplitude
                LDB   wave_offset
                BEQ   comp_x_clamp

                LDA   temp_x
                BMI   comp_compress_neg

                ; positive dx: dx -= amplitude (not below 0)
comp_compress_pos_loop:
                LDA   temp_x
                BEQ   comp_x_clamp
                SUBA  #1
                STA   temp_x
                DECB
                BEQ   comp_x_clamp
                BRA   comp_compress_pos_loop

comp_compress_neg:
                ; negative dx: dx += amplitude (not above 0)
comp_compress_neg_loop:
                LDA   temp_x
                BEQ   comp_x_clamp
                ADDA  #1
                STA   temp_x
                DECB
                BEQ   comp_x_clamp
                BRA   comp_compress_neg_loop

comp_x_zero:
                ; nothing to do

comp_x_clamp:
                ; ensure dx within -5..+4
                LDA   temp_x
                CMPA  #4
                BLE   comp_dx_hi_ok
                LDA   #4
comp_dx_hi_ok:
                CMPA  #-5
                BGE   comp_dx_lo_ok
                LDA   #-5
comp_dx_lo_ok:
                STA   temp_x

                ; map to world X for ~20x20: world_x = dx * 2
                LDA   temp_x
                ASLA
                STA   temp_x

                ; world_y = dy * 2
                LDA   temp_y
                ASLA
                STA   temp_y

                ; clamp Y into approx -10..+10
                LDA   temp_y
                CMPA  #10
                BLE   comp_y_hi_ok
                LDA   #10
comp_y_hi_ok:
                CMPA  #-10
                BGE   comp_y_lo_ok
                LDA   #-10
comp_y_lo_ok:
                STA   temp_y

                ; draw dot
                LDA   temp_y
                LDB   temp_x
                JSR   Moveto_d
                JSR   Intensity_5F
                JSR   Dot_here

                INC   particle_index

                INC   grid_x
                DEC   grid_cols
                BNE   compress_col_loop

                INC   grid_y
                DEC   grid_rows
                BNE   compress_row_loop

compress_done:
                RTS

;***************************************************************************
; Water Effect 4: DIAGONAL FLOW (updated)
; Dots flow diagonally with a traveling wave
; - Max 100 dots
; - Kept in 10x10 square (X,Y = -5..+4)
;***************************************************************************
draw_water_flow:
                LDA   #40
                STA   VIA_t1_cnt_lo

                LDB   #FLOW_MAX_DOTS
                STB   particle_count
                CLR   particle_index

                CLR   grid_y
                LDA   #10
                STA   grid_rows

flow_row_loop:
                CLR   grid_x
                LDA   #10
                STA   grid_cols

flow_col_loop:
                ; stop if we've reached max dots
                LDA   particle_index
                CMPA  particle_count
                LBHS   flow_done

                ; local_x = grid_x - 5
                LDA   grid_x
                SUBA  #5
                STA   temp_x

                ; local_y = grid_y - 5
                LDA   grid_y
                SUBA  #5
                STA   temp_y

                ; phase = (grid_x + grid_y)*4 + frame_counter*3
                LDA   grid_x
                ADDA  grid_y
                STA   temp_angle

                LDA   temp_angle
                LSLA
                LSLA
                STA   temp_angle        ; (gx+gy)*4

                LDA   frame_counter
                LSLA
                ADDA  frame_counter     ; *3
                ADDA  temp_angle
                STA   temp_angle

                JSR   calc_sine
                ASRA
                ASRA
                ASRA                    ; small displacement
                STA   wave_offset

                ; new_x = local_x + wave_offset
                LDA   temp_x
                ADDA  wave_offset
                CMPA  #4
                BLE   flow_x_hi_ok
                LDA   #4
flow_x_hi_ok:
                CMPA  #-5
                BGE   flow_x_lo_ok
                LDA   #-5
flow_x_lo_ok:
                STA   temp_x

                ; new_y = local_y + wave_offset
                LDA   temp_y
                ADDA  wave_offset
                CMPA  #4
                BLE   flow_y_hi_ok
                LDA   #4
flow_y_hi_ok:
                CMPA  #-5
                BGE   flow_y_lo_ok
                LDA   #-5
flow_y_lo_ok:
                STA   temp_y

                ; draw dot
                LDA   temp_y
                LDB   temp_x
                JSR   Moveto_d
                JSR   Intensity_5F
                JSR   Dot_here

                INC   particle_index

                INC   grid_x
                DEC   grid_cols
                BNE   flow_col_loop

                INC   grid_y
                DEC   grid_rows
                BNE   flow_row_loop

flow_done:
                RTS

;***************************************************************************
; Water Effect 5: VORTEX PULL (remixed)
; Dots swirl in rings around the center with radius modulation
; - Max 100 dots
; - All motion forced within radius ~10
;***************************************************************************
draw_water_vortex:
                LDA   #40
                STA   VIA_t1_cnt_lo

                LDB   #VORTEX_MAX_DOTS
                STB   particle_count
                CLR   particle_index

                CLR   grid_y
                LDA   #10
                STA   grid_rows

vortex_row_loop:
                CLR   grid_x
                LDA   #10
                STA   grid_cols

vortex_col_loop:
                ; Stop if reached max dots
                LDA   particle_index
                CMPA  particle_count
                LBHS   vortex_done

                ; local_x = grid_x - 5
                LDA   grid_x
                SUBA  #5
                STA   temp_x

                ; local_y = grid_y - 5
                LDA   grid_y
                SUBA  #5
                STA   temp_y

                ; Compute r ? |local_x| + |local_y|
                ; |local_x| -> temp_angle
                LDA   temp_x
                BMI   vort_absx_neg
                STA   temp_angle
                BRA   vort_absx_done
vort_absx_neg:
                NEGA
                STA   temp_angle
vort_absx_done:

                ; |local_y| -> temp_radius
                LDA   temp_y
                BMI   vort_absy_neg
                STA   temp_radius
                BRA   vort_absy_done
vort_absy_neg:
                NEGA
                STA   temp_radius
vort_absy_done:

                ; r = |x| + |y|
                LDA   temp_angle
                ADDA  temp_radius
                STA   wave_offset      ; r

                ; If r == 0, stay at center
                LDA   wave_offset
                BEQ   vortex_center

                ; radius' = r + ((frame_counter >> 2) & 3), capped at 10
                LDA   frame_counter
                LSRA
                LSRA
                ANDA  #3
                ADDA  wave_offset
                CMPA  #10
                BLE   vort_rad_ok
                LDA   #10
vort_rad_ok:
                STA   temp_radius      ; effective radius

                ; angle = frame_counter*4 + r*8
                LDA   frame_counter
                LSLA
                LSLA                  ; *4
                STA   temp_angle

                LDA   wave_offset
                LSLA
                LSLA
                LSLA                  ; *8
                ADDA  temp_angle
                STA   temp_angle

                ; Compute swirling position from radius and angle
                LDA   temp_angle
                JSR   calc_sine
                LDB   temp_radius
                JSR   multiply_by_b
                STA   temp_y

                LDA   temp_angle
                ADDA  #64
                JSR   calc_sine
                LDB   temp_radius
                JSR   multiply_by_b
                STA   temp_x

                ; keep inside radius ~10
                JSR   limit_radius_10
                BRA   vortex_draw

vortex_center:
                LDA   #0
                STA   temp_x
                STA   temp_y

vortex_draw:
                LDA   temp_y
                LDB   temp_x
                JSR   Moveto_d
                JSR   Intensity_5F
                JSR   Dot_here

                INC   particle_index

                INC   grid_x
                DEC   grid_cols
                BNE   vortex_col_loop

                INC   grid_y
                DEC   grid_rows
                BNE   vortex_row_loop

vortex_done:
                RTS

;***************************************************************************
; Water Effect 6: CROSS WAVE (completely remixed)
; Vertical and horizontal waves intersect; crossings brighten
; - Max CROSS_MAX_DOTS
; - All motion kept in a 10x10 square (X,Y = -5..+4)
;***************************************************************************
draw_water_cross:
                LDA   #40
                STA   VIA_t1_cnt_lo

                LDB   #CROSS_MAX_DOTS
                STB   particle_count
                CLR   particle_index

                CLR   grid_y
                LDA   #10
                STA   grid_rows

cross_row_loop:
                CLR   grid_x
                LDA   #10
                STA   grid_cols

cross_col_loop:
                ; Stop if we've hit max dots
                LDA   particle_index
                CMPA  particle_count
                LBHS   cross_done

                ; local_x = grid_x - 5
                LDA   grid_x
                SUBA  #5
                STA   temp_x

                ; local_y = grid_y - 5
                LDA   grid_y
                SUBA  #5
                STA   temp_y

                ; Horizontal wave: sin_h = sin(grid_x*4 + frame*3)
                LDA   grid_x
                LSLA
                LSLA
                STA   temp_angle        ; gx*4

                LDA   frame_counter
                LSLA
                ADDA  frame_counter     ; *3
                ADDA  temp_angle
                STA   temp_angle

                JSR   calc_sine
                STA   temp_radius       ; sin_h

                ; Vertical wave: sin_v = sin(grid_y*4 - frame*3)
                LDA   grid_y
                LSLA
                LSLA
                STA   temp_phase        ; gy*4

                LDA   frame_counter
                LSLA
                ADDA  frame_counter     ; *3
                NEGA                    ; -frame*3
                ADDA  temp_phase
                STA   temp_phase

                JSR   calc_sine
                STA   wave_offset       ; sin_v

                ; Offsets: small shifts from sines
                ; offset_h = sin_h >> 4  (for Y)
                LDA   temp_radius
                ASRA
                ASRA
                ASRA
                ASRA
                STA   wave_offset       ; offset_h

                ; offset_v = sin_v >> 4  (for X)
                LDA   wave_offset       ; reload sin_v? No: use original in wave_offset
                ; we overwrote wave_offset with offset_h, so we need sin_v from temp_phase
                ; Correct: use temp_phase (sin_v)
                ; (fix step by step)
                ; Replace above two lines:
                ; (They are left here only as reference, real code below)
                ;---------------------------------------------------
                ; Proper vertical offset:
                LDA   temp_phase        ; sin_v
                ASRA
                ASRA
                ASRA
                ASRA
                STA   temp_angle        ; offset_v

                ; new_y = local_y + offset_h
                LDA   temp_y
                ADDA  wave_offset
                CMPA  #4
                BLE   cross_y_hi_ok
                LDA   #4
cross_y_hi_ok:
                CMPA  #-5
                BGE   cross_y_lo_ok
                LDA   #-5
cross_y_lo_ok:
                STA   temp_y

                ; new_x = local_x + offset_v
                LDA   temp_x
                ADDA  temp_angle
                CMPA  #4
                BLE   cross_x_hi_ok
                LDA   #4
cross_x_hi_ok:
                CMPA  #-5
                BGE   cross_x_lo_ok
                LDA   #-5
cross_x_lo_ok:
                STA   temp_x

                ; Intensity: bright where waves' signs match, dim where they oppose
                LDA   temp_radius       ; sin_h
                EORA  temp_phase        ; xor with sin_v
                BMI   cross_int_low     ; different sign -> negative
                JSR   Intensity_5F
                BRA   cross_int_done
cross_int_low:
                JSR   Intensity_3F
cross_int_done:

                ; Draw dot
                LDA   temp_y
                LDB   temp_x
                JSR   Moveto_d
                JSR   Dot_here

                INC   particle_index

                INC   grid_x
                DEC   grid_cols
                BNE   cross_col_loop

                INC   grid_y
                DEC   grid_rows
                BNE   cross_row_loop

cross_done:
                RTS
