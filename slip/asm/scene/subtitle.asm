;===============================================================================
; cutscene subtitle engine
;===============================================================================

  ;================================================
  ; macros
  ;================================================

; this code has to be in a macro for technical reasons (assembler will hang
; if a loop directly contains an embedded loop, but not if a loop calls a
; macro that contains a loop)
doSpecialRoutineResetLoop macro

routine_arrayIterator = 0
routine_arrayIterator_done = 0
    while (routine_arrayIterator_done == 0)
  
targetRoutine equs "{targetFileId}_sceneResetRoutines_\#routine_arrayIterator"
    
      ;===============================
      ; 
      ;===============================
      
      if !def({targetRoutine})
routine_arrayIterator_done = 1
      else
        SECTION_OVERWRITE {targetRoutine}_inject1,{targetRoutine}+4
          jsr {targetFileId}_sceneResetScreenOffOverride_injection
        ENDS
      endif
    
routine_arrayIterator=routine_arrayIterator+1
  endw
  
  endm
  
doSpecialRoutineResetLoop2 macro

routine_arrayIterator = 0
routine_arrayIterator_done = 0
    while (routine_arrayIterator_done == 0)
  
targetRoutine equs "{targetFileId}_sceneResetRoutines_special_\#routine_arrayIterator"
    
      ;===============================
      ; 
      ;===============================
      
      if !def({targetRoutine})
routine_arrayIterator_done = 1
      else
        SECTION_OVERWRITE {targetRoutine}_inject1,{targetRoutine}+8
          jsr {targetFileId}_sceneResetScreenOffOverride_injection
        ENDS
      endif
    
routine_arrayIterator=routine_arrayIterator+1
  endw
  
  endm

  ;================================================
  ; bios integration
  ;================================================
  
  OPEN_FILE F_BIOS

  ;===============================
  ; static memory
  ;===============================
  
  OPEN_FREESPACE fs_BIOS_eof
    EVEN
    ; address of update routine for current module
    ; (\outPrefix\_subtitleVsyncUpdate)
    subsCallback_update:
    dc.l 0
    ; \outPrefix\_subtitleVsyncUpdate_preStep
    subsCallback_preUpdate:
    dc.l 0
    subsCallback_palOverride:
    dc.l 0
    subsCallback_frameEndOverride:
    dc.l 0
  CLOSE_FREESPACE

  ;===============================
  ; call pre-update routine
  ;===============================
  
  SECTION_OVERWRITE BIOS_newVsyncLogic,0xFFFF062A
    bra.w BIOS_doNewVsyncLogic
  ENDS
  
  OPEN_FREESPACE fs_BIOS_eof
    EVEN
    BIOS_doNewVsyncLogic:
      move.l subsCallback_preUpdate(pc),d0
;       beq.s @noSubsPreUpdate
;         movea.l d0,a0
;         jsr (a0)
;       @noSubsPreUpdate:
      bsr.w callIfNotNull
      
;       move.l subsCallback_update(pc),d0
;       beq.s @noSubsUpdate
;         movea.l d0,a0
;         jsr (a0)
;       @noSubsUpdate:
      
      ; make up work
      bclr #3,0xFFFC01
      bra.w 0xFFFF0632
    
    callIfNotNull:
      beq.s @noSubsUpdate
        movea.l d0,a0
        jsr (a0)
      @noSubsUpdate:
      rts
  CLOSE_FREESPACE

  ;===============================
  ; call update routine
  ;===============================
  
  SECTION_OVERWRITE BIOS_newVsyncLogic2,0xFFFF0638
    bsr.w BIOS_doNewVsyncLogic2
  ENDS
  
  OPEN_FREESPACE fs_BIOS_eof
    EVEN
    BIOS_doNewVsyncLogic2:
      move.l subsCallback_update(pc),d0
