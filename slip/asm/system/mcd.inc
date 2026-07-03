
;===============================================================================
; hardware defines
;===============================================================================

wordRam_size equ 0x40000

wordRamBase_mcpu equ 0x200000
wordRamBase_scpu equ 0x80000

wordRamEnd_mcpu equ wordRamBase_mcpu+wordRam_size
wordRamEnd_scpu equ wordRamBase_scpu+wordRam_size

; only writable by main cpu
mcpuCommFlag_mcpu equ 0xA1200E
mcpuCommFlag_scpu equ 0xFF000E
; only writable by sub cpu
scpuCommFlag_mcpu equ 0xA1200F
scpuCommFlag_scpu equ 0xFF000F

; area only writable by mcpu ("communication command")
mcpuCommRamBase_mcpu equ 0xA12010
mcpuCommRamBase_scpu equ 0xFF8010
; area only writable by scpu ("communication status")
scpuCommRamBase_mcpu equ 0xA12020
scpuCommRamBase_scpu equ 0xFF8020

;===============================================================================
; "built-in" bios defines
;===============================================================================

; init
_USERCALL0 equ $5F28
; main
_USERCALL1 equ $5F2E
; vblank
_USERCALL2 equ $5F34
; undefined
_USERCALL3 equ $5F3A

_BURAM equ $5F16
_CDBIOS equ $5F22

;===============================================================================
; other bios defines
;===============================================================================

; default interrupt handlers.
; the bios ROM's hardwired interrupt table points to these locations,
; which it initializes with dummy "jmp XXXXXXXX" commands that, by default,
; just jump to an RTE stored in ROM.
; to use them, simply overwrite these locations with a pointer to the start
; of the new interrupt handler.

; level 2 interrupt = external
bios_extIntJump equ $FFFFFD14
; level 4 interrupt = hblank
bios_hblankIntJump equ $FFFFFD0E
; level 6 interrupt = vblank
bios_vblankIntJump equ $FFFFFD08
