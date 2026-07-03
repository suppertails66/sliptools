
;===============================================================================
; eyecatch gym
;===============================================================================

  OPEN_FILE F_V001
  
;   include "asm/gen/V001_cmp.inc"
  
  ;=====
  ; constants
  ;=====
  
  
  
  ;=====
  ; existing variables
  ;=====
  
; V001_decmpBuffer equ 0x203C1A
  
  ;=====
  ; existing routines
  ;=====
  
; V001_addObjToSpriteList equ 0x20114E
; V001_finishSpriteList equ 0x2012E2
    
  ;===============================
  ; decompressor
  ;===============================
    
;   OPEN_FREESPACE fs_V001_eof
;     MAKE_decmpRuxLz V001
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
    
;   OPEN_FREESPACE fs_V001_eof
;     
;   CLOSE_FREESPACE
    
  ;===============================
  ; load new graphics
  ;===============================
  
  SECTION_OVERWRITE V001_loadGrp1,0x0020013E
    lea V001_eyecatchGrp,a0
    move.l #0x40000000,(a5)
    move.w #((V001_eyecatchGrp_end-V001_eyecatchGrp)/4)-1,d0
  ENDS
  
  SECTION_OVERWRITE V001_loadTilemap1,0x00200156
    lea V001_eyecatchTilemap,a0
  ENDS
  
  OPEN_FREESPACE fs_V001_eof
    INCBIN_WITH_LABELS "out/grp/eyecatch_v001.bin",V001_eyecatchGrp
    INCBIN_WITH_LABELS "out/maps/eyecatch_v001.bin",V001_eyecatchTilemap
  CLOSE_FREESPACE

;   OPEN_FREESPACE fs_V001_eof
;     ; HACK
;     rept 0x2000
;       dc.b 0
;     endr
;   CLOSE_FREESPACE
