;***************************************************************************
; ORBITAL & ROTATING EFFECTS - Crumble, Breathe, Orbit, Atom, Spinning Orb
; Updated to:
;  - Constrain certain effects to 20x20 or radius-10 regions
;  - Add max-dot controls where requested
;***************************************************************************

;---------------------------------------------------------------------------
; Tuning constants
;---------------------------------------------------------------------------
CRUMBLE_MAX_DOTS   EQU 64      ; Max dots used by crumble ring
BREATHE_MAX_DOTS   EQU 48      ; Dots around breathe circle
ORBIT_MAX_DOTS     EQU 100     ; Max dots for orbit effect
ATOM_NUCLEUS_DOTS  EQU 12      ; Dots in atom nucleus
ATOM_ELECTRON_DOTS EQU 12      ; Electron dots
ATOM_TOTAL_DOTS    EQU ATOM_NUCLEUS_DOTS+ATOM_ELECTRON_DOTS

;---------------------------------------------------------------------------
; Local helper: limit (temp_x,temp_y) so radius ~= sqrt(x^2+y^2) <= 10
; Uses: temp_speed, temp_phase, temp_radius, temp_angle as scratch
; Result back in temp_x,temp_y
;---------------------------------------------------------------------------
limit_radius_10:
                ; |temp_x| -> temp_speed
                LDA     temp_x
                BMI     lr10_absx_neg
                STA     temp_speed
                BRA     lr10_absx_done
lr10_absx_neg:
                NEGA
                STA     temp_speed
lr10_absx_done:

                ; |temp_y| -> temp_phase
                LDA     temp_y
                BMI     lr10_absy_neg
                STA     temp_phase
                BRA     lr10_absy_done
lr10_absy_neg:
                NEGA
                STA     temp_phase
lr10_absy_done:

                ; Find max and min of |x|,|y|
                LDA     temp_speed          ; |x|
                CMPA    temp_phase          ; compare |x|,|y|
                BGE     lr10_x_is_max

                ; y is max
                STA     temp_angle          ; min  = |x|
                LDA     temp_phase
                STA     temp_radius         ; max  = |y|
                BRA     lr10_have_mm

lr10_x_is_max:
                STA     temp_radius         ; max  = |x|
                LDA     temp_phase
                STA     temp_angle          ; min  = |y|

lr10_have_mm:
                ; r_approx = max + min/2
                LDA     temp_angle
                LSRA                        ; min/2
                ADDA    temp_radius
                STA     temp_speed          ; r_approx

                ; If r_approx <= 10, we're done
                LDA     temp_speed
lr10_scale_loop:
                CMPA    #10
                BLE     lr10_done

                ; Divide both components by 2 (arithmetic shift)
                LDB     temp_x
                ASRB
                STB     temp_x

                LDB     temp_y
                ASRB
                STB     temp_y

                ; r_approx /= 2
                LSRA
                BRA     lr10_scale_loop

lr10_done:
                RTS

; Effect 2: Crumble
;***************************************************************************


;***************************************************************************
; Effect 3: Breathe
; - Dots on a circle that expands and contracts
; - All dots forced inside radius ~10 via limit_radius_10
;***************************************************************************
draw_breathe_effect:
                LDA     #45
                STA     VIA_t1_cnt_lo

                LDB     #BREATHE_MAX_DOTS
                STB     particle_count
                CLR     particle_index

                ; base radius from frame_counter (slow triangular-ish 5..8)
                LDA     frame_counter
                LSRA
                LSRA
                LSRA                        ; >>3
                ANDA    #3                  ; 0..3
                ADDA    #5                  ; 5..8
                STA     temp_radius         ; base radius

