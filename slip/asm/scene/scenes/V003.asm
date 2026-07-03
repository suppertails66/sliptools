
;===============================================================================
; isabella pool
;===============================================================================

  OPEN_FILE F_V003
  
  ;===============================
  ; set sync flag once cd audio
  ; is started
  ;===============================
  
  SECTION_OVERWRITE V003_syncUp1,0x002000AA
    jmp V003_doSyncUp
  ENDS
    
  ;===============================
  ; fade-out counter
  ;===============================
  
  SECTION_OVERWRITE V003_doFadeOutCount,0x00200060
    jmp V003_doFadeOutCount2
  ENDS
  
  OPEN_FREESPACE fs_V003_eof
    V003_doFadeOutCount2:
      ; make up work: do fade
      lea 0xFFD080,a1
      jsr 0x00200066
      
;       tst.b V003_forcePlaneARefreshAtNextFadeEnd
;       beq.s @noPlaneA
;         move.b #1,V003_forcePlaneARefreshFlag
;         clr.b V003_forcePlaneARefreshAtNextFadeEnd
;       @noPlaneA:
;       
;       tst.b V003_forcePlaneBRefreshAtNextFadeEnd
;       beq.s @noPlaneB
;         move.b #1,V003_forcePlaneBRefreshFlag
;         clr.b V003_forcePlaneBRefreshAtNextFadeEnd
;       @noPlaneB:
      
      ; increment counter
      addq.b #1,V003_fadeOutCounter
      rts
    
    V003_fadeOutCounter:
      dc.b 0x00
    V003_forcePaletteRefreshFlag:
      dc.b 0x00
;     V003_forcePlaneARefreshFlag:
;       dc.b 0x00
;     V003_forcePlaneBRefreshFlag:
;       dc.b 0x00
;     V003_forcePlaneARefreshAtNextFadeEnd:
;       dc.b 0x00
;     V003_forcePlaneBRefreshAtNextFadeEnd:
;       dc.b 0x00
    EVEN
  CLOSE_FREESPACE
    
  ;===============================
  ; subtitles
  ;===============================
  
  OPEN_FREESPACE fs_V003_eof
    V003_subtitleScript:
      subs_resetTimescale
;       subs_setTimescale 9950
      
      subOp_setTileAllocList V003_tileAllocList_main
      
;       dc.b subs_op_waitForSyncCounter
;         dc.w 1
      subOp_waitForSyncCounter 1
        
;       dc.b subs_op_setPalette
;         dc.b 0x03
;       dc.b subs_op_setFgColor
;         dc.b 0x0F
;       dc.b subs_op_setBgColor
;         dc.b 0x01
        subOp_setPalette 2
        subOp_setFgColor 0xF
        subOp_setBgColor 0x1
      
      ; "konnendo no pool"
      subOp_waitUntilMsf 0,0,545
      subOp_incAndFinalize "out/script/scene/v003-sub_0.bin"
      subOp_waitUntilMsf 0,0,945
      subOp_flip
      
      ; "chuuijikou o hitotsu"
      subOp_incAndFinalize "out/script/scene/v003-sub_1.bin"
      subOp_waitUntilMsf 0,3,861
      subOp_flip
      
;       subOp_waitUntilMsf 0,5,157
      subOp_waitUntilMsf 0,6,191
      subOp_off
      
      ; "na, nani, are"
      subOp_waitUntilMsf 0,11,034
      subOp_incAndFinalize "out/script/scene/v003-sub_4.bin"
      subOp_waitUntilMsf 0,11,234
      subOp_flip
      
      subOp_waitUntilMsf 0,12,868
      subOp_off
      
      ; "ko, kousoku ihan"
      subOp_waitUntilMsf 0,13,758
      subOp_incAndFinalize "out/script/scene/v003-sub_5.bin"
      subOp_waitUntilMsf 0,13,958
      subOp_flip
      
      subOp_waitUntilMsf 0,16,357
      subOp_off
      
      ; "ikitete yokatta"
      subOp_waitUntilMsf 0,19,478
      subOp_incAndFinalize "out/script/scene/v003-sub_6.bin"
      subOp_waitUntilMsf 0,19,678
      subOp_flip
      
      subOp_waitUntilMsf 0,20,(819-000)
      subOp_off
      
;       subOp_waitForCounter V003_fadeOutCounter,5
;       subOp_changePaletteImmed 3
;       subOp_writeByte V003_forcePaletteRefreshFlag,0x01
;       subOp_break
;       
;       subOp_waitUntilMsf 0,13,832
;       subOp_off
;       
;       subOp_setPalette 3
;       
;       ; "kyou wa yoku"
;       subOp_waitUntilMsf 0,14,085
;       subOp_incAndFinalize "out/script/scene/V003-sub_1.bin"
;       subOp_waitUntilMsf 0,14,585
;       subOp_flip
;       
;       subOp_waitUntilMsf 0,16,654
;       subOp_off
      
      ; done
      subOp_break
      dc.b subs_op_terminator
    
    V003_tileAllocList_main:
      subs_makeTileAllocListRange 0xAC00,0xC000
      subs_makeTileAllocListEnd
    
    EVEN
    V003_doSyncUp:
      ; make up work: do nonfunctional fade-out (screen is already black)
      ; that only wastes time
;       jsr 0x200060
      ; ensure audio has actually started
      jsr V003_waitForCdAudioStart
      
      jmp 0x002000B0
;     V003_doSyncUp:
;       ; make up work
;       bset #3,0xFFFFFC01.w
;       ; call original audio wait logic
;       jsr 0x002049FA
;       
;       ; cd audio has started, so increment sync counter
;       addi.w #1,V003_subs_syncCounter
;       
;       ; make up work
;       moveq #0xC,d0
;       jmp 0x00204A12
  CLOSE_FREESPACE
