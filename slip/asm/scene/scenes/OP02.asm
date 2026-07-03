
;===============================================================================
; opening cutscene
;===============================================================================

  OPEN_FILE F_OP02
  
OP02_PlaneABaseAddr equ 0x22792A
OP02_PlaneBBaseAddr equ 0x22992A
OP02_paletteBaseAddr equ 0xFFD000
    
  ;===============================
  ; properly sync scene start to
  ; cd audio start
  ;===============================
  
  ; original game doesn't wait for the cd audio to actually start playing
  ; and instead just does a fixed software delay, which causes problems
  ; in emulators that don't have 100% perfect drive accuracy (hello blastem!)
  
  SECTION_OVERWRITE OP02_syncUp,0x0020047E
    jsr OP02_doSyncUp
    ; length of initial delay before scene
;     move.w #0x50,-(a7)
    move.w #20,-(a7)
  ENDS
    
  ;===============================
  ; stop subtitles at scene end
  ;===============================
  
  SECTION_OVERWRITE OP02_seqEnd,0x0020011E
    jsr OP02_doSeqEnd
  ENDS
  
  OPEN_FREESPACE fs_OP02_eof
    OP02_doSeqEnd:
      ; stop subtitles and everything related to them
      jsr OP02_stopSubtitles
      
      ; make up work
      clr.w 0xFFF800
      rts
  CLOSE_FREESPACE
    
  ;===============================
  ; if cancelled with start,
  ; stop subtitles
  ;===============================
  
  SECTION_OVERWRITE OP02_seqEnd_cancelled,0x0020034C
    jsr OP02_doSeqEnd_cancelled
  ENDS
  
  OPEN_FREESPACE fs_OP02_eof
    OP02_doSeqEnd_cancelled:
      ; stop subtitles and everything related to them
      jsr OP02_stopSubtitles
      
      ; make up work
      lea 0xFFD080,a1
      rts
  CLOSE_FREESPACE
    
  ;===============================
  ; delay at end of each scene
  ;===============================
  
  ; times must be modified to account for additional lag caused by
  ; (i assume) leaving the screen on during loading transitions where
  ; it was previously off
  
OP02_setDelayMod macro addr,time
  SECTION_OVERWRITE OP02_setDelayMod_\@,\addr\
    move.w #(time),-(a7)
  ENDS
  endm
  
OP02_setDelayMod_type2 macro addr,time
  SECTION_OVERWRITE OP02_setDelayMod_type2_\@,\addr\
    move.w #0x35,d0
  ENDS
  endm
  
  ; subscene: pendant flash
  OP02_setDelayMod 0x00200662,(8)
  ; subscene: pan up lip body
  OP02_setDelayMod 0x00200C1C,(8-1)
  ; subscene: pan over lip hands
  OP02_setDelayMod 0x00200EB0,(8-1)
  ; subscene: lip ass
  OP02_setDelayMod 0x002010E4,(8-1)
  ; subscene: lip mouth
  OP02_setDelayMod 0x002013EE,(8-1)
  ; FIXME: changing these two doesn't seem to do anything??
  ; subscene: lip nude nape
;   OP02_setDelayMod_type2 0x0020162E,(0x35-5)
  ; subscene: lip nude right
;   OP02_setDelayMod_type2 0x002017CE,(0x35-10)
  ; subscene: lip shake
;   OP02_setDelayMod 0x00201B34,(0xA-8)
  SECTION_OVERWRITE OP02_setDelayMod_lipShake,0x00201B34
    jmp 0x00201B44
  ENDS
  ; subscene: lip bubble + title overlay
  OP02_setDelayMod 0x00202C46,(0x78)
  ; subscene: lip nude x5
  OP02_setDelayMod 0x00204810,(0x32-4)
  ; subscene: lip food
  OP02_setDelayMod 0x00204DBC,(0x14-4)
  ; subscene: lip + isabella
  OP02_setDelayMod 0x002050AA,(0x28-4)
  ; subscene: isabella lightning
  ; (none)
  ; subscene: lip looking at hands
  OP02_setDelayMod 0x00206708,(0x14-4)
  ; subscene: lip+isabella+schoolkids
  OP02_setDelayMod 0x00206F74,(0x20-4)
  ; subscene: lip flying
  ; NOTE: very coarse-grained, probably shouldn't be changed