breathe_loop:
                ; angle step ~5 degrees: index*5
                LDA     particle_index
                LSLA
                LSLA
                ADDA    particle_index      ; *5
                STA     temp_angle

                ; add rotation from frame_counter * 4
                LDA     frame_counter
                LSLA
                LSLA                        ; *4
                ADDA    temp_angle
                STA     temp_angle

                ; radius = base + (index&1)  -> small jitter 0 or 1
                LDA     particle_index
                ANDA    #1
                ADDA    temp_radius
                STA     temp_phase          ; use as actual radius

                ; Y = sin(angle) * radius
                LDA     temp_angle
                JSR     calc_sine
                LDB     temp_phase
                JSR     multiply_by_b
                STA     temp_y

                ; X = cos(angle) * radius
                LDA     temp_angle
                ADDA    #64
                JSR     calc_sine
                LDB     temp_phase
                JSR     multiply_by_b
                STA     temp_x

                ; Constrain to radius 10
                JSR     limit_radius_10

                ; Draw the dot
                LDA     temp_y
                LDB     temp_x
                JSR     Moveto_d
                JSR     Dot_here

                INC     particle_index
                DEC     particle_count
                BNE     breathe_loop

                RTS

;***************************************************************************
; Effect 5: Orbit
; - Multiple dots orbiting around center
; - Uses ORBIT_MAX_DOTS
; - Constrained to 10x10 square (X,Y in -5..+5)
;***************************************************************************
draw_orbit_effect:
                LDA     #45
                STA     VIA_t1_cnt_lo

                LDB     #ORBIT_MAX_DOTS
                STB     particle_count
                CLR     particle_index

orbit_loop:
                ; angle = index*3 + frame_counter*4
                LDA     particle_index
                LSLA
                ADDA    particle_index      ; *3
                STA     temp_angle

                LDA     frame_counter
                LSLA
                LSLA                        ; *4
                ADDA    temp_angle
                STA     temp_angle

                ; radius alternates between 3 (inner) and 5 (outer)
                LDA     particle_index
                ANDA    #1
                BEQ     orbit_inner
                LDA     #5
                BRA     orbit_rad_set
orbit_inner:
                LDA     #3
orbit_rad_set:
                STA     temp_radius

                ; Y = sin(angle) * radius
                LDA     temp_angle
                JSR     calc_sine
                LDB     temp_radius
                JSR     multiply_by_b
                STA     temp_y

                ; X = cos(angle) * radius
                LDA     temp_angle
                ADDA    #64
                JSR     calc_sine
                LDB     temp_radius
                JSR     multiply_by_b
                STA     temp_x

                ; Clamp to 10x10 square: -5..+5
                ; Y clamp
                LDA     temp_y
                CMPA    #5
                BLE     orbit_y_hi_ok
                LDA     #5
orbit_y_hi_ok:
                CMPA    #-5
                BGE     orbit_y_lo_ok
                LDA     #-5
orbit_y_lo_ok:
                STA     temp_y

                ; X clamp
                LDA     temp_x
                CMPA    #5
                BLE     orbit_x_hi_ok
                LDA     #5
orbit_x_hi_ok:
                CMPA    #-5
                BGE     orbit_x_lo_ok
                LDA     #-5
orbit_x_lo_ok:
                STA     temp_x

                ; Draw this orbiting dot
                LDA     temp_y
                LDB     temp_x
                JSR     Moveto_d
                JSR     Dot_here

                INC     particle_index
                DEC     particle_count
                BNE     orbit_loop

                RTS

;***************************************************************************
; Effect 8: Spinning Orb
; - Left as a relatively large orbiting ball, not tightly constrained
;   (was on the "leave alone" list)
;***************************************************************************
draw_spinning_orb:
                LDA     #50
                STA     VIA_t1_cnt_lo

                LDB     #24
                STB     particle_count
                CLR     particle_index

sp_orb_loop:
                ; angle = index*8 + frame_counter*6
                LDA     particle_index
                LSLA
                LSLA
                LSLA                        ; *8
                STA     temp_angle

                LDA     frame_counter
                LSLA
                LSLA
                ADDA    frame_counter       ; *6
                ADDA    temp_angle
                STA     temp_angle

                ; radius: small wobble 8..12
                LDA     frame_counter
                LSRA
                ANDA    #3                  ; 0..3
                ADDA    #8                  ; 8..11
                STA     temp_radius

                ; Y = sin(angle) * radius
                LDA     temp_angle
                JSR     calc_sine
                LDB     temp_radius
                JSR     multiply_by_b
                STA     temp_y

                ; X = cos(angle) * radius
                LDA     temp_angle
                ADDA    #64
                JSR     calc_sine
                LDB     temp_radius
                JSR     multiply_by_b
                STA     temp_x

                LDA     temp_y
                LDB     temp_x
                JSR     Moveto_d
                JSR     Dot_here

                INC     particle_index
                DEC     particle_count
                BNE     sp_orb_loop

                RTS

