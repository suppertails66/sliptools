
;===============================================================================
; human world ending
;===============================================================================

  OPEN_FILE F_V005
  
  ;===============================
  ; set sync flag once cd audio
  ; is started
  ;===============================
  
  SECTION_OVERWRITE V005_syncUp1,0x00200028
    jmp V005_doSyncUp
  ENDS
  
  ;===============================
  ; protect vram copy loops
  ;===============================
  
V005_makeProtectedVramCopy macro injectPoint,vdpCmd,size
  SECTION_OVERWRITE V005_makeProtectedVramCopy_inject_\@,\injectPoint\
    jmp V005_makeProtectedVramCopy_sub_\@
  ENDS
  
  OPEN_FREESPACE fs_V005_eof
    V005_makeProtectedVramCopy_sub_\@:
      move.b #1,V005_subs_inhibitVdpSend
      
      move.l #\vdpCmd\,(a5)
      move.w #\size\,d0
      @loop:
        move.l (a0)+,(a6)
        dbf d0,@loop
      
      clr.b V005_subs_inhibitVdpSend
      jmp \injectPoint\+(0x0020034C-0x0020033C)
  CLOSE_FREESPACE
  endm
  
  V005_makeProtectedVramCopy 0x0020033C,0x5E800000,0xC0F
  V005_makeProtectedVramCopy 0x002003BC,0x5E800001,0x9AF
  V005_makeProtectedVramCopy 0x0020043C,0x5E800000,0xA3F
  V005_makeProtectedVramCopy 0x002004BC,0x5E800001,0xABF
  V005_makeProtectedVramCopy 0x0020053C,0x5E800000,0x9BF
  V005_makeProtectedVramCopy 0x002005BC,0x5E800001,0xA8F
  
  ;===============================
  ; prevent glitches during
  ; transition to final scene
  ; with screen on
  ;===============================
  
  SECTION_OVERWRITE V005_endScene1,0x0020068E
    jmp V005_endScene2
  ENDS
  
  OPEN_FREESPACE fs_V005_eof
    V005_endScene2:
      ; clear palette refresh flag
      bclr #vsyncActionFlags_bit_sendPalettes,vsyncActionFlags
      ; make up work
      bset #vsyncReadyFlags_bit_triggerVdpSend,vsyncReadyFlags
      ; send everything else that's pending
      BIOS_WAIT_FRAME
      
      ; make up work: send palette
      bset #vsyncActionFlags_bit_sendPalettes,vsyncActionFlags
      bset #vsyncReadyFlags_bit_triggerVdpSend,vsyncReadyFlags
      jmp 0x00200696
  CLOSE_FREESPACE
    
  ;===============================
  ; fade-out counter
  ;===============================
  
  SECTION_OVERWRITE V005_doFadeOutCount,0x002008BC
    jmp V005_doFadeOutCount2
  ENDS
  
  OPEN_FREESPACE fs_V005_eof
    V005_doFadeOutCount2:
      ; make up work: do fade
      lea 0xFFD080,a1
      jsr 0x002008C2
      
;       tst.b V005_forcePlaneARefreshAtNextFadeEnd
;       beq.s @noPlaneA
;         move.b #1,V005_forcePlaneARefreshFlag
;         clr.b V005_forcePlaneARefreshAtNextFadeEnd
;       @noPlaneA:
;       
;       tst.b V005_forcePlaneBRefreshAtNextFadeEnd
;       beq.s @noPlaneB
;         move.b #1,V005_forcePlaneBRefreshFlag
;         clr.b V005_forcePlaneBRefreshAtNextFadeEnd
;       @noPlaneB:
      
      ; increment counter
      addq.b #1,V005_fadeOutCounter
      rts
    
    V005_fadeOutCounter:
      dc.b 0x00
    V005_forcePaletteRefreshFlag:
      dc.b 0x00
;     V005_forcePlaneARefreshFlag:
;       dc.b 0x00
;     V005_forcePlaneBRefreshFlag:
;       dc.b 0x00
;     V005_forcePlaneARefreshAtNextFadeEnd:
;       dc.b 0x00
;     V005_forcePlaneBRefreshAtNextFadeEnd:
;       dc.b 0x00
    EVEN
  CLOSE_FREESPACE
    
  ;===============================
  ; subtitles
  ;===============================
  
  OPEN_FREESPACE fs_V005_eof
    V005_subtitleScript:
      subs_resetTimescale
;       subs_setTimescale 9950
      
      subOp_setTileAllocList V005_tileAllocList_main
      
;       dc.b subs_op_waitForSyncCounter
;         dc.w 1
      subOp_waitForSyncCounter 1
        