;   OP02_setDelayMod_type2 0x00207F4A,(0x1D)
  ; subscene: lip bubble + title overlay repeat
  OP02_setDelayMod 0x00202C84,(0xE6)
    
  ;===============================
  ; correctly clear old sprites
  ; and occlude bottom of
  ; screen for first frame of
  ; lip looking at hands
  ;===============================
  
;   SECTION_OVERWRITE OP02_lipLookHands_initFix,0x00206684
; ;     jsr 0x2087D2
; ;     bsr.w OP02_resetSpriteTable_type1
; ;     bsr.w OP02_finishSpriteTable_type1
;     ; reset sprite table before showing first frame
;     bsr.w OP02_resetSpriteTable_type1
;     jsr 0x2087D2
;     bsr.w OP02_finishSpriteTable_type1
;   ENDS
  
;   SECTION_OVERWRITE OP02_lipLookHands_initFix,0x00206684
;     jmp OP02_lipLookHands_initFix2
;   ENDS
;   
;   OPEN_FREESPACE fs_OP02_eof
;     OP02_lipLookHands_initFix2:
;       ; remove old sprites
;       jsr OP02_resetSpriteTable_type1
;       
;       ; add occlusion sprites
;       lea 0x20681A,a1
;       move.w #0xA0,d0
;       move.w #0x44,d1
;       jsr 0x208E5A
;       
;       ; finish sprite table and display frame
;       jsr 0x2087D2
;   CLOSE_FREESPACE
  
  SECTION_OVERWRITE OP02_lipLookHands_initFix,0x00206684
;    jsr finishSpriteTableAndEnableDisplay [0x2087D2]
    nop
    nop
    nop
  ENDS
  
  SECTION_OVERWRITE OP02_lipLookHands_initFix2,0x0020668E
;    BSR      *+0x2960 [finishSpriteTable? [0x208FEE]]
    nop
    nop
  ENDS
  
  SECTION_OVERWRITE OP02_lipLookHands_initFix3,0x0020669A
    jsr OP02_lipLookHands_initFix4
  ENDS
  
  OPEN_FREESPACE fs_OP02_eof
    OP02_lipLookHands_initFix4:
      ; remove old sprites
;       jsr OP02_resetSpriteTable_type1
      
      ; add occlusion sprites
      lea 0x20681A,a1
      move.w #0xA0,d0
      move.w #0x44,d1
      jsr 0x208E5A
      
      ; finish sprite table and display frame
      jmp 0x2087D2
  CLOSE_FREESPACE
    
  ;===============================
  ; init scroll table in
  ; isabella lightning scene
  ;===============================
  
  ; the hscroll table area was used for subtitle graphics and needs
  ; to be cleared before use, or scrolling will be glitched on the
  ; first frame of the scene
  
  SECTION_OVERWRITE OP02_isabellaLightning_scrollFix,0x00205796
    jsr OP02_isabellaLightning_scrollFix2
  ENDS
  
  OPEN_FREESPACE fs_OP02_eof
    OP02_isabellaLightning_scrollFix2:
      ; finish frame
;      jsr 0x2087D2
      ; don't finish frame, just wait
;       jmp 0x20033A

;       move.w #0,0x22D0AA
;       move.w #0,0x22D0AC
;       bset #7,0xFFFC02
      
      ; screw it, just clear the hscroll memory so there are no issues
      lea vdp_dataPort,a0
      START_VRAM_WRITE 0xBC00,a0
      move.w #((0x400/4)-1),d0
      clr.l d1
      @loop:
        move.l d1,(a0)
        dbf d0,@loop
      
      jmp 0x2087D2
  CLOSE_FREESPACE
    
  ;===============================
  ; reduce sprites in occlusion
  ; obj for isabella lightning
  ; scene
  ;===============================
  
  ; this scene crops the entire bottom part of the screen instead of
  ; just the necessary bit, exceeding the tiles-per-line limit if subtitles
  ; are also used, so remove unneeded sprites to prevent this
  
;   SECTION_OVERWRITE OP02_isabellaLightning_occlusionFix,0x206290
  SECTION_OVERWRITE OP02_isabellaLightning_occlusionFix,0x2062C8
;     dc.w 0xFFF8,0x00F4,0x0F00,0x8188
    dc.w 0x0018,0x00F4,0x0F00,0x8188
    dc.w 0x0038,0x00F4,0x0F00,0x8188
    dc.w 0x0058,0x00F4,0x0F00,0x8188
    dc.w 0x0078,0x00F4,0x0F00,0x8188
    dc.w 0x0098,0x00F4,0x0F00,0x8188
    dc.w 0x00B8,0x00F4,0x8F00,0x8188
  ENDS
    
  ;===============================
  ; fix 1-frame glitch during
  ; isabella lightning
  ;===============================
  
  ; this is just a silly mistake: the original game overwrites the tilemap,
  ; then sends the graphics that are needed to display that tilemap,
  ; causing minor glitches as the screen starts to be displayed before all
  ; the needed graphics are in vram.
  ; reversing the order of the operations fixes this.
  
  SECTION_OVERWRITE OP02_isabellaLightning_tilemapOverwriteFix,0x20584E
;     ; send tilemap
;     bsr 0x2060F4
;     jsr OP02_finishSpriteTable_type1
;     ; send graphics
;     bsr 0x20601C
    ; send graphics
    bsr 0x20601C
    ; send tilemap
    bsr 0x2060F4
    jsr OP02_finishSpriteTable_type1
  ENDS
    
  ;===============================
  ; fix original-game bug causing
  ; sprite table to get flooded
  ; during lip looking at hands
  ;===============================
  
  SECTION_OVERWRITE OP02_lipLookHands_objAddFix,0x002066EA
    jmp OP02_lipLookHands_objAddFix2
  ENDS
  
  OPEN_FREESPACE fs_OP02_eof
    OP02_lipLookHands_objAddFix2:
      ; reset sprite table.
      ; original game neglects to do this and floods the table with
      ; redundant copies of the bottom-screen occlusion sprites.
      jsr OP02_resetSpriteTable_type1
      
      ; make up work
      lea 0x20681A,a1
      move.w #0xA0,d0
      move.w #0x44,d1
;       jsr 0x208E5A
      jmp 0x002066F8
  CLOSE_FREESPACE
    
  ;===============================
  ; correct fade in school scene
  ;===============================
  
  ; we're using isabella's palette (line 1) for the subtitles, but need it to
  ; fade out at the end of the scene.
  ; only 2 pixels of her sprite actually use white, so we generate a
  ; "cover" sprite using palette 0 and patch it over the affected areas,
  ; so they correctly fade.
  
  SECTION_OVERWRITE OP02_schoolFadeFix,0x00206EAA
    jmp OP02_schoolFadeFix2
  ENDS
  
  OPEN_FREESPACE fs_OP02_eof
    OP02_schoolFadeFix2:
      lea vdp_dataPort,a0
      START_VRAM_WRITE 0x8000,a0
      move.l #0xF0000000,(a0)
      move.l #0x00000000,(a0)
      move.l #0x00000000,(a0)
      move.l #0x00000000,(a0)
      move.l #0x00000000,(a0)
      move.l #0x00000000,(a0)
      move.l #0x00000000,(a0)
      move.l #0x00000000,(a0)
      
      lea OP02_isabellaEyeCoverObj1,a1
      ; x-offset
      move.w 0x2087CE,d0
      ; y-offset
      move.w 0x2087D0,d1
      jsr 0x208E5A
      
      lea OP02_isabellaEyeCoverObj2,a1
      move.w 0x2087CE,d0
      move.w 0x2087D0,d1
      jsr 0x208E5A
      
      ; make up work: add isabella obj
      lea 0x207E08,a1
      jmp 0x00206EB0
    
    OP02_isabellaEyeCoverObj1:
      ; x
      dc.w 0x0062+8
      ; y
      dc.w 0x006A+25
      ; size + dummy link + end-of-list flag (bit 15)
      dc.w 0x8000
      ; flags
      dc.w 0x8400
    
    OP02_isabellaEyeCoverObj2:
      ; x
      dc.w 0x0062+8+9
      ; y
      dc.w 0x006A+25
      ; size + dummy link + end-of-list flag (bit 15)
      dc.w 0x8000
      ; flags
      dc.w 0x8400
  CLOSE_FREESPACE
    
  ;===============================
  ; 
  ;===============================
  
  ; don't turn palette on before sprites are added
  
  SECTION_OVERWRITE OP02_lipFlyFix,0x00207F44
    nop
    nop
    nop
  ENDS
  