;***************************************************************************
; Effect 9: Atom
; - Nucleus jitter plus electron orbits
; - Entire effect constrained to radius ~10 via limit_radius_10
;***************************************************************************
draw_atom_effect:
                LDA     #45
                STA     VIA_t1_cnt_lo

                LDB     #ATOM_TOTAL_DOTS
                STB     particle_count
                CLR     particle_index

atom_loop:
                LDA     particle_index
                CMPA    #ATOM_NUCLEUS_DOTS
                BHS     atom_electron_part

;---------------- Nucleus dots (0 .. ATOM_NUCLEUS_DOTS-1) ----------------
                ; Small jitter based on frame + index, within -2..+2
                LDA     frame_counter
                ADDA    particle_index
                ANDA    #7                  ; 0..7
                SUBA    #3                  ; -3..4

                CMPA    #2
                BLE     atom_ny_hi_ok
                LDA     #2
atom_ny_hi_ok:
                CMPA    #-2
                BGE     atom_ny_lo_ok
                LDA     #-2
atom_ny_lo_ok:
                STA     temp_y

                LDA     frame_counter
                SUBA    particle_index
                ANDA    #7
                SUBA    #3                  ; -3..4

                CMPA    #2
                BLE     atom_nx_hi_ok
                LDA     #2
atom_nx_hi_ok:
                CMPA    #-2
                BGE     atom_nx_lo_ok
                LDA     #-2
atom_nx_lo_ok:
                STA     temp_x

                ; Nucleus always well inside radius 10, no need to limit

                BRA     atom_draw_dot

;---------------- Electron orbits (remaining dots) ----------------
atom_electron_part:
                ; electron index = particle_index - ATOM_NUCLEUS_DOTS
                LDA     particle_index
                SUBA    #ATOM_NUCLEUS_DOTS
                STA     temp_phase         ; electron index 0..ATOM_ELECTRON_DOTS-1

                ; base angle from frame_counter*3
                LDA     frame_counter
                LSLA
                ADDA    frame_counter      ; *3
                STA     temp_angle

                ; add per-electron phase offset = index*16
                LDA     temp_phase
                LSLA
                LSLA
                LSLA
                LSLA                        ; *16
                ADDA    temp_angle
                STA     temp_angle

                ; radius bands: inner 4, mid 7, outer 10
                LDA     temp_phase
                CMPA    #4
                BLO     atom_rad_inner
                CMPA    #8
                BLO     atom_rad_mid
                LDA     #10
                BRA     atom_rad_set
atom_rad_inner:
                LDA     #4
                BRA     atom_rad_set
atom_rad_mid:
                LDA     #7
atom_rad_set:
                STA     temp_radius

                ; Y = sin(angle) * radius
                LDA     temp_angle
                JSR     calc_sine
                LDB     temp_radius
                JSR     multiply_by_b
                STA     temp_y

                ; X = cos(angle) * radius
                LDA     temp_angle
                ADDA    #64
                JSR     calc_sine
                LDB     temp_radius
                JSR     multiply_by_b
                STA     temp_x

                ; Ensure electrons stay within radius 10
                JSR     limit_radius_10

atom_draw_dot:
                LDA     temp_y
                LDB     temp_x
                JSR     Moveto_d
                JSR     Dot_here

                INC     particle_index
                DEC     particle_count
                BNE     atom_loop

                RTS

;***************************************************************************
; ENHANCED CRUMBLE EFFECT
; - Clustered start positions (max 2 units apart)
; - Controlled fall distance (CRUMBLE_FALL_MAX units before culling)
; - All dots disappear at end of animation cycle
;***************************************************************************


;***************************************************************************
; ENHANCED CRUMBLE EFFECT - "RAIN" VERSION
; - All dots start clustered together (within 2 units)
; - Fall like rain continuously downward
; - Disappear after falling CRUMBLE_FALL_MAX units
; - No respawning - they just rain away until all are gone
;***************************************************************************

