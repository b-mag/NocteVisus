;***************************************************************************
; DEFINE SECTION
;***************************************************************************
; load vectrex bios routine definitions
                    INCLUDE  "VECTREX.I"          ; vectrex function includes
FIRE_DOTS           EQU      7
GAS_DOTS            EQU      8
WATER_DOTS          EQU      12
;***************************************************************************
; Variable / RAM SECTION
;***************************************************************************
; insert your variables (RAM usage) in the BSS section
; user RAM starts at $c880 
                    BSS      
                    ORG      $c880                ; start of our ram space 

FRAME_TICK          RMB      1
FIRE_YOFF           RMB      1
FIRE_SCALE          RMB      1
GAS_PHASE           RMB      1
GAS_SCALE_PHASE     RMB      1
WATER_PHASE         RMB      1 

;***************************************************************************
; HEADER SECTION
;***************************************************************************
; The cartridge ROM starts at address 0
                    CODE     
                    ORG      0 
; the first few bytes are mandatory, otherwise the BIOS will not load
; the ROM file, and will start MineStorm instead
                    DB       "g GCE 2025", $80    ; 'g' is copyright sign
                    DW       music1               ; music from the rom 
                    DB       $F8, $50, $20, -$80  ; hight, width, rel y, rel x (from 0,0) 
                    DB       "GAS FIRE WATER", $80      ; some game information, ending with $80
                    DB       0                    ; end of game header 

;***************************************************************************
; CODE SECTION
;***************************************************************************
; here the cartridge program starts off
;***************************************************************************
; CODE SECTION
;***************************************************************************
; here the cartridge program starts off
main:
                    JSR      Init_Effects

MainLoop:
                    JSR      Wait_Recal           ; Vectrex BIOS recalibration
                    JSR      Intensity_5F         ; Sets the intensity of the vector beam to $5f
                    JSR      Reset0Ref            ; zero ref so Moveto_d is absolute from centre

                    ; update per-frame state for each effect
                    JSR      Update_Fire
                    JSR      Update_Gas
                    JSR      Update_Water

                    ; draw little "FX" label in the lower left
                    JSR      Draw_Title

                    ; draw all three effects
                    JSR      Draw_Fire
                    JSR      Draw_Gas
                    JSR      Draw_Water

                    BRA      MainLoop             ; loop forever


;-----------------------------------------------------------
; Initialise animation variables
;-----------------------------------------------------------
Init_Effects:
                    CLR      FRAME_TICK

                    LDA      #-70                 ; starting Y for fire (near bottom)
                    STA      FIRE_YOFF
                    LDA      #40                  ; base fire scale
                    STA      FIRE_SCALE

                    CLR      GAS_PHASE
                    CLR      GAS_SCALE_PHASE

                    CLR      WATER_PHASE
                    RTS

;-----------------------------------------------------------
; Simple "FX" label
;-----------------------------------------------------------
Draw_Title:
                    LDU      #hello_world_string  ; address of string
                    LDA      #-120                ; Text position relative Y
                    LDB      #-$50                ; Text position relative X
                    JSR      Print_Str_d          ; Vectrex BIOS print routine
                    RTS

;-----------------------------------------------------------
; FIRE EFFECT - rising, flickering flame made of dots
;-----------------------------------------------------------
Update_Fire:
                    INC      FRAME_TICK           ; free-running frame counter

                    ; move the whole flame upwards
                    LDA      FIRE_YOFF
                    ADDA     #3                   ; speed, tweak for faster/slower rise
                    STA      FIRE_YOFF
                    CMPA     #60                  ; when we go too high…
                    BLE      UF_NoReset
                    LDA      #-80                 ; …wrap back near the bottom
                    STA      FIRE_YOFF
UF_NoReset:

                    ; very small 4-step scale flicker
                    LDA      FRAME_TICK
                    ANDA     #3
                    BEQ      UF_S0
                    CMPA     #1
                    BEQ      UF_S1
                    CMPA     #2
                    BEQ      UF_S2

                    LDA      #40                  ; default
                    BRA      UF_SDone
UF_S0:              LDA      #30
                    BRA      UF_SDone
UF_S1:              LDA      #35
                    BRA      UF_SDone
UF_S2:              LDA      #45
UF_SDone:
                    STA      FIRE_SCALE
                    RTS

Draw_Fire:
                    ; position of the emitter (left side of screen)
                    LDA      FIRE_YOFF
                    LDB      #-70
                    JSR      Moveto_d

                    ; use current flicker scale
                    LDA      FIRE_SCALE
                    STA      VIA_t1_cnt_lo

                    LDA      #FIRE_DOTS-1         ; dot count - 1
                    STA      Vec_Misc_Count
                    LDX      #fire_dot_list
                    JSR      Dot_List

                    ; a couple of stray sparks above the list using single dots
                    LDA      #20
                    LDB      #10
                    JSR      Dot_d
                    LDA      #12
                    LDB      #-6
                    JSR      Dot_d
                    RTS

;-----------------------------------------------------------
; GAS / WATER BALL – wobbling, pulsing blob
;-----------------------------------------------------------
Update_Gas:
                    LDA      GAS_PHASE
                    INCA
                    ANDA     #7                   ; 0..7
                    STA      GAS_PHASE

                    LDA      GAS_SCALE_PHASE
                    INCA
                    ANDA     #7
                    STA      GAS_SCALE_PHASE
                    RTS

Draw_Gas:
                    ; pick a small circular offset for the centre of the blob
                    LDA      GAS_PHASE
                    TFR      A,B
                    ASLB                          ; *2 (Y,X pair)
                    LDX      #gas_pos_table
                    ABX
                    LDA      ,X+
                    LDB      ,X
                    JSR      Moveto_d

                    ; small breathing / pulsing of the blob via scale
                    LDA      GAS_SCALE_PHASE
                    TFR      A,B
                    LDX      #gas_scale_table
                    ABX
                    LDA      ,X
                    STA      VIA_t1_cnt_lo

                    ; draw a circular list of dots around that centre
                    LDA      #GAS_DOTS-1
                    STA      Vec_Misc_Count
                    LDX      #gas_dot_list
                    JSR      Dot_List
                    RTS

;-----------------------------------------------------------
; WATER PATCH – square "tile" that ripples / bobs
;-----------------------------------------------------------
Update_Water:
                    LDA      WATER_PHASE
                    INCA
                    ANDA     #3                   ; 0..3
                    STA      WATER_PHASE
                    RTS

Draw_Water:
                    ; small vertical bobbing based on phase
                    LDA      WATER_PHASE
                    TFR      A,B
                    LDX      #water_y_table
                    ABX
                    LDA      ,X                   ; Y offset
                    LDB      #60                  ; X position on right side
                    JSR      Moveto_d

                    ; subtle in/out ripple via scale
                    LDA      WATER_PHASE
                    TFR      A,B
                    LDX      #water_scale_table
                    ABX
                    LDA      ,X
                    STA      VIA_t1_cnt_lo

                    LDA      #WATER_DOTS-1
                    STA      Vec_Misc_Count
                    LDX      #water_dot_list
                    JSR      Dot_List
                    RTS
;***************************************************************************
; DATA SECTION
;***************************************************************************
hello_world_string: 
                    DB       "FX"        ; only capital letters
                    DB       $80                  ; $80 is end of string 

;-----------------------------
; FIRE shape (relative steps)
;-----------------------------
fire_dot_list:
                    DB        0,  0      ; emitter
                    DB       -6,  2
                    DB       -4, -3
                    DB       -5,  4
                    DB       -4,  2
                    DB       -5, -3
                    DB       -4,  1      ; 7 dots total

;-----------------------------
; GAS / water ball shape
;-----------------------------
gas_dot_list:
                    ; roughly circular ring of dots
                    DB        0,  8
                    DB        5, -3
                    DB        3, -5
                    DB       -3, -5
                    DB       -5, -3
                    DB       -5,  3
                    DB       -3,  5
                    DB        3,  5      ; 8 dots

; positions for the centre of the gas blob – tiny circle
gas_pos_table:
                    DB        0,   0
                    DB        4,   2
                    DB        6,   6
                    DB        2,  10
                    DB       -2,  10
                    DB       -6,   6
                    DB       -6,   0
                    DB       -2,  -4

; simple breathing scale table
gas_scale_table:
                    DB       30, 33, 36, 40, 36, 33, 30, 28

;-----------------------------
; WATER patch / square border
;-----------------------------
water_dot_list:
                    ; border of a square, drawn as one continuous path
                    DB        0,   0
                    DB        0,  10
                    DB        0,  10
                    DB       10,   0
                    DB       10,   0
                    DB        0, -10
                    DB        0, -10
                    DB      -10,   0
                    DB      -10,   0
                    DB        0, -10
                    DB       10,   0
                    DB       10,   0      ; 12 dots total

; bobbing offsets for the water tile
water_y_table:
                    DB      -40, -38, -40, -42

; in/out ripple scaling
water_scale_table:
                    DB       20, 24, 28, 24

;***************************************************************************
