
;===============================================================================
; eyecatch std
;===============================================================================

  OPEN_FILE F_V004
  
;   include "asm/gen/V004_cmp.inc"
  
  ;=====
  ; constants
  ;=====
  
  
  
  ;=====
  ; existing variables
  ;=====
  
; V004_decmpBuffer equ 0x203C1A
  
  ;=====
  ; existing routines
  ;=====
  
; V004_addObjToSpriteList equ 0x20114E
; V004_finishSpriteList equ 0x2012E2
    
  ;===============================
  ; decompressor
  ;===============================
    
;   OPEN_FREESPACE fs_V004_eof
;     MAKE_decmpRuxLz V004
;   CLOSE_FREESPACE
    
  ;===============================
  ; new graphics and maps
  ;===============================
  
  
    
  ;===============================
  ; macros
  ;===============================
    
  ;===============================
  ; 
  ;===============================
    
;   OPEN_FREESPACE fs_V004_eof
;     
;   CLOSE_FREESPACE
    
  ;===============================
  ; load new graphics
  ;===============================
  
  SECTION_OVERWRITE V004_loadGrp1,0x0020013E
    lea V004_eyecatchGrp,a0
    move.l #0x40000000,(a5)
    move.w #((V004_eyecatchGrp_end-V004_eyecatchGrp)/4)-1,d0
  ENDS
  
  SECTION_OVERWRITE V004_loadTilemap1,0x00200156
    lea V004_eyecatchTilemap,a0
  ENDS
  
  OPEN_FREESPACE fs_V004_eof
    INCBIN_WITH_LABELS "out/grp/eyecatch_v004.bin",V004_eyecatchGrp
    INCBIN_WITH_LABELS "out/maps/eyecatch_v004.bin",V004_eyecatchTilemap
  CLOSE_FREESPACE

;   OPEN_FREESPACE fs_V004_eof
;     ; HACK
;     rept 0x2000
;       dc.b 0
;     endr
;   CLOSE_FREESPACE