;---------------------------------------------------------------------------
; Tuning constants for enhanced crumble
;---------------------------------------------------------------------------
CRUMBLE_MAX_DOTS_ENH   EQU 16      ; Max dots used by crumble rain
CRUMBLE_CLUSTER_RADIUS EQU 3       ; Max distance from cluster center (2 units)
CRUMBLE_FALL_MAX       EQU 10      ; Max fall distance before culling
CRUMBLE_FALL_SPEED     EQU 1       ; Fall speed divider (lower = faster)
CRUMBLE_STAGGER        EQU 4       ; Frames between dot releases

;***************************************************************************
; Effect: Enhanced Crumble (Rain)
; - Points start clustered within CRUMBLE_CLUSTER_RADIUS of each other
; - Fall continuously downward like rain
; - Each dot starts falling at a staggered time
; - Disappear after falling CRUMBLE_FALL_MAX units
; - Eventually all dots are gone
;***************************************************************************
draw_crumble_enhanced:
                LDA     #45
                STA     VIA_t1_cnt_lo
                
                LDB     #20
                STB     particle_count
                CLR     particle_index
                
crumble_enh_loop:
                ; Calculate fixed starting position for this particle
                ; All particles have same small cluster positions
                LDA     particle_index
                LSLA
                LSLA
                LSLA
                ADDA    particle_index      ; *9 for angular distribution
                STA     temp_angle
                
                ; X position - small cluster radius
                LDA     temp_angle
                JSR     calc_sine
                LDB     #CRUMBLE_CLUSTER_RADIUS
                JSR     multiply_by_b
                STA     temp_x              ; Fixed X per particle
                
                ; Y starting position - small cluster radius  
                LDA     temp_angle
                JSR     calc_cosine
                LDB     #CRUMBLE_CLUSTER_RADIUS
                JSR     multiply_by_b
                STA     temp_speed          ; Store starting Y
                
                ; Calculate how long this particle has been falling
                ; Each particle starts at a different frame (staggered release)
                ; fall_time = frame_counter - (particle_index * CRUMBLE_STAGGER)
                LDA     particle_index
                LDB     #CRUMBLE_STAGGER
                JSR     multiply_by_b       ; A = index * stagger
                STA     temp_phase          ; Save stagger offset
                
                LDA     frame_counter
                SUBA    temp_phase          ; fall_time = frame - offset
                
                ; If negative, this particle hasn't been released yet
                BPL     crumble_enh_falling
                ; Not released yet - skip this particle
                BRA     crumble_enh_skip_dot
                
crumble_enh_falling:
                ; Divide by speed factor for fall distance
                ; fall_distance = fall_time / CRUMBLE_FALL_SPEED
                LSRA                        ; Divide by 2 (CRUMBLE_FALL_SPEED)
                STA     temp_radius         ; Store fall distance
                
                ; Check if particle has fallen beyond max distance
                CMPA    #CRUMBLE_FALL_MAX
                BHS     crumble_enh_skip_dot ; Gone - don't draw
                
                ; Calculate current Y position
                ; Y = starting_Y - fall_distance (negative = down)
                NEGA                        ; Make negative for downward
                ADDA    temp_speed          ; Add to starting Y
                STA     temp_y
                
                ; Calculate intensity based on how far it has fallen
                LDA     temp_radius         ; Get fall distance
                
                ; Brightness zones
                CMPA    #8
                BLT     crumble_enh_bright
                CMPA    #15
                BLT     crumble_enh_mid
                CMPA    #20
                BLT     crumble_enh_dim
                
                ; Fade out zone (20-25 units)
                ; Progressive fade in final 5 units
                CMPA    #22
                BLT     crumble_enh_fade1
                CMPA    #23
                BLT     crumble_enh_fade2
                CMPA    #24
                BLT     crumble_enh_fade3
                
                ; Almost invisible
                JSR     Intensity_3F
                JSR     Intensity_3F
                JSR     Intensity_3F
                JSR     Intensity_3F
                BRA     crumble_enh_draw
                
crumble_enh_fade3:
                JSR     Intensity_3F
                JSR     Intensity_3F
                JSR     Intensity_3F
                BRA     crumble_enh_draw
                