;   OPEN_FREESPACE fs_OP02_eof
;     OP02_lipFlyFix2:
;   CLOSE_FREESPACE
    
  ;===============================
  ; don't oversend tilemap during
  ; lip shake scene
  ;===============================
  
  SECTION_OVERWRITE OP02_lipShakeFix,0x00202064
    ; send 3 rows fewer to avoid putting garbage on screen
;     move.w #0x1FF,d0
    move.w #0x1DF,d0
  ENDS
    
  ;===============================
  ; use new logo
  ;===============================
  
  SECTION_OVERWRITE OP02_newLogo1,0x002039EC
    jmp OP02_newLogo2
  ENDS
  
  OPEN_FREESPACE fs_OP02_eof
    OP02_newLogo2:
      ; make up work: load final animation frame + old logo graphics
      movea.l 0x2042E6,a0
      move.l #0x54400001,(a5)
      move.w #0x86F,d0
      jsr 0x002039FC
      
      ; need more room for new logo graphics, so shove them somewhere else
      lea OP02_newLogoGrp,a0
;       move.l #0x54400001,(a5)
      START_VRAM_WRITE 0x2000,a6
      move.w #((OP02_newLogoGrp_end-OP02_newLogoGrp)/4)-1,d0
;       movea.l 0x2042E6,A0
;       move.l #0x54400001,(a5)
;       MOVE.W   #0x86F,D0
      jmp 0x002039FC
    
    INCBIN_WITH_LABELS "out/rsrc/op_logo_grp.bin",OP02_newLogoGrp
    INCBIN_WITH_LABELS "out/rsrc/op_logo_sprites.bin",OP02_newLogoSprites
  CLOSE_FREESPACE
  
  SECTION_OVERWRITE OP02_newLogoSpritePatch1,0x00202C2E
    lea OP02_newLogoSprites,a1
  ENDS
  
  SECTION_OVERWRITE OP02_newLogoSpritePatch2,0x00202C6C
    lea OP02_newLogoSprites,a1
  ENDS
    
  ;===============================
  ; fade-out counter
  ;===============================
  
  SECTION_OVERWRITE OP02_doFadeOutCount,0x00200396
    jmp OP02_doFadeOutCount2
  ENDS
  
  OPEN_FREESPACE fs_OP02_eof
    OP02_doFadeOutCount2:
      ; make up work: do fade
      lea 0xFFD080,a1
      jsr 0x0020039C
      
      tst.b OP02_forcePlaneARefreshAtNextFadeEnd
      beq.s @noPlaneA
        move.b #1,OP02_forcePlaneARefreshFlag
        clr.b OP02_forcePlaneARefreshAtNextFadeEnd
      @noPlaneA:
      
      tst.b OP02_forcePlaneBRefreshAtNextFadeEnd
      beq.s @noPlaneB
        move.b #1,OP02_forcePlaneBRefreshFlag
        clr.b OP02_forcePlaneBRefreshAtNextFadeEnd
      @noPlaneB:
      
      ; increment counter
      addq.b #1,OP02_fadeOutCounter
      rts
    
    OP02_fadeOutCounter:
      dc.b 0x00
    OP02_forcePaletteRefreshFlag:
      dc.b 0x00
    OP02_forcePlaneARefreshFlag:
      dc.b 0x00
    OP02_forcePlaneBRefreshFlag:
      dc.b 0x00
    OP02_forcePlaneARefreshAtNextFadeEnd:
      dc.b 0x00
    OP02_forcePlaneBRefreshAtNextFadeEnd:
      dc.b 0x00
    EVEN
  CLOSE_FREESPACE
    
  ;===============================
  ; subtitles
  ;===============================
  
  OPEN_FREESPACE fs_OP02_eof
    OP02_subtitleScript:
      subs_resetTimescale
      ; apply compensation for whatever is causing missed vsync updates
      ; and making the timing lag.
      ; maybe some large dmas are happening between scenes?
      ; i don't see anywhere the game disables interrupts for long enough
      ; to matter...
      subs_setTimescale 9950
      
      subOp_setTileAllocList OP02_tileAllocList_main
      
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
      
