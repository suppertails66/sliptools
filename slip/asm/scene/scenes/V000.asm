
;===============================================================================
; lip in throne room
;===============================================================================

  OPEN_FILE F_V000
  
  ;===============================
  ; set sync flag once cd audio
  ; is started
  ;===============================
  
  SECTION_OVERWRITE V000_syncUp1,0x00200084
    jmp V000_doSyncUp
  ENDS
    
  ;===============================
  ; fade-out counter
  ;===============================
  
  SECTION_OVERWRITE V000_doFadeOutCount,0x00201412
    jmp V000_doFadeOutCount2
  ENDS
  
  OPEN_FREESPACE fs_V000_eof
    V000_doFadeOutCount2:
      ; make up work: do fade
      lea 0xFFD080,a1
      jsr 0x00201418
      
;       tst.b V000_forcePlaneARefreshAtNextFadeEnd
;       beq.s @noPlaneA
;         move.b #1,V000_forcePlaneARefreshFlag
;         clr.b V000_forcePlaneARefreshAtNextFadeEnd
;       @noPlaneA:
;       
;       tst.b V000_forcePlaneBRefreshAtNextFadeEnd
;       beq.s @noPlaneB
;         move.b #1,V000_forcePlaneBRefreshFlag
;         clr.b V000_forcePlaneBRefreshAtNextFadeEnd
;       @noPlaneB:
      
      ; increment counter
      addq.b #1,V000_fadeOutCounter
      rts
    
    V000_fadeOutCounter:
      dc.b 0x00
    V000_forcePaletteRefreshFlag:
      dc.b 0x00
;     V000_forcePlaneARefreshFlag:
;       dc.b 0x00
;     V000_forcePlaneBRefreshFlag:
;       dc.b 0x00
;     V000_forcePlaneARefreshAtNextFadeEnd:
;       dc.b 0x00
;     V000_forcePlaneBRefreshAtNextFadeEnd:
;       dc.b 0x00
    EVEN
  CLOSE_FREESPACE
    
  ;===============================
  ; subtitles
  ;===============================
  
  OPEN_FREESPACE fs_V000_eof
    V000_subtitleScript:
      subs_resetTimescale
;       subs_setTimescale 9950
      
      subOp_setTileAllocList V000_tileAllocList_main
      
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
        
      subOp_waitUntilMsf 0,10,903
      
      ; "youkoso, lip-kun"
      subOp_incAndFinalize "out/script/scene/v000-sub_0.bin"
      subOp_waitUntilMsf 0,11,903
      subOp_flip
      
      subOp_waitForCounter V000_fadeOutCounter,5
      subOp_changePaletteImmed 3
      subOp_writeByte V000_forcePaletteRefreshFlag,0x01
      subOp_break
      
      subOp_waitUntilMsf 0,13,832
      subOp_off
      
      subOp_setPalette 3
      
      ; "kyou wa yoku"
      subOp_waitUntilMsf 0,14,085
      subOp_incAndFinalize "out/script/scene/v000-sub_1.bin"
      subOp_waitUntilMsf 0,14,585
      subOp_flip
      
      subOp_waitUntilMsf 0,16,654
      subOp_off
      
      ; done
      subOp_break
      dc.b subs_op_terminator
    
    V000_tileAllocList_main:
;       subs_makeTileAllocListRange 0xB000,0xC000
      subs_makeTileAllocListRange 0xB300,0xC000
      subs_makeTileAllocListEnd
    
    EVEN
    V000_doSyncUp:
      jsr V000_waitForCdAudioStart
      ; make up work
      move.w #0x0,0x20F206
      jmp 0x0020008C
;     V000_doSyncUp:
;       ; make up work
;       bset #3,0xFFFFFC01.w
;       ; call original audio wait logic
;       jsr 0x002049FA
;       
;       ; cd audio has started, so increment sync counter
;       addi.w #1,V000_subs_syncCounter
;       
;       ; make up work
;       moveq #0xC,d0
;       jmp 0x00204A12
  CLOSE_FREESPACE