crumble_enh_fade2:
                JSR     Intensity_3F
                JSR     Intensity_3F
                BRA     crumble_enh_draw
                
crumble_enh_fade1:
                JSR     Intensity_3F
                BRA     crumble_enh_draw
                
crumble_enh_dim:
                JSR     Intensity_5F
                BRA     crumble_enh_draw
                
crumble_enh_mid:
                JSR     Intensity_5F
                BRA     crumble_enh_draw
                
crumble_enh_bright:
                JSR     Intensity_7F
                
crumble_enh_draw:
                ; Draw the dot
                LDA     temp_y
                LDB     temp_x
                JSR     Moveto_d
                JSR     Dot_here
                
crumble_enh_skip_dot:
                INC     particle_index
                DEC     particle_count
                BNE     crumble_enh_loop
                
                ; Restore default intensity
                JSR     Intensity_5F
                RTS


;***************************************************************************
; Alternative: Faster rain with tighter clustering
;***************************************************************************
CRUMBLE_CLUSTER_TIGHT  EQU 1       ; Ultra-tight clustering
CRUMBLE_STAGGER_FAST   EQU 2       ; Faster stagger

draw_crumble_tight:
                LDA     #45
                STA     VIA_t1_cnt_lo
                
                LDB     #20
                STB     particle_count
                CLR     particle_index
                
crumble_tight_loop:
                ; Tight angular distribution
                LDA     particle_index
                LSLA
                LSLA
                LSLA
                LSLA                        ; *16
                STA     temp_angle
                
                ; X with tight radius
                LDA     temp_angle
                JSR     calc_sine
                LDB     #CRUMBLE_CLUSTER_TIGHT
                JSR     multiply_by_b
                STA     temp_x
                
                ; Y starting position
                LDA     temp_angle
                JSR     calc_cosine
                LDB     #CRUMBLE_CLUSTER_TIGHT
                JSR     multiply_by_b
                STA     temp_speed
                
                ; Stagger calculation
                LDA     particle_index
                LDB     #CRUMBLE_STAGGER_FAST
                JSR     multiply_by_b
                STA     temp_phase
                
                LDA     frame_counter
                SUBA    temp_phase
                BPL     crumble_tight_falling
                BRA     crumble_tight_skip
                
crumble_tight_falling:
                LSRA                        ; Divide by 2
                STA     temp_radius
                
                CMPA    #CRUMBLE_FALL_MAX
                BHS     crumble_tight_skip
                
                NEGA
                ADDA    temp_speed
                STA     temp_y
                
                ; Same intensity logic
                LDA     temp_radius
                CMPA    #8
                BLT     crumble_tight_bright
                CMPA    #15
                BLT     crumble_tight_mid
                CMPA    #20
                BLT     crumble_tight_dim
                CMPA    #22
                BLT     crumble_tight_fade1
                CMPA    #23
                BLT     crumble_tight_fade2
                CMPA    #24
                BLT     crumble_tight_fade3
                
                JSR     Intensity_3F
                JSR     Intensity_3F
                JSR     Intensity_3F
                JSR     Intensity_3F
                BRA     crumble_tight_draw
                
crumble_tight_fade3:
                JSR     Intensity_3F
                JSR     Intensity_3F
                JSR     Intensity_3F
                BRA     crumble_tight_draw
                
crumble_tight_fade2:
                JSR     Intensity_3F
                JSR     Intensity_3F
                BRA     crumble_tight_draw
                
crumble_tight_fade1:
                JSR     Intensity_3F
                BRA     crumble_tight_draw
                
crumble_tight_dim:
                JSR     Intensity_5F
                BRA     crumble_tight_draw
                
crumble_tight_mid:
                JSR     Intensity_5F
                BRA     crumble_tight_draw
                
crumble_tight_bright:
                JSR     Intensity_7F
                
crumble_tight_draw:
                LDA     temp_y
                LDB     temp_x
                JSR     Moveto_d
                JSR     Dot_here
                
crumble_tight_skip:
                INC     particle_index
                DEC     particle_count
                BNE     crumble_tight_loop
                
                JSR     Intensity_5F
                RTS