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
temp_radius        DS 1
temp_speed         DS 1
temp_phase         DS 1
spray_direction    DS 1
wave_phase         DS 1
grid_x             DS 1
grid_y             DS 1
drop_count         DS 1
wave_offset        DS 1
grid_rows          DS 1
grid_cols          DS 1

; Gas Ball dot density controls
GAS_CORE_DOTS      EQU 10    ; inner swirl dots
GAS_SHELL_DOTS     EQU 20    ; outer swirl dots

; Effect modes
MODE_FOUNTAIN      EQU 0    ; Fountain - dots go up, flare, drop
MODE_CRUMBLE       EQU 1    ; Crumble - circle of dots fall and fade
MODE_BREATHE       EQU 2    ; Breathe - dots expand and contract (tight)
MODE_SPRAY         EQU 3    ; Spray - directional water spray
MODE_WAVES         EQU 4    ; Waves - grid with wave motion (water view)
MODE_ORBIT         EQU 5    ; Orbit - dots rotating around center
MODE_DISSOLVE      EQU 6    ; Dissolve - grid that drops dots
MODE_BRIGHT        EQU 7    ; Bright burst
MODE_SPIN_ORB      EQU 8    ; Spinning orb
MODE_ATOM          EQU 9    ; Atom-style electrons
MODE_WAVE_GRID     EQU 10   ; 8x6 wave grid
MODE_FIREBALL      EQU 11   ; Fireball
MODE_GASBALL       EQU 12   ; Gas ball swirl
MODE_WATER_RIPPLE  EQU 13   ; Water ripple pulse
MODE_WATER_SWIRL   EQU 14   ; Water circular swirl
MODE_WATER_COMPRESS EQU 15  ; Water wave compress
MODE_WATER_FLOW    EQU 16   ; Water diagonal flow
MODE_WATER_VORTEX  EQU 17   ; Water vortex pull
MODE_WATER_CROSS   EQU 18   ; Water cross wave

MAX_MODE           EQU MODE_WATER_CROSS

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

; Initialize - call Read_Btns once to establish baseline
init:
                JSR Read_Btns           ; Initial button read for baseline
                CLR current_mode        ; Start with mode 0

main:
                JSR Wait_Recal
                JSR Intensity_5F
                
                ; Check for button press to change mode
                ; Read_Btns returns transitions in A (0=no change, non-zero=changed)
                JSR Read_Btns
                ANDA #$01               ; Check button 1 of joypad 1
                BEQ check_mode          ; No transition, continue
                
                ; Button transition detected, check if it's a press (not release)
                LDA Vec_Btn_State       ; Get current button state
                ANDA #$01               ; Check button 1
                BEQ check_mode          ; Button released, ignore
                
                ; Button was pressed (transition + currently pressed)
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
                BEQ draw_fountain
                CMPA #MODE_CRUMBLE
                BEQ draw_crumble
                CMPA #MODE_BREATHE
                BEQ draw_breathe
                CMPA #MODE_SPRAY
                BEQ draw_spray
                CMPA #MODE_WAVES
                LBEQ draw_waves
                CMPA #MODE_ORBIT
                LBEQ draw_orbit
                CMPA #MODE_DISSOLVE
                LBEQ draw_dissolve
                CMPA #MODE_BRIGHT
                LBEQ draw_bright
                CMPA #MODE_SPIN_ORB
                LBEQ draw_spin_orb
                CMPA #MODE_ATOM
                LBEQ draw_atom
                CMPA #MODE_WAVE_GRID
                LBEQ draw_wave_grid_mode
                CMPA #MODE_FIREBALL
                LBEQ draw_fireball
                CMPA #MODE_GASBALL
                LBEQ draw_gasball
                CMPA #MODE_WATER_RIPPLE
                LBEQ draw_water_ripple_mode
                CMPA #MODE_WATER_SWIRL
                LBEQ draw_water_swirl_mode
                CMPA #MODE_WATER_COMPRESS
                LBEQ draw_water_compress_mode
                CMPA #MODE_WATER_FLOW
                LBEQ draw_water_flow_mode
                CMPA #MODE_WATER_VORTEX
                LBEQ draw_water_vortex_mode
                CMPA #MODE_WATER_CROSS
                LBEQ draw_water_cross_mode
                