;       beq.s @noSubsUpdate
;         movea.l d0,a0
;         jsr (a0)
;       @noSubsUpdate:
      bsr.w callIfNotNull
      
      ; make up work
      bra.w 0xFFFF08B2
  CLOSE_FREESPACE

  ;===============================
  ; call palette update routine
  ;===============================
  
  SECTION_OVERWRITE BIOS_newVsyncLogic3,0xFFFF09C4
    jsr BIOS_doNewVsyncLogic3
  ENDS
  
  OPEN_FREESPACE fs_BIOS_eof
    EVEN
    BIOS_doNewVsyncLogic3:
      move.l subsCallback_palOverride(pc),d0
;       beq.s @noSubsUpdate
;         movea.l d0,a0
;         jsr (a0)
;       @noSubsUpdate:
      bsr.w callIfNotNull
      
      ; make up work
;       movea.l 0xFFFB98,a0
      movea.l paletteTablePointer.w,a0
;       bra.w 0xFFFF09CA
      rts
  CLOSE_FREESPACE

  ;===============================
  ; call frame end routine
  ;===============================
  
  SECTION_OVERWRITE BIOS_subs_frameEnd1,0xFFFF0C4E
    jmp BIOS_subs_doNewFrameEnd1
  ENDS
  
  OPEN_FREESPACE fs_BIOS_eof
    EVEN
    BIOS_subs_doNewFrameEnd1:
;       PUSHREGS d0/a0
;         move.l subsCallback_frameEndOverride(pc),d0
;         bsr.w callIfNotNull
; ;         beq.s @noSubsUpdate
; ;           movea.l d0,a0
; ;           jsr (a0)
; ;         @noSubsUpdate:
;       POPREGS
      
      ; make up work
      @outer:
        PUSHREGS d0/a0
          move.l subsCallback_frameEndOverride(pc),d0
          bsr.w callIfNotNull
        POPREGS
        clr.b 0xFFFFFC00.w
        @inner:
          tst.b 0xFFFFFC00.w
          beq.s @inner
        dbf d0,@outer
      rts
  CLOSE_FREESPACE

  ;================================================
  ; subtitle core injection
  ;================================================
  
  GET_ARRAY_SIZE cutsceneFilesArray
arraySize = retInt
file_arrayIterator = 0
  while (file_arrayIterator<arraySize)
    GET_ARRAY_ELEM_STRING cutsceneFilesArray,\#file_arrayIterator
;     PRINT "{retString}"
targetFileId equs "{retString}"
targetFileRefStr equs "F_{targetFileId}"

    ; DEE2 and DEE3 are subprograms of V002 that are loaded over
    ; the main program at specific points, and have to be specially
    ; handled.
    ; they don't need to do any of the engine loading or have their
    ; own copy of the core code, as that remains loaded (so long as
    ; it was placed in the EOF space, which isn't overwritten with
    ; the new program).
    ; they do, however, need to have code for things like sprite
    ; table generation patched, as with the main program.
isSupplementalFile = 0
parentModule equs "{targetFileId}"
    if (strcmp("{targetFileId}", "DEE2") | strcmp("{targetFileId}", "DEE3"))
isSupplementalFile = 1
parentModule equs "V002"
    endif

    PRINT "Assembling cutscene file: {targetFileId}"

    OPEN_FILE {targetFileRefStr}
    
    ;===============================
    ; clear callbacks when scene ends
    ;===============================
    
    if (!isSupplementalFile)
      OPEN_FREESPACE fs_{targetFileId}_eof
        ; called by op_terminator handler if defined
        ; NOTE: which means this must lexically precede use of
        ; MAKE_subtitleEngineCore
        {targetFileId}_onSubtitleScriptTerminated:
          jmp {targetFileId}_stopSubtitles
      CLOSE_FREESPACE
    endif
    
    ;===============================
    ; include core + font
    ;===============================

    OPEN_FREESPACE fs_{targetFileId}_eof
;       if !isSupplementalFile
        {targetFileId}_subs_font:
;       endif
;       if strcmp("{targetFileId}", "V002")
;         DEE2_subs_font:
;         DEE3_subs_font:
;       endif
      incbin "out/font/scene/font.bin"
      
;       if !isSupplementalFile
        {targetFileId}_subs_fontWidth:
;       endif
;       if strcmp("{targetFileId}", "V002")
;         DEE2_subs_fontWidth:
;         DEE3_subs_fontWidth:
;       endif
      incbin "out/font/scene/width.bin"
      
      if !isSupplementalFile
        MAKE_subtitleEngineCore {targetFileId}
      endif
    CLOSE_FREESPACE
    
    ;===============================
    ; flag when sprite table has
    ; been reset so we know to
    ; inject subtitles later
    ;===============================
  
    if def({targetFileId}_resetSpriteTable_type1)
      SECTION_OVERWRITE {targetFileId}_subsSpriteResetInjection1,{targetFileId}_resetSpriteTable_type1
    elseif def({targetFileId}_resetSpriteTable_type2)
      SECTION_OVERWRITE {targetFileId}_subsSpriteResetInjection2,{targetFileId}_resetSpriteTable_type2
    elseif def({targetFileId}_resetSpriteTable_type3)
      SECTION_OVERWRITE {targetFileId}_subsSpriteResetInjection3,{targetFileId}_resetSpriteTable_type3
    else
      INFORM 3,"No resetSpriteTable routine defined for {targetFileId}"
    endif
      jmp {targetFileId}_subsInjection_resetSpriteTable
    ENDS

    OPEN_FREESPACE fs_{targetFileId}_eof
      {targetFileId}_subsInjection_resetSpriteTable:
        ; make up work
        move.l #{targetFileId}_spriteTableBaseAddr,{targetFileId}_currentSpriteTableAddr
        clr.b {targetFileId}_currentSpriteTableIndex
        
        move.b #1,{targetFileId}_spriteResetHasOccurred
        move.b #0,{targetFileId}_spriteListTransformHasOccurred
        rts
        
        {targetFileId}_spriteResetHasOccurred:
          dc.b 1
        {targetFileId}_spriteListTransformHasOccurred:
          dc.b 0
    CLOSE_FREESPACE
    
    ;===============================
    ; inject subtitle sprites into
    ; sprite table when needed
    ;===============================
  
    if def({targetFileId}_finishSpriteTable_type1)
      SECTION_OVERWRITE {targetFileId}_subsSpriteInjection1,{targetFileId}_finishSpriteTable_type1
    elseif def({targetFileId}_finishSpriteTable_type2)
      SECTION_OVERWRITE {targetFileId}_subsSpriteInjection2,{targetFileId}_finishSpriteTable_type2
    elseif def({targetFileId}_finishSpriteTable_type3)
      SECTION_OVERWRITE {targetFileId}_subsSpriteInjection3,{targetFileId}_finishSpriteTable_type3
    else
      INFORM 3,"No finishSpriteTable routine defined for {targetFileId}"
    endif
      jmp {targetFileId}_subsInjection_finishSpriteTable
    ENDS

    OPEN_FREESPACE fs_{targetFileId}_eof
      {targetFileId}_subsInjection_finishSpriteTable:
        ; the three different implementations used for this routine all seem
        ; to be equivalent, so just use the most optimized version here
          
          bsr {targetFileId}_subsInjection_addSubSprites
          move.b #0,{targetFileId}_spriteResetHasOccurred
        
        @done:
        ; flag for sprite refresh at vsync
        bset #vsyncActionFlags_bit_sendSpriteTable,vsyncActionFlags.w
        rts
      
      {targetFileId}_subsInjection_addSubSprites:
;         PUSHREGS a1-a2/d2-d4
        PUSHREGS a0-a2/d0-d4
        
        ; a0 = sprite table pointer
        movea.l {targetFileId}_currentSpriteTableAddr,a0
        ; d0 = sprite count
        move.b {targetFileId}_currentSpriteTableIndex,d0
        ext.w d0
        
        tst.b {targetFileId}_spriteListTransformHasOccurred
        beq.s @checkForEmptyList
          ; no reset has occurred, so the game's "intended" sprite list
          ; has already been transformed to our new format (sprite 0
          ; redirects to subtitles, "terminator" sprite in final position
          ; of list is now a copy of the original sprite 0).
          ; to keep things simple, we undo this change and allow the code
          ; below to regenerate the subtitles as though a reset had occurred.
          
          ; copy old sprite 0 back to its original position
          ; a2 = sprite table src ptr
          lea {targetFileId}_spriteTableBaseAddr,a2
          move.l (a0),(a2)+
          move.l 4(a0),(a2)+
          clr.b {targetFileId}_spriteListTransformHasOccurred
        @checkForEmptyList:
        
        ; set vertical pos + link fields of final sprite to 0 so it is
        ; off-screen and terminates the list
        clr.l (a0)
        move.w d0,d3
        bne.s @loopWasRun
        @loopWasNotRun:
          ; d3 = next sprite's link field
          moveq #1,d3
        @loopWasRun:

        ; do nothing if subtitle engine off
        tst.b {parentModule}_subs_engineOn
        beq.s @done
        ; do nothing if subtitle display off
        tst.b {parentModule}_subs_displayOn
        beq.s @done
        
        ; do nothing if not enough sprites free
        m_bgei.w d3,#0x3F,@done
        
        ; a1 = front buf
        jsr {parentModule}_subs_getFrontSubBuf
        ; d2 = sprite count * 8
        move.w subs_bufStruct_spriteQueuePutpos(a1),d2
        ; do nothing if no content
        beq.s @done
        
;         PUSHREGS d4
          ; d4 = position of "return" sprite to be linked to after subtitle
          ; sprites
          clr.w d4
          
          tst.w d0
          beq.s @noExistingSprites
            ; turn first sprite into dummy;
            ; copy old content to end of table
            
            ; terminate list at final sprite in old list
            move.b #0,-5(a0)
            
            ; set "return" sprite to slot we're about to add that
            ; contains a copy of the old sprite 0
            move.w d0,d4
            
            ; a2 = sprite table src ptr
            lea {targetFileId}_spriteTableBaseAddr,a2
            
            ; copy sprite 0 to last position
            move.l 0(a2),(a0)+
            move.l 4(a2),(a0)+
            
            ; hide sprite 0 by moving it off-screen
            clr.w (a2)
            
            ; set moved first sprite's link field to "real" list start
            ; in slot 1
            move.b #1,-5(a0)
            
            ; ++spriteCount
            addq.w #1,d0
            ; link (to NEXT sprite after first sprite of subtitles)
            addq.w #2,d3
            
            ; link sprite 0 to the subtitle sprites we're about to add
            move.b d0,3(a2)
            
            ; flag that this transformation has occurred, so we can undo it
            ; if a refresh occurs without a sprite list reset
            move.b #1,{targetFileId}_spriteListTransformHasOccurred
          @noExistingSprites:
          
          ; convert sprite offset to raw count
          lsr.w #3,d2
          ; convert count to loop counter
          subq.w #1,d2
          ; a2 = sprite src
          lea subs_bufStruct_spriteQueue(a1),a2
          @subSpriteAddLoop:
            ; ensure we don't overflow the sprite table
            m_bgei.w d3,#0x3F,@subSpriteAddLoop_done
            
            ; y
            move.w (a2)+,(a0)+
            ; size+link
            move.w (a2)+,d1
            or.b d3,d1
            move.w d1,(a0)+
            ; flags+pattern
            move.w (a2)+,(a0)+
            ; x
            move.w (a2)+,(a0)+
            
            ; ++spriteLink
            addq.w #1,d3
            ; ++spriteCount
            addq.w #1,d0
            dbf d2,@subSpriteAddLoop
          @subSpriteAddLoop_done:
          ; set final link
          move.b d4,-5(a0)
          ; write updated sprite count