;       incbin "out/script/scene/op02-sub_0.bin"
;       dc.b subs_op_finalize
;       incbin "out/script/scene/op02-sub_1.bin"
;       dc.b subs_op_finalize
      ; "li la lu lu   la li lu lu"
      subOp_incAndFinalize "out/script/scene/op02-sub_0.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_1.bin"
      ; wait for start of cd audio
;       dc.b subs_op_waitForFrameCounter
;         dc.w 249
      subOp_waitUntilMsf 0,6,462
      subOp_flip
      
;       subOp_waitUntilMsf 0,8,896
;       incbin "out/script/scene/op02-sub_2.bin"
;       dc.b subs_op_finalize
;       incbin "out/script/scene/op02-sub_3.bin"
;       dc.b subs_op_finalize
      ; "li la lu lu   lippu"
      subOp_incAndFinalize "out/script/scene/op02-sub_2.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_3.bin"
;       dc.b subs_op_waitForFrameCounter
;         dc.w 381
      subOp_waitUntilMsf 0,9,(896-50)
      subOp_flip
      
      ; "li la lu lu   la li lu lu"
      subOp_incAndFinalize "out/script/scene/op02-sub_0.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_1.bin"
      subOp_waitUntilMsf 0,13,(304-50)
      subOp_flip
      
      ; "li la lu lu   lippu"
      subOp_incAndFinalize "out/script/scene/op02-sub_2.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_3.bin"
      subOp_waitUntilMsf 0,16,(735-120)
      subOp_flip
      
      ; non-sorted list, do not adopt
      subOp_setTileAllocList OP02_tileAllocList_alt1
      
      subOp_setPalette 3
      subOp_setFgColor 0xF
      subOp_setBgColor 0x1
      
      ; "lippu wa mahou no"
;       subOp_waitUntilMsf 0,18,735
      subOp_incAndFinalize "out/script/scene/op02-sub_8.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_9.bin"
      subOp_waitUntilMsf 0,20,(566-70)
      subOp_flip
      
      ; "lippu lippu"
;       subOp_waitUntilMsf 0,24,947
      subOp_incAndFinalize "out/script/scene/op02-sub_10.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_11.bin"
      subOp_waitUntilMsf 0,26,(947-120)
      subOp_flip
      
      subOp_waitUntilMsf 0,32,613
      subOp_off
      
      subOp_adoptTileAllocList OP02_tileAllocList_main
      
      subOp_setPalette 1
;       subOp_setFgColor 0xF
;       subOp_setBgColor 0x1
      
      ; "toshigoro da mono"
      subOp_incAndFinalize "out/script/scene/op02-sub_12.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_13.bin"
      subOp_waitUntilMsf 0,37,(534-100)
      subOp_flip
      ; wait for fade-out to complete, then flip to alternate palette
      ; that doesn't conflict with the fade-in
      subOp_setPalette 3
      subOp_setFgColor 0xD
      subOp_setBgColor 0xE
      subOp_incAndFinalize "out/script/scene/op02-sub_12.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_13.bin"
      subOp_waitForCounter OP02_fadeOutCounter,7
      ; reset the previous font foreground color, which was forced to white
      ; during the fade-out, to black, so it won't show during the fade-in
;       subOp_writeByte (0xFFD000+(1*0x20)+(2*0x01)+0),0x00
;       subOp_writeByte (0xFFD000+(1*0x20)+(2*0x01)+1),0x00
      subOp_writeByte (0xFFD000+(1*0x20)+(2*0x0F)+0),0x00
      subOp_writeByte (0xFFD000+(1*0x20)+(2*0x0F)+1),0x00
;       subOp_writeByte (0xFFD000+(3*0x20)+(2*0x0D)+0),0x0E
;       subOp_writeByte (0xFFD000+(3*0x20)+(2*0x0D)+1),0xEE
;       subOp_writeByte (0xFFD000+(3*0x20)+(2*0x0E)+0),0x00
;       subOp_writeByte (0xFFD000+(3*0x20)+(2*0x0E)+1),0x00
      subOp_writeByte OP02_forcePaletteRefreshFlag,0x01
      subOp_flip

;       subOp_waitUntilMsf 0,37,534
;       subOp_flip
      
;       subOp_setPalette 3
;       subOp_setFgColor 0xF
;       subOp_setBgColor 0x1
      
      ; "nayamigoto nado"
      ; NOTE: since we have to wait for the fade-out to complete before starting
      ; on this line, we actually can't render it fast enough to hit the target
      ; flip time, so it's very slightly late compared to other lines.
      ; i'm willing to make this sacrifice to escape lip-lip hell.
      ; ...aaaaaaaaaaaah, no i'm not!!
      ; ENGAGE TURBO!!
      subOp_writeWord OP02_subs_maxLiteralsPerIteration,(subs_defaultMaxLiteralsPerIteration+4)
      subOp_writeWord OP02_subs_maxIterationsPerLineFlush,(subs_defaultMaxIterationsPerLineFlush+1)
        subOp_incAndFinalize "out/script/scene/op02-sub_14.bin"
        subOp_incAndFinalize "out/script/scene/op02-sub_15.bin"
  ;       subOp_waitUntilMsf 0,42,398
  ;       subOp_changePaletteImmed 1
        subOp_waitUntilMsf 0,44,(398-75)
        subOp_flip
      subOp_writeWord OP02_subs_maxLiteralsPerIteration,(subs_defaultMaxLiteralsPerIteration)
      subOp_writeWord OP02_subs_maxIterationsPerLineFlush,(subs_defaultMaxIterationsPerLineFlush)
      
      ; rewrite using provided white/black in palette 1
      subOp_setPalette 1
      subOp_setFgColor 0xF
      subOp_setBgColor 0x1
      subOp_incAndFinalize "out/script/scene/op02-sub_14.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_15.bin"
;       subOp_waitUntilMsf 0,44,(398+100)
      subOp_flip
      
      ; restore colors we overwrote during the fade-in
      subOp_writeByte (0xFFD000+(3*0x20)+(2*0x0D)+0),0x00
      subOp_writeByte (0xFFD000+(3*0x20)+(2*0x0D)+1),0x0E
      subOp_writeByte (0xFFD000+(3*0x20)+(2*0x0E)+0),0x00
      subOp_writeByte (0xFFD000+(3*0x20)+(2*0x0E)+1),0x08
      subOp_writeByte OP02_forcePaletteRefreshFlag,0x01
      subOp_break
      
;       subOp_waitUntilMsf 0,45,398
;       subOp_changePaletteImmed 1
      
      subOp_adoptTileAllocList OP02_tileAllocList_isabella1
      
      ; rewrite previous content at position that will be compatible
      ; with the next scene
;       subOp_waitUntilMsf 0,49,282
      subOp_incAndFinalize "out/script/scene/op02-sub_14.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_15.bin"
      ; plane B size = 0x800 words
;       subOp_writeByte planeBSize,0x08
      ; HACK: reduce plane B transfer size in next routine, allowing us
      ; to use the unseen bottom half to store subtitle graphics
      subOp_writeByte (OP02_sceneResetRoutines_1+(0x002089D8-0x00208978)+2),0x08
      
      subOp_flip
      
;       subOp_waitForCounter OP02_fadeOutCounter,8
      ; "mainichi deau"
      subOp_incAndFinalize "out/script/scene/op02-sub_16.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_17.bin"
      subOp_waitUntilMsf 0,50,282
      subOp_changePaletteImmed 3
      subOp_writeByte OP02_forcePaletteRefreshFlag,0x01
      subOp_break
      
;       subOp_fillWord OP02_PlaneABaseAddr+0x0000,0x0000,0x800
;       subOp_break
;       subOp_fillWord OP02_PlaneABaseAddr+0x1000,0x0000,0x800
;       subOp_break
      
      subOp_fillWord OP02_PlaneBBaseAddr+0x0000,0x0000,0x800
      subOp_break
      subOp_fillWord OP02_PlaneBBaseAddr+0x1000,0x0000,0x800
      subOp_break
      
      subOp_writeByte OP02_forcePlaneBRefreshAtNextFadeEnd,0x01
      subOp_waitForCounter OP02_fadeOutCounter,8