draw_fountain:
                LDU      #FX_TITLE_FOUNTAIN
                JSR      DRAW_TITLE
                JSR      draw_fountain_effect
                LBRA      frame_end
                
draw_crumble:
                LDU      #FX_TITLE_CRUMBLE
                JSR      DRAW_TITLE
                JSR      draw_crumble_enhanced
                LBRA      frame_end
                
draw_breathe:
                LDU      #FX_TITLE_BREATHE
                JSR      DRAW_TITLE
                JSR      draw_breathe_effect
                LBRA      frame_end
                
draw_spray:
                LDU      #FX_TITLE_SPRAY
                JSR      DRAW_TITLE
                JSR      draw_spray_effect
                LBRA      frame_end
                
draw_waves:
                LDU      #FX_TITLE_WAVES
                JSR      DRAW_TITLE
                JSR      draw_waves_effect
                LBRA      frame_end
                
draw_orbit:
                LDU      #FX_TITLE_ORBIT
                JSR      DRAW_TITLE
                JSR      draw_orbit_effect
                LBRA      frame_end
                
draw_dissolve:
                LDU      #FX_TITLE_DISSOLVE
                JSR      DRAW_TITLE
                JSR      draw_dissolve_effect
                LBRA      frame_end
                
draw_bright:
                LDU      #FX_TITLE_BRIGHT
                JSR      DRAW_TITLE
                JSR      draw_bright_burst
                BRA      frame_end

draw_spin_orb:
                LDU      #FX_TITLE_SPIN_ORB
                JSR      DRAW_TITLE
                JSR      draw_spinning_orb
                BRA      frame_end

draw_atom:
                LDU      #FX_TITLE_ATOM
                JSR      DRAW_TITLE
                JSR      draw_atom_effect
                BRA      frame_end

draw_wave_grid_mode:
                LDU      #FX_TITLE_WAVE_GRID
                JSR      DRAW_TITLE
                JSR      draw_wave_grid
                BRA      frame_end

draw_fireball:
                LDU      #FX_TITLE_FIREBALL
                JSR      DRAW_TITLE
                JSR      draw_fireball_effect
                BRA      frame_end

draw_gasball:
                LDU      #FX_TITLE_GASBALL
                JSR      DRAW_TITLE
                JSR      draw_gas_ball_effect
                BRA      frame_end

draw_water_ripple_mode:
                LDU      #FX_TITLE_WATER_RIPPLE
                JSR      DRAW_TITLE
                JSR      draw_water_ripple
                BRA      frame_end

draw_water_swirl_mode:
                LDU      #FX_TITLE_WATER_SWIRL
                JSR      DRAW_TITLE
                JSR      draw_water_swirl
                BRA      frame_end

draw_water_compress_mode:
                LDU      #FX_TITLE_WATER_COMPRESS
                JSR      DRAW_TITLE
                JSR      draw_water_compress
                BRA      frame_end

draw_water_flow_mode:
                LDU      #FX_TITLE_WATER_FLOW
                JSR      DRAW_TITLE
                JSR      draw_water_flow
                BRA      frame_end

draw_water_vortex_mode:
                LDU      #FX_TITLE_WATER_VORTEX
                JSR      DRAW_TITLE
                JSR      draw_water_vortex
                BRA      frame_end

draw_water_cross_mode:
                LDU      #FX_TITLE_WATER_CROSS
                JSR      DRAW_TITLE
                JSR      draw_water_cross
                BRA      frame_end
                
frame_end:
                INC frame_counter
                BRA main



; =========================================================
;    Draw effect title to screen
; String to draw pre-loaded into U register 
; Position currently static towards bottom  
; =========================================================
DRAW_TITLE:
                    LDA      #-100                 ; Text position relative Y 
                    LDB      #0                ; Text position relative X 
                    JSR      Print_Str_d          ; Vectrex BIOS print routine 
                    RTS



 

;***************************************************************************
; DATA SECTION
;***************************************************************************
                INCLUDE "data.i"
                INCLUDE "effects_particle.i"
                INCLUDE "effects_orbit.i"
                INCLUDE "effects_energy.i"
                INCLUDE "effects_water.i"
                INCLUDE "math_helpers.i"

;***************************************************************************
                END init
;***************************************************************************