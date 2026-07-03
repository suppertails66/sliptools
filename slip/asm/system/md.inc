
;===============================================================================
; vdp defines
;===============================================================================

vdp_dataPort equ $C00000
vdp_ctrlPort equ $C00004

vdp_ctrlPort_offset equ vdp_ctrlPort-vdp_dataPort

vdpReg_mode1 equ $00
vdpReg_mode2 equ $01
vdpReg_planeALoc equ $02
vdpReg_windowLoc equ $03
vdpReg_planeBLoc equ $04
vdpReg_spriteTableLoc equ $05
vdpReg_spriteGenBase equ $06
vdpReg_bgColor equ $07
vdpReg_unused08 equ $08
vdpReg_unused09 equ $09
vdpReg_hIntCounter equ $0A
vdpReg_mode3 equ $0B
vdpReg_mode4 equ $0C
vdpReg_hScrollLoc equ $0D
vdpReg_nametableGenBase equ $0E
vdpReg_autoInc equ $0F
vdpReg_planeSize equ $10
vdpReg_windowHPos equ $11
vdpReg_windowVPos equ $12
vdpReg_dmaLenLo equ $13
vdpReg_dmaLenHi equ $14
vdpReg_dmaSrcLo equ $15
vdpReg_dmaSrcMid equ $16
vdpReg_dmaSrcHi equ $17

vdp_patternSize equ 0x20

;===============================================================================
; 
;===============================================================================