;       subOp_writeByte OP02_forcePlaneARefreshFlag,0x01
;       subOp_writeByte OP02_forcePlaneBRefreshFlag,0x01
;       subOp_changePaletteImmed 1
;       subOp_writeByte (0xFFD000+(3*0x20)+(2*0x0F)+0),0x00
;       subOp_writeByte (0xFFD000+(3*0x20)+(2*0x0F)+1),0x00
;       subOp_writeByte OP02_forcePaletteRefreshFlag,0x01
      subOp_waitUntilMsf 0,51,(282-100)
      subOp_flip
      
      subOp_setTileAllocList OP02_tileAllocList_isabella2
      
      ; plane B size = 0x1000 words
;       subOp_writeByte planeBSize,0x10
      ; undo previous hack
      subOp_writeByte (OP02_sceneResetRoutines_1+(0x002089D8-0x00208978)+2),0x10
      
      subOp_setPalette 1
      
      ; "kuyokuyo shiteru"
      subOp_incAndFinalize "out/script/scene/op02-sub_18.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_19.bin"
      ; switch to disused lip palette for fade
      subOp_waitUntilMsf 0,57,282
      subOp_changePaletteImmed 1
;       subOp_writeByte OP02_forcePaletteRefreshFlag,0x01
      subOp_waitUntilMsf 0,58,(119-100)
      subOp_flip
      
      subOp_waitForCounter OP02_fadeOutCounter,9
      subOp_changePaletteImmed 3
      subOp_writeByte OP02_forcePaletteRefreshFlag,0x01
      
      subOp_waitUntilMsf 1,3,(696-350)
      subOp_off
      
      subOp_setTileAllocList OP02_tileAllocList_semifinal
      
      ; "aa sekai no doko ka"
      subOp_incAndFinalize "out/script/scene/op02-sub_20.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_21.bin"
      subOp_waitUntilMsf 1,4,763
      subOp_flip
      
      ; "mekurumeku tokimeki"
      subOp_incAndFinalize "out/script/scene/op02-sub_22.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_23.bin"
      subOp_waitUntilMsf 1,10,943
      subOp_flip
      
      subOp_waitUntilMsf 1,17,(398-200)
      subOp_off
      
      subOp_setPalette 1
      subOp_setFgColor 0xF
      subOp_setBgColor 0x1
      
      ; "li la lu lu   la li lu lu"
      subOp_incAndFinalize "out/script/scene/op02-sub_0.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_1.bin"
      subOp_waitUntilMsf 1,18,(470-100)
      subOp_flip
      
      subOp_adoptTileAllocList OP02_tileAllocList_main
      
      ; "li la lu lu   lippu"
      subOp_incAndFinalize "out/script/scene/op02-sub_2.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_3.bin"
      subOp_waitUntilMsf 1,21,(918-100)
      subOp_flip
      
      ; non-sorted list, do not adopt
      subOp_setTileAllocList OP02_tileAllocList_alt1
      
      subOp_setPalette 3
      subOp_setFgColor 0xF
      subOp_setBgColor 0x1
      
      ; "lippu wa mahou no"
      subOp_incAndFinalize "out/script/scene/op02-sub_8.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_9.bin"
      subOp_waitUntilMsf 1,25,779
      subOp_flip
      
      ; "lippu lippu"
      subOp_incAndFinalize "out/script/scene/op02-sub_10.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_11.bin"
      subOp_waitUntilMsf 1,32,(160-100)
      subOp_flip
      
      subOp_waitUntilMsf 1,37,363
      subOp_off
      
      subOp_adoptTileAllocList OP02_tileAllocList_main
      
      subOp_waitUntilMsf 1,39,231
      
      ; "atashi lip!"
      subOp_incAndFinalize "out/script/scene/op02-sub_32.bin"
      subOp_waitUntilMsf 1,40,231
      subOp_flip
      
      ; "tsurai koto ya"
      subOp_incAndFinalize "out/script/scene/op02-sub_33.bin"
      subOp_waitUntilMsf 1,43,199
      subOp_flip
      
      ; "atashi makenai!"
      subOp_incAndFinalize "out/script/scene/op02-sub_34.bin"
      subOp_waitUntilMsf 1,46,113
      subOp_flip
      
      ; "datte, onna no ko"
      subOp_incAndFinalize "out/script/scene/op02-sub_35.bin"
      subOp_waitUntilMsf 1,47,628
      subOp_flip
      
      subOp_waitUntilMsf 1,49,793
      subOp_off
      ; HACK: if the end-of-scene op is processed before the sprite refresh
      ; to turn off the last subtitle has occurred, the force-refresh logic
      ; is skipped (since the subtitle engine is flagged as off).
      ; delay here to ensure it actually happens.