;           move.b d0,{targetFileId}_currentSpriteTableIndex
;         POPREGS
        
        @done:
        POPREGS
        rts
    CLOSE_FREESPACE
    
    ;===============================
    ; override target palette colors
    ; if subtitles are on
    ;===============================

    OPEN_FREESPACE fs_{targetFileId}_eof
      {targetFileId}_subtitlePalOverride:
        ; do nothing if subtitle engine off
        tst.b {parentModule}_subs_engineOn
        beq.s @done
        ; do nothing if subtitle display off
        tst.b {parentModule}_subs_displayOn
        beq.s @done
        
        ; a0 = palette table base addr
        movea.l paletteTablePointer.w,a0
        
        ; d0 = offset to base of target palette for front buf
        jsr {parentModule}_subs_getFrontSubBuf
        move.w subs_bufStruct_targetPalette(a1),d0
        lsl.w #5,d0
        
        ; overwrite foreground color
        move.w d0,d1
        move.b subs_bufStruct_fgColor(a1),d2
        ext.w d2
        lsl.w #1,d2
        add.w d2,d1
        move.w #subs_fgColorValue,(a0,d1.w)
        
        ; overwrite background color
        move.w d0,d1
        move.b subs_bufStruct_bgColor(a1),d2
        ext.w d2
        lsl.w #1,d2
        add.w d2,d1
        move.w #subs_bgColorValue,(a0,d1.w)
        
        ; HACK: force palette table size to maximum, so all colors are sent
        ; (since we might be using originally unused palettes for subtitles)
;         move.w #0x0040,0xFFFBA8
        
        @done:
        rts
    CLOSE_FREESPACE
    
    ;===============================
    ; turn on subtitle engine
    ;===============================
  
    if def({targetFileId}_sceneCdAudioStartSnippet)
      SECTION_OVERWRITE {targetFileId}_startSubs1,{targetFileId}_sceneCdAudioStartSnippet
        jmp {targetFileId}_doSubtitleSystemInit
      ENDS
      
      OPEN_FREESPACE fs_{targetFileId}_eof
        {targetFileId}_doSubtitleSystemInit:
          if def({targetFileId}_subtitleScript)
            move.l #{targetFileId}_subs_font,{targetFileId}_subs_fontBitmap_pointer
            move.l #{targetFileId}_subs_fontWidth,{targetFileId}_subs_fontWidth_pointer
            move.l #{targetFileId}_subtitlePalOverride,subsCallback_palOverride
            move.l #{targetFileId}_subtitleVsyncUpdate_preStep,subsCallback_preUpdate
            move.l #{targetFileId}_subtitleVsyncUpdate,subsCallback_update
            move.l #{targetFileId}_subtitleFrameEndLogic,subsCallback_frameEndOverride
            
;             move.b #1,{targetFileId}_subs_engineOn
            lea {targetFileId}_subtitleScript,a2
            jsr {targetFileId}_subs_startNewScript
          endif
          
          ; make up work: start cd audio
          move.w #{targetFileId}_cdAudioTrackNum,d1
          move.w #{targetFileId}_cdAudioPlaybackMode,d2
          moveq #0xC,d7
          trap #0
          
          ; cd audio has started, so increment sync counter
;           addi.w #1,{targetFileId}_subs_syncCounter
          jmp {targetFileId}_sceneCdAudioStartSnippet_retPoint
        
        {targetFileId}_waitForCdAudioStart:
          @cdWaitLoop:
            ; request CDBSTAT
            moveq #0xD,d7
            trap #0
            ; wait for scpu done
;             moveq #0xB,d7
;             trap #0
            ; check result of CDBSTAT
;             move.w 0xA12020,d0
            ; wait for result "playing music"
            ; FIXME?
            ; scenes in original game that actually perform audio sync
            ; (e.g. V002) also consider audio to be started if
            ; the returned status is 0x0300, "scanning music".
            ; is that correct?
            clr.b d0
