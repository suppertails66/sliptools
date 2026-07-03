
;===============================================================================
; isabella intro
;===============================================================================

  OPEN_FILE F_V002
  
; OP02_PlaneABaseAddr equ 0x22792A
; OP02_PlaneBBaseAddr equ 0x22992A
; OP02_paletteBaseAddr equ 0xFFD000
;     
  ;===============================
  ; do not put palettes used as
  ; dma source in word ram
  ;===============================
  
  ; original game BUG: this cutscene, apparently uniquely, puts its palettes
  ; in word ram at 0x200404 rather than in main ram.
  ; this is a bad idea, since the palettes are sent via dma and dma from
  ; word ram requires additional precautions to work around hardware
  ; limitations.
  ; to avoid this, we move the "finalized" palettes that are DMAed to CRAM
  ; to 0xFFD000, as in other cutscenes.
  
V002_newPaletteBaseAddr equ 0xFFFFD000
  
;   SECTION_OVERWRITE V002_useNewPaletteBaseAddr1,0x00204ED6
;     move.l #V002_newPaletteBaseAddr,paletteTablePointer.w
;   ENDS
  
  ; fix accesses, which are all pc-rel and require jumps just to piss me off
  
;   SECTION_OVERWRITE V002_useNewPaletteBaseAddr2,0x002051A6
;     jmp V002_useNewPaletteBaseAddr3
;   ENDS
;   
;   OPEN_FREESPACE fs_V002_eof
;     V002_useNewPaletteBaseAddr3:
;       lea #V002_newPaletteBaseAddr,a0
;       ; make up work
;       lea 0x200484,a1
;       jmp 0x002051AE
;   CLOSE_FREESPACE
;   
;   SECTION_OVERWRITE V002_useNewPaletteBaseAddr4,0x00204BB0
;     jmp V002_useNewPaletteBaseAddr5
;   ENDS
;   
;   OPEN_FREESPACE fs_V002_eof
;     V002_useNewPaletteBaseAddr5:
;       lea #V002_newPaletteBaseAddr,a0
;       ; make up work
;       lea 0x229FF8,a1
;       jmp 0x00204BBA
;   CLOSE_FREESPACE
;   
;   SECTION_OVERWRITE V002_useNewPaletteBaseAddr6,0x00204C20
;     jmp V002_useNewPaletteBaseAddr7
;   ENDS
;   
;   OPEN_FREESPACE fs_V002_eof
;     V002_useNewPaletteBaseAddr7:
;       lea #V002_newPaletteBaseAddr,a0
;       ; make up work
;       movea.l (a2,d0.w),a1
;       jmp 0x00204C28
;   CLOSE_FREESPACE
  
  ; put these in the old palette space so they can be accessed
  ; by BSR and allow the following patches to be direct overwrites
;   SECTION_OVERWRITE V002_useNewPaletteBaseAddr1,0x00200404
;     V002_getPaletteAddr_a0:
;       lea V002_newPaletteBaseAddr,a0
;       rts
;     V002_getPaletteAddr_a1:
;       lea V002_newPaletteBaseAddr,a0
;       rts
;   ENDS
  
V002_patchPaletteBaseSet macro addr
  SECTION_OVERWRITE V002_patchPaletteBaseSet_\@,\addr\
    move.l #V002_newPaletteBaseAddr,paletteTablePointer.w
  ENDS
  endm
  
patchPaletteAccess_getPaletteAddr_a0 macro prefix,addr,offset
temp1=0
  if (narg>=3)
temp1=\offset\
  endif
  
  SECTION_OVERWRITE \prefix\_patchPaletteAccess_getPaletteAddr_a0_\@,\addr\
;     bsr \prefix\_getPaletteAddr_a0
    lea V002_newPaletteBaseAddr+temp1.w,a0
  ENDS
  endm
  
patchPaletteAccess_getPaletteAddr_a1 macro prefix,addr,offset
temp1=0
  if (narg>=3)
temp1=\offset\
  endif
  
  SECTION_OVERWRITE \prefix\_patchPaletteAccess_getPaletteAddr_a1_\@,\addr\
;     bsr \prefix\_getPaletteAddr_a1
    lea V002_newPaletteBaseAddr+temp1.w,a1
  ENDS
  endm
  
  V002_patchPaletteBaseSet 0x00204ED6
  V002_patchPaletteBaseSet 0x00205010
  
  patchPaletteAccess_getPaletteAddr_a1 V002,0x00204A3C
  patchPaletteAccess_getPaletteAddr_a0 V002,0x00204BB0
  patchPaletteAccess_getPaletteAddr_a0 V002,0x00204C20
  patchPaletteAccess_getPaletteAddr_a0 V002,0x00204E50
  patchPaletteAccess_getPaletteAddr_a0 V002,0x00204F8A
  patchPaletteAccess_getPaletteAddr_a0 V002,0x002051A6
  patchPaletteAccess_getPaletteAddr_a0 V002,0x00205236
  patchPaletteAccess_getPaletteAddr_a0 V002,0x0020525A
  
  patchPaletteAccess_getPaletteAddr_a0 V002,0x00204B38,0x40
  
  ;===============================
  ; set sync flag once cd audio
  ; is started
  ;===============================
  
  SECTION_OVERWRITE V002_syncUp1,0x00204A10
    ; convert audio wait code to callable routine
    rts
  ENDS
  
  SECTION_OVERWRITE V002_syncUp2,0x002049F4
    jmp V002_doSyncUp
  ENDS
    
  ;===============================
  ; subtitles
  ;===============================
  
  OPEN_FREESPACE fs_V002_eof
    V002_subtitleScript:
      subs_resetTimescale