;       subOp_waitUntilMsf 1,50,793
      subOp_break
      
      ; done
      dc.b subs_op_terminator
    
    OP02_tileAllocList_main:
;       dc.b 0xA0,0xA1,0xA2,0xA3,0xA4,0xA5,0xA6,0xA7,0xA8,0xA9,0xAA,0xAB,0xAC,0xAD,0xAE,0xAF
;       dc.b 0xFF,0xFF
      subs_makeTileAllocListRange 0x9000,0xA800
      subs_makeTileAllocListEnd
    
    ; NOTE: non-sorted
    OP02_tileAllocList_alt1:
      subs_makeTileAllocListRange 0xA800,0xB800
      subs_makeTileAllocListRange 0x0200,0x1200
      subs_makeTileAllocListEnd
    
;     OP02_tileAllocList_alt2:
;       subs_makeTileAllocListRange 0xA000,0xB800
;       subs_makeTileAllocListEnd
     
;     OP02_tileAllocList_isabella1:
;       subs_makeTileAllocListRange 0xAD00,0xB800
;       subs_makeTileAllocListRange 0xF400,0x10000
;       subs_makeTileAllocListEnd
    
    OP02_tileAllocList_isabella1:
      subs_makeTileAllocListRange 0xAB00,0xB800
      subs_makeTileAllocListRange 0xBB00,0xBC00
      subs_makeTileAllocListRange 0xBD00,0xC000
;       subs_makeTileAllocListRange 0xDE00,0xE000
      subs_makeTileAllocListRange 0xFA00,0xFC00
      subs_makeTileAllocListEnd
    
;     OP02_tileAllocList_isabella2:
;       subs_makeTileAllocListRange 0xAD00,0xB800
;       subs_makeTileAllocListRange 0xBB00,0xBC00
;       subs_makeTileAllocListRange 0xDE00,0xE000
;       subs_makeTileAllocListRange 0xF700,0xFC00
;       subs_makeTileAllocListEnd
    
    ; NOTE: non-sorted
    OP02_tileAllocList_isabella2:
      subs_makeTileAllocListRange 0xF700,0xFA00
      subs_makeTileAllocListRange 0xAD00,0xB800
      subs_makeTileAllocListRange 0xBB00,0xBC00
      subs_makeTileAllocListRange 0xDE00,0xE000
      subs_makeTileAllocListRange 0xFA00,0xFC00
      subs_makeTileAllocListEnd
    
    OP02_tileAllocList_semifinal:
      subs_makeTileAllocListRange 0xA400,0xB800
      subs_makeTileAllocListRange 0xBB00,0xBC00
      subs_makeTileAllocListRange 0xBD00,0xC000
      subs_makeTileAllocListEnd
    
;     OP02_tileAllocList_isabella3:
;       subs_makeTileAllocListRange 0xAB00,0xB800
;       subs_makeTileAllocListRange 0xBB00,0xBC00
;       subs_makeTileAllocListRange 0xBD00,0xC000
;       subs_makeTileAllocListRange 0xF700,0xFC00
;       subs_makeTileAllocListEnd
    
;     OP02_tileAllocList_main:
;       subs_makeTileAllocListRange 0xA000,0xB800
;       subs_makeTileAllocListEnd
    
    EVEN
    OP02_doSyncUp:
      jsr OP02_waitForCdAudioStart
      ; make up work
      move.w #0x64,0x22D738
      rts
  CLOSE_FREESPACE

  OPEN_FREESPACE fs_OP02_eof
    ; HACK: anti-blastem measures
    rept 0x2000
      dc.b 0
    endr
  CLOSE_FREESPACE