;       dc.b subs_op_setPalette
;         dc.b 0x03
;       dc.b subs_op_setFgColor
;         dc.b 0x0F
;       dc.b subs_op_setBgColor
;         dc.b 0x01
        subOp_setPalette 3
        subOp_setFgColor 0xF
        subOp_setBgColor 0x1
      
      ; "ittekimasu"
      subOp_waitUntilMsf 0,1,712
      subOp_incAndFinalize "out/script/scene/v005-sub_0.bin"
      subOp_waitUntilMsf 0,1,912
      subOp_flip
      
      subOp_waitUntilMsf 0,3,039
      subOp_off
      
        subOp_setPalette 2
      
      ; "watashi, ootake lip"
      subOp_waitUntilMsf 0,5,616
      subOp_incAndFinalize "out/script/scene/v005-sub_1.bin"
      subOp_waitUntilMsf 0,5,816
      subOp_flip
      
      ; "sakuragaoka shougakkou"
      subOp_incAndFinalize "out/script/scene/v005-sub_2.bin"
      subOp_waitUntilMsf 0,8,107
      subOp_flip
      
      subOp_waitUntilMsf 0,10,417
;       subOp_off
      
      ; HACK: write blank dummy line here to force the colors in palette line
      ; 3 to get overwritten, while also not displaying any content so the
      ; incorrect palette that would otherwise be shown for a frame is hidden
      subOp_setPalette 3
      subOp_incAndFinalize "out/script/scene/v005-sub_8.bin"
      subOp_flip
      subOp_writeByte V005_forcePaletteRefreshFlag,0x01
      
      ; "kore kara, watashi no"
      subOp_incAndFinalize "out/script/scene/v005-sub_3.bin"
      subOp_waitUntilMsf 0,11,408
      subOp_flip
      
;       subOp_waitForCounter V005_fadeOutCounter,2
;         subOp_setPalette 3
;         subOp_changePaletteImmed 3
      
      subOp_waitUntilMsf 0,16,158
      subOp_off
      
      ; "tokidoki, mahou wo"
      subOp_waitUntilMsf 0,16,549
      subOp_incAndFinalize "out/script/scene/v005-sub_4.bin"
      subOp_waitUntilMsf 0,16,949
      subOp_flip
      
      subOp_waitUntilMsf 0,20,040
      subOp_off
      
      ; "ningenkai no minasan"
      subOp_waitUntilMsf 0,21,451
      subOp_incAndFinalize "out/script/scene/v005-sub_5.bin"
      subOp_waitUntilMsf 0,21,851
      subOp_flip
      
      subOp_waitUntilMsf 0,25,127
      subOp_off
      
;       ; "chuuijikou o hitotsu"
;       subOp_incAndFinalize "out/script/scene/v005-sub_1.bin"
;       subOp_waitUntilMsf 0,3,861
;       subOp_flip
;       
; ;       subOp_waitUntilMsf 0,5,157
;       subOp_waitUntilMsf 0,6,191
;       subOp_off
;       
;       ; "na, nani, are"
;       subOp_waitUntilMsf 0,11,034
;       subOp_incAndFinalize "out/script/scene/v005-sub_4.bin"
;       subOp_waitUntilMsf 0,11,234
;       subOp_flip
;       
;       subOp_waitUntilMsf 0,12,868
;       subOp_off
;       
;       ; "ko, kousoku ihan"
;       subOp_waitUntilMsf 0,13,758
;       subOp_incAndFinalize "out/script/scene/v005-sub_5.bin"
;       subOp_waitUntilMsf 0,13,958
;       subOp_flip
;       
;       subOp_waitUntilMsf 0,16,357
;       subOp_off
;       
;       ; "ikitete yokatta"
;       subOp_waitUntilMsf 0,19,478
;       subOp_incAndFinalize "out/script/scene/v005-sub_6.bin"
;       subOp_waitUntilMsf 0,19,678
;       subOp_flip
;       
;       subOp_waitUntilMsf 0,20,(819-000)
;       subOp_off
      
      ; done
      subOp_break
      dc.b subs_op_terminator
    
    V005_tileAllocList_main:
      subs_makeTileAllocListRange 0xF000,0x10000
      subs_makeTileAllocListEnd
    
    EVEN
    V005_doSyncUp:
      ; ensure audio has actually started
      jsr V005_waitForCdAudioStart
      
      ; make up work: do incredibly dumb software delay loop rather than
      ; actually waiting for the audio to start and syncing to that
;       move.w #0x5A,-(a7)
      move.w #0xA,-(a7)
      @loop:
        moveq #5,d7
        trap #0
        subq.w #1,(a7)
        bne.s @loop
      jmp 0x00200034
;     V005_doSyncUp:
;       ; make up work
;       bset #3,0xFFFFFC01.w
;       ; call original audio wait logic
;       jsr 0x002049FA
;       
;       ; cd audio has started, so increment sync counter
;       addi.w #1,V005_subs_syncCounter
;       
;       ; make up work
;       moveq #0xC,d0
;       jmp 0x00204A12
  CLOSE_FREESPACE