;             cmpi.w #0x0300,d0
;             beq.s @waitLoopDone
            cmpi.w #0x0100,d0
            beq.s @waitLoopDone
            
            ; this wait is needed to prevent blastem from freezing here.
            ; blastem's extremely good cd drive emulation causes the drive unit
            ; to basically drop dead and stop responding if you do anything that
            ; it doesn't expect, such as try to stop the audio when it's starting
            ; to repeat a cd track...or about three times out of four when you
            ; try to, say, BOOT A GAME FROM THE BIOS...so it's probably bullshit.
            ; but pray tell, what IS the "correct" way of requesting a CDBSTAT
            ; in your book!?
            
            ; wait a frame in the hopes that this will convince blastem
            ; not to crash
            moveq #5,d7
            trap #0
            
            bra.s @cdWaitLoop
          @waitLoopDone:
          ; cd audio has started, so increment sync counter
          addi.w #1,{targetFileId}_subs_syncCounter
          rts
          
        {targetFileId}_stopSubtitles:
          clr.w {targetFileId}_subs_engineOn
          clr.l subsCallback_palOverride
          clr.l subsCallback_preUpdate
          clr.l subsCallback_update
          clr.l subsCallback_frameEndOverride
          rts
      CLOSE_FREESPACE
    endif
    
    ;===============================
    ; do not disable screen between
    ; subscenes if subtitles are
    ; being displayed
    ;===============================
    
    OPEN_FREESPACE fs_{targetFileId}_eof
      {targetFileId}_sceneResetScreenOffOverride_injection:
        ; reset
        move.b #0x24,0x3(a0)
        
        ; do nothing if subtitle engine off
        tst.b {parentModule}_subs_engineOn
        beq.s @done
        ; do nothing if subtitle display off
        tst.b {parentModule}_subs_displayOn
        beq.s @done
        
          ; set screen enable bit of vdp mode reg 1
          move.b #0x64,0x3(a0)
        
        @done:
        ; make up work
        lea 0xFFFFFBB4.w,a1
        rts
    CLOSE_FREESPACE
    
    doSpecialRoutineResetLoop
    doSpecialRoutineResetLoop2
    
    ;===============================
    ; 
    ;===============================
    
    OPEN_FREESPACE fs_{targetFileId}_eof
      {targetFileId}_subtitleFrameEndLogic:
        ; if subtitles are on, force sprite refresh at every end-of-frame wait
        tst.b {parentModule}_subs_engineOn
        beq.s @done
;         tst.b {parentModule}_subs_displayOn
;         beq.s @done
          ; FIXME?
          ; in the event that we got here without finishSpriteTable being called
          ; beforehand, and a vsync happens to occur before the call to
          ; subsInjection_finishSpriteTable completes,
          ; a partial update will be pushed to vram.
          ; is this a safe fix?
          bclr.b #vsyncReadyFlags_bit_triggerVdpSend,vsyncReadyFlags.w
          
          jsr {targetFileId}_subsInjection_finishSpriteTable
          
          ; if forced palette refresh requested, do that too
          if def({targetFileId}_forcePaletteRefreshFlag)
            tst.b {targetFileId}_forcePaletteRefreshFlag
            beq.s @noPaletteRefresh
              bset.b #vsyncActionFlags_bit_sendPalettes,vsyncActionFlags.w
              clr.b {targetFileId}_forcePaletteRefreshFlag
            @noPaletteRefresh:
          endif
          
          if def({targetFileId}_forcePlaneARefreshFlag)
            tst.b {targetFileId}_forcePlaneARefreshFlag
            beq.s @noPlaneARefresh
              bset.b #vsyncActionFlags_bit_sendPlaneA,vsyncActionFlags.w
              clr.b {targetFileId}_forcePlaneARefreshFlag
            @noPlaneARefresh:
          endif
          
          if def({targetFileId}_forcePlaneBRefreshFlag)
            tst.b {targetFileId}_forcePlaneBRefreshFlag
            beq.s @noPlaneBRefresh
              bset.b #vsyncActionFlags_bit_sendPlaneB,vsyncActionFlags.w
              clr.b {targetFileId}_forcePlaneBRefreshFlag
            @noPlaneBRefresh:
          endif
          
;           bset.b #vsyncActionFlags_bit_sendSpriteTable,vsyncActionFlags.w
          bset.b #vsyncReadyFlags_bit_triggerVdpSend,vsyncReadyFlags.w
        @done:
        rts
    CLOSE_FREESPACE
    
file_arrayIterator=file_arrayIterator+1
  endw