;       subs_setTimescale 9950
      
      subOp_setTileAllocList V002_tileAllocList_main
      
;       dc.b subs_op_waitForSyncCounter
;         dc.w 1
      subOp_waitForSyncCounter 1
        
;       dc.b subs_op_setPalette
;         dc.b 0x03
;       dc.b subs_op_setFgColor
;         dc.b 0x0F
;       dc.b subs_op_setBgColor
;         dc.b 0x01
        subOp_setPalette 1
        subOp_setFgColor 0xF
        subOp_setBgColor 0x1
        
      subOp_waitUntilMsf 0,7,546
      
      ; "lip! ki o"
      subOp_incAndFinalize "out/script/scene/v002-sub_0.bin"
      subOp_waitUntilMsf 0,8,046
      subOp_flip
      
      subOp_adoptTileAllocList V002_tileAllocList_main2
      
      ; "aitsu tondemonai"
      subOp_waitUntilMsf 0,9,195
      subOp_incAndFinalize "out/script/scene/v002-sub_1.bin"
      subOp_waitUntilMsf 0,9,695
      subOp_flip
      
      subOp_waitUntilMsf 0,12,241
      subOp_off
      
      
      subOp_waitUntilMsf 0,15,457
      ; now that ketcha's teleport animation is done,
      ; reduce size of "dynamic" tile transfer region so we can use tiles
      ; from that area for subtitles
      subOp_writeWord (0x0020567C+2),((0x6800/4)-1)
      
      ; "baka na yatsu"
;       subOp_waitUntilMsf 0,14,957
      subOp_incAndFinalize "out/script/scene/v002-sub_3.bin"
      subOp_waitUntilMsf 0,15,957
      subOp_flip
      
      ; "nani!? shikou"
      subOp_incAndFinalize "out/script/scene/v002-sub_4.bin"
      subOp_waitUntilMsf 0,17,812
      subOp_flip
      
      subOp_waitUntilMsf 0,19,742
      subOp_off
      
      ; "tekii ga"
      subOp_incAndFinalize "out/script/scene/v002-sub_6.bin"
      subOp_waitUntilMsf 0,20,673
      subOp_flip
      
      ; "oi lip!"
      subOp_incAndFinalize "out/script/scene/v002-sub_7.bin"
      subOp_waitUntilMsf 0,22,525
      subOp_flip
      
      subOp_adoptTileAllocList V002_tileAllocList_main3
      
      ; "wakatteru!"
      subOp_incAndFinalize "out/script/scene/v002-sub_8.bin"
      subOp_waitUntilMsf 0,24,810
      subOp_flip
      
;       subOp_waitUntilMsf 0,25,635
      subOp_waitUntilMsf 0,25,810
      subOp_off
      
      subOp_adoptTileAllocList V002_tileAllocList_main2
      
      subs_setTimescale 9970
      
      ; "anata ga lip"
      subOp_waitUntilMsf 0,27,721
      subOp_incAndFinalize "out/script/scene/v002-sub_9.bin"
      subOp_waitUntilMsf 0,28,721
      subOp_flip
      
;       subOp_waitUntilMsf 0,29,893
      subOp_waitUntilMsf 0,30,093
      subOp_off
      
      ; "hajimemashite"
;       subOp_waitUntilMsf 0,30,832
      subOp_waitUntilMsf 0,31,332
      subOp_incAndFinalize "out/script/scene/v002-sub_10.bin"
      subOp_waitUntilMsf 0,31,832
      subOp_flip
      
      ; "watakushi, isabella"
      subOp_incAndFinalize "out/script/scene/v002-sub_11.bin"
      subOp_waitUntilMsf 0,33,286
      subOp_flip
      
;       subOp_waitUntilMsf 0,36,700
      subOp_waitUntilMsf 0,36,900
      subOp_off
      
      ; done
      subOp_break
      dc.b subs_op_terminator
    
    V002_tileAllocList_main:
      subs_makeTileAllocListRange 0xF800,0xFC00
      subs_makeTileAllocListRange 0xFE00,0x10000
      subs_makeTileAllocListEnd
    
    V002_tileAllocList_main2:
      subs_makeTileAllocListRange 0xD800,0xE000
      subs_makeTileAllocListRange 0xF900,0xFC00
      subs_makeTileAllocListRange 0xFE00,0x10000
      subs_makeTileAllocListEnd
    
    V002_tileAllocList_main3:
      subs_makeTileAllocListRange 0xFE00,0x10000
      subs_makeTileAllocListEnd
    
    EVEN
;     V002_doSyncUp:
;       jsr V002_waitForCdAudioStart
;       ; make up work
;       move.w #0x64,0x22D738
;       rts
    V002_doSyncUp:
      ; make up work
      bset #3,0xFFFFFC01.w
      ; call original audio wait logic
      jsr 0x002049FA
      
      ; cd audio has started, so increment sync counter
      addi.w #1,V002_subs_syncCounter
      
      ; make up work
      moveq #0xC,d0
      jmp 0x00204A12
  CLOSE_FREESPACE
  
;===============================================================================
; include subscenes
;===============================================================================

  include "asm/scene/scenes/V002/DEE2.asm"
  include "asm/scene/scenes/V002/DEE3.asm"
