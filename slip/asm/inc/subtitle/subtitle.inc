  ;===============================================================================
  ; SUBTITLE MODULE
  ;===============================================================================
  
  ; master invocation that puts everything in one block (at the current PC)
  ; 
  ; after creation, set the following before using:
  ; - \outPrefix\_subs_fontBitmap_pointer
  ; - \outPrefix\_subs_fontWidth_pointer
  ; 
  ; requires the following to be defined in order for kerning to occur:
  ; - \outPrefix\_fontNum
  ; - \outPrefix\_getCharKerning
MAKE_subtitleEngineCore macro outPrefix, hostModule
hostModName equs "\outPrefix\"
  if narg > 1
hostModName equs "\hostModule\"
  endif
  MAKE_subtitleVarBlock outPrefix, {hostModName}
  MAKE_subtitleVsyncUpdate_preStep outPrefix, {hostModName}
  MAKE_subtitleVsyncUpdate outPrefix, {hostModName}
  endm

  ;=======================================
  ; constants
  ;=======================================

subs_spriteQueue_maxSprites equ 16
    
; phase 0: compose characters to buffer
subs_phase_compose equ 0
; phase 1: add outline
subs_phase_outline equ 1
; phase 2: transfer output to vram
subs_phase_transfer equ 2

subs_op_terminator equ 0x00
subs_op_br equ 0x01
subs_op_finalize equ 0x02
subs_op_flip equ 0x03
subs_op_off equ 0x04
subs_op_waitForFrameCounter equ 0x05
subs_op_waitForSyncCounter equ 0x06
subs_op_setPalette equ 0x07
subs_op_setFgColor equ 0x08
subs_op_setBgColor equ 0x09
subs_op_setTileAllocList equ 0x0A
subs_op_changePaletteImmed equ 0x0B
subs_op_waitForCounter equ 0x0C
subs_op_writeByte equ 0x0D
subs_op_fillWord equ 0x0E
subs_op_break equ 0x0F
subs_op_adoptTileAllocList equ 0x10
subs_op_writeWord equ 0x11

; anything below this is a two-byte extended codepoint;
; anything at or above is a one-byte codepoint
subs_ops_end equ 0x20

subs_char_rawW equ 8
subs_char_rawH equ 10
; bytes per character in font
subs_char_rawSize equ (subs_char_rawW*subs_char_rawH)/8

subs_lineCompBuf_pixelW equ 256
subs_lineCompBuf_pixelH equ subs_char_rawH
subs_lineCompBuf_size equ (subs_lineCompBuf_pixelW*subs_lineCompBuf_pixelH)/8

subs_patCompBuf_pixelW equ 8
subs_patCompBuf_pixelH equ 16
subs_patCompBuf_size equ (subs_patCompBuf_pixelW*subs_patCompBuf_pixelH)/8

; destination for final output pattern data before being sent to vdp
; max size is 8 patterns for a 4x2 sprite
subs_patOutputBuf_size equ 0x20*8

; number of lines from top of 16-line-high output sprite buffer to skip before
; placing composed character data
subs_char_yPlacement equ 2
; number of empty rows at bottom
subs_char_bottomFiller equ subs_patCompBuf_pixelH-(subs_char_yPlacement+subs_char_rawH+2)

; base y-position of standard subs
subs_groupA_defaultBaseY equ 192+8
; base y-position of second group of subs
subs_groupB_defaultBaseY equ 32-8

; fixed color values used for subtitles;
; the target colors are automatically set to these values
; TODO: would probably make more sense for these to be programmable,
; but we're unlikely to need the extra functionality anyway
subs_bgColorValue equ 0x000
subs_fgColorValue equ 0xEEE

; maximum number of characters that will be composed per frame.
; NOTE: this is IN ADDITION TO any script ops that are handled
; during the same iteration.
subs_defaultMaxLiteralsPerIteration equ 4
; maximum number of conversions + vram sends per line flush call;
; determines speed of vram transfers (+ vblank bandwidth usage)
; (as a raw iteration counter, so add 1 to get the actual count)
subs_defaultMaxIterationsPerLineFlush equ (2-1)
  
  ;=======================================
  ; macros
  ;=======================================

; 10000 = 1.0 (no timescaling)
; 20000 = 2.0 (all generated frame output values are doubled)
; 5000 = 0.5 (all generated frame output values are halved)
subs_timescaleMultiplier = 10000
subs_timescaleFactor = 10000

; adjusts the timescale, affecting all subsequent values
; WARNING: including those in other files!
; always call the reset macro at the start of a new script
subs_setTimescale macro value
subs_timescaleMultiplier = value
  endm

subs_resetTimescale macro
subs_timescaleMultiplier = 10000
  endm

subs_makeTileAllocListRange macro start,end
  ; TODO: validate that start/end addresses are valid
  ; (align to 8-tile boundaries)
tempint1 = (\start\/0x20/8)
  while (tempint1 != (\end\/0x20/8))
    dc.b tempint1
tempint1 = (tempint1+1)
  endw
  endm

subs_makeTileAllocListEnd macro
  dc.b 0xFF,0x00
  endm
  
  

subOp_waitForSyncCounter macro value
  dc.b subs_op_waitForSyncCounter
    dc.w \value\
  endm

subOp_setPalette macro value
  dc.b subs_op_setPalette
    dc.b \value\
  endm

subOp_setFgColor macro value
  dc.b subs_op_setFgColor
    dc.b \value\
  endm

subOp_setBgColor macro value
  dc.b subs_op_setBgColor
    dc.b \value\
  endm

subOp_setTileAllocList macro addr
  dc.b subs_op_setTileAllocList
    dc.l \addr\
  endm

subOp_adoptTileAllocList macro addr
  dc.b subs_op_adoptTileAllocList
    dc.l \addr\
  endm
  
subOp_incAndFinalize macro fileName
  incbin \fileName\
  dc.b subs_op_finalize
  endm

subOp_flip macro
  dc.b subs_op_flip
  endm

subOp_off macro
  dc.b subs_op_off
  endm

subOp_changePaletteImmed macro value
  dc.b subs_op_changePaletteImmed
    dc.b \value\
  endm

subOp_waitForCounter macro addr,value
  dc.b subs_op_waitForCounter
    dc.l \addr\
    dc.b \value\
  endm

subOp_writeByte macro addr,value
  dc.b subs_op_writeByte
    dc.l \addr\
    dc.b \value\
  endm

subOp_writeWord macro addr,value
  dc.b subs_op_writeWord
    dc.l \addr\
    dc.w \value\
  endm

subOp_fillWord macro addr,value,size
  dc.b subs_op_fillWord
    dc.l \addr\
    dc.w \value\
    dc.w \size\
  endm

subOp_break macro
  dc.b subs_op_break
  endm

; 16.666 milliseconds per frame
subs_msFixedPointFactor equ 16666
; mega drive's refresh rate is 59.92274
subs_fpsFixedPointMultiplier equ 5992274
subs_fpsFixedPointFactor equ 100000

subOp_waitUntilFrame macro frame
  dc.b subs_op_waitForFrameCounter
    dc.w (frame*subs_timescaleMultiplier)/subs_timescaleFactor
  endm

subs_macro_msfToFrame macro minute,second,millisecond
retint1 = ((((minute*60*subs_fpsFixedPointMultiplier)/subs_fpsFixedPointFactor)+((second*subs_fpsFixedPointMultiplier)/subs_fpsFixedPointFactor)+((millisecond*1000)/subs_msFixedPointFactor))*subs_timescaleMultiplier)/subs_timescaleFactor
  endm
  
; millisecond is passed as a fraction of 1000, e.g. 500 = 0.500 seconds
subOp_waitUntilMsf macro minute,second,millisecond
  ; assembler can't do floating point, so compute as fixed point
; mil = (millisecond*1000)/subs_msFixedPointFactor
; result = (min*60*60)+(sec*60)+((millisecond*1000)/subs_msFixedPointFactor)
; result = (minute*60*60)+(second*60)+((millisecond*1000)/subs_msFixedPointFactor)
;   PRINTVAR result
  subs_macro_msfToFrame minute,second,millisecond
  dc.b subs_op_waitForFrameCounter
;     dc.w (minute*60*60)+(second*60)+((millisecond*1000)/subs_msFixedPointFactor)
    dc.w retint1
  endm
  
subOp_waitUntilMsf_withPrepLead macro minute,second,millisecond
  subs_macro_msfToFrame minute,second,millisecond
subs_pendingPrepWaitTime = retint1
retint1 = retint1 - 30
  subOp_waitUntilFrame retint1
  endm
  
subOp_finishPrepWait macro
  subOp_waitUntilFrame subs_pendingPrepWaitTime
  endm
  
    ;=======================================
    ; 
    ;=======================================
      
      ;=====
      ; structs
      ;=====
      
      rsreset
; nonzero if current line buffer has content that needs to be sent
; when next line-terminating symbol is reached
subs_bufStruct_linePending rs.w 1

; index of next sprite to put in sprite queue
subs_bufStruct_spriteQueuePutpos      rs.w 1
; index of start of current subtitle group in sprite buffer
; (needed for finalizing current group)
subs_bufStruct_spriteQueueBasePutpos  rs.w 1
; ; position of next transfer to vram
; ; (unneeded, we can just use sendpos?)
; subs_bufStruct_transfer_currentPutpos rs.w 1
; ; next line num for outline phase
; subs_bufStruct_outline_currentLine rs.w 1
; 
subs_bufStruct_targetPalette rs.w 1
subs_bufStruct_currentLineNum rs.w 1
subs_bufStruct_currentGroupNum rs.w 1

; sprite queue
subs_bufStruct_spriteQueue rs.b subs_spriteQueue_maxSprites*8

; 
subs_bufStruct_fgColor rs.b 1
subs_bufStruct_bgColor rs.b 1
; subs_bufStruct_groupALineCount rs.b 1
; subs_bufStruct_groupBLineCount rs.b 1

; lazy way to ensure that we can safely do a longword clear on this memory
subs_bufStruct_endFiller rs.b 4
subs_bufStruct_SIZE rs.b 0
      rsreset
      
      ;=====
      ; vars
      ;=====
      
MAKE_subtitleVarBlock macro outPrefix, hostModule
    EVEN
    ; HACK
    ; arbitrary value that can be used to verify presence of module
    ; (i.e. so we don't try to run any code if word ram is assigned to sub
    ; cpu at the time the vblank interrupt executes)
    ; WARNING: this should be placed at the lowest address used by the subtitle
    ; module!
    ; by putting this first, we ensure it gets overwritten first, preventing
    ; the possibly-erased subtitle code from being triggered in vblank until
    ; the block has been reloaded.
    \outPrefix\_subs_signature:
      dc.l 0xA9127BC3
    
    ; y-position of each subtitle group
    \outPrefix\_subs_lineBaseYArray:
      dc.w subs_groupA_defaultBaseY
      dc.w subs_groupB_defaultBaseY
    
    \outPrefix\_subs_maxLiteralsPerIteration:
      dc.w subs_defaultMaxLiteralsPerIteration
    \outPrefix\_subs_maxIterationsPerLineFlush:
      dc.w subs_defaultMaxIterationsPerLineFlush
    
    \outPrefix\_subs_fontBitmap_pointer:
      dc.l 0x00000000
    \outPrefix\_subs_fontWidth_pointer:
      dc.l 0x00000000
    
    ; vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv
    ; vvv MEMORY BELOW HERE IS CLEARED WHENEVER A NEW SCRIPT IS STARTED vvv
    ; vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv
    
    \outPrefix\_subtitleVarBlock_start:
      ; subtitle processing only done if nonzero
      \outPrefix\_subs_engineOn:
        dc.b 0x00
      ; if bit 0 unset, buffer A is back and buffer B is front
      \outPrefix\_subs_frontBufParity:
        dc.b 0x00
      ; parity of pattern/shadow comp buffers
      \outPrefix\_subs_compBufParity:
        dc.b 0x00
      ; if nonzero, front buffer's sprite list is drawn;
      ; otherwise, nothing is shown
      \outPrefix\_subs_displayOn:
        dc.b 0x00
      \outPrefix\_subs_fgColor:
        dc.b 0x00
      \outPrefix\_subs_bgColor:
        dc.b 0x00
      \outPrefix\_subs_lineFlushInProgress:
        dc.b 0x00
      \outPrefix\_subs_lineFinalizeNeeded:
        dc.b 0x00
      \outPrefix\_subs_bufferFlipQueued:
        dc.b 0x00
      ; if nonzero, vdp transfers will be delayed (block script execution)
      ; until it becomes zero again
      \outPrefix\_subs_inhibitVdpSend:
        dc.b 0x00
      EVEN
      
      ; subtitle counter, ticked once per frame (if engine enabled)
      \outPrefix\_subs_timer:
        dc.w 0x0000
      \outPrefix\_subs_syncCounter:
        dc.w 0x0000
      ; pixel x-pos within current line comp buffer
      \outPrefix\_subs_currentLineX:
        dc.w 0x0000
      \outPrefix\_subs_lineFlushX:
        dc.w 0x0000
      \outPrefix\_subs_targetPalette:
        dc.w 0x0000
      \outPrefix\_subs_lastLiteral:
        dc.w 0x0000
      ; current position within the tile allocator list
      \outPrefix\_tileAllocListPos:
        dc.w 0x0000
      
      ; script pointer (null == none)
      \outPrefix\_subs_scriptPtr:
        dc.l 0x00000000
      
      ; pointer to tile allocation list
      \outPrefix\_tileAllocListAddr:
        dc.l 0x00000000
      
      EVEN
      \outPrefix\_subs_bufStructA:
        rept subs_bufStruct_SIZE
          dc.b 0x00
        endr
      
      EVEN
      \outPrefix\_subs_bufStructB:
        rept subs_bufStruct_SIZE
          dc.b 0x00
        endr
      
      EVEN
      CNOP 0,4
    \outPrefix\_subtitleVarBlock_end:
    
    ; ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    ; ^^^ MEMORY ABOVE HERE IS CLEARED WHENEVER A NEW SCRIPT IS STARTED ^^^
    ; ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    
    ; buffer for overall line.
    ; this doesn't need to be cleared before use due to the way the composition
    ; process works.
    \outPrefix\_subs_lineCompBuf:
      rept subs_lineCompBuf_size
        dc.b 0x00
      endr
    
    ; vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv
    ; vvv MEMORY BELOW HERE IS CLEARED WHENEVER A NEW LINE IS STARTED vvv
    ; vvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvvv
    
    \outPrefix\_subs_clearNeededBuffers_start:
      
      \outPrefix\_subs_patCompBufA:
        rept subs_patCompBuf_size
          dc.b 0x00
        endr
      \outPrefix\_subs_patCompBufB:
        rept subs_patCompBuf_size
          dc.b 0x00
        endr
      
      \outPrefix\_subs_shadowCompBufA:
        rept subs_patCompBuf_size
          dc.b 0x00
        endr
      \outPrefix\_subs_shadowCompBufB:
        rept subs_patCompBuf_size
          dc.b 0x00
        endr
        
    CNOP 0,4
    \outPrefix\_subs_clearNeededBuffers_end:
    
    ; ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    ; ^^^ MEMORY ABOVE HERE IS CLEARED WHENEVER A NEW LINE IS STARTED ^^^
    ; ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  endm
      
      ;=====
      ; vsync update 1
      ;=====
      
MAKE_subtitleVsyncUpdate_preStep macro outPrefix, hostModule
      \outPrefix\_subtitleVsyncUpdate_preStep:
        ; do nothing if subtitles not on
        tst.b \outPrefix\_subs_engineOn
        beq @done
        
        ; increment timer
;        addq.w #1,\outPrefix\_subs_timer

        ; flip buffers if queued
        tst.b \outPrefix\_subs_bufferFlipQueued
        beq.s @noBufferFlip
          clr.b \outPrefix\_subs_bufferFlipQueued
          bsr \outPrefix\_subs_flipBuffers
        @noBufferFlip:
        
        @done:
        rts
  endm
      
      ;=====
      ; vsync update 2
      ;=====
      
MAKE_subtitleVsyncUpdate macro outPrefix, hostModule
      ;=====
      ; script update
      ;
      ; a2 = src
      ;=====
      
      \outPrefix\_subs_doScriptUpdate:
        ; d4 = literal counter
;         moveq #subs_maxLiteralsPerIteration,d4
        move.w \outPrefix\_subs_maxLiteralsPerIteration,d4
        @scriptLoop:
          ; fetch next input
          clr.w d0
          move.b (a2)+,d0
          m_blti.b d0,#subs_ops_end,@handleOp
          @handleLiteral:
            subi.b #subs_ops_end,d0
            bsr \outPrefix\_subs_printLiteral
            ; continue loop if literal limit not reached
            subq.w #1,d4
            bne.s @scriptLoop
            rts
          @handleOp:
            move.l d4,-(a7)
              bsr.s \outPrefix\_subs_handleOp
            move.l (a7)+,d4
            ; continue handling ops while return value zero
            tst.w d0
            beq.s @scriptLoop
            rts
      
      ;=====
      ; a2 = src
      ; d0 = op
      ;=====
      
      \outPrefix\_subs_handleOp:
        asl.w #2,d0
        lea \outPrefix\_subs_opHandlerTable,a0
        jmp 0(a0,d0.w)
        
      \outPrefix\_subs_opHandlerTable:
        bra \outPrefix\_subs_handle_op_terminator
        bra \outPrefix\_subs_handle_op_br
        bra \outPrefix\_subs_handle_op_finalize
        bra \outPrefix\_subs_handle_op_flip
        bra \outPrefix\_subs_handle_op_off
        bra \outPrefix\_subs_handle_op_waitForFrameCounter
        bra \outPrefix\_subs_handle_op_waitForSyncCounter
        bra \outPrefix\_subs_handle_op_setPalette
        bra \outPrefix\_subs_handle_op_setFgColor
        bra \outPrefix\_subs_handle_op_setBgColor
        bra \outPrefix\_subs_handle_op_setTileAllocList
        bra \outPrefix\_subs_handle_op_changePaletteImmed
        bra \outPrefix\_subs_handle_op_waitForCounter
        bra \outPrefix\_subs_handle_op_writeByte
        bra \outPrefix\_subs_handle_op_fillWord
        ; break operation
;        bra \outPrefix\_subs_handle_op_break
        bra \outPrefix\_subs_stopOpHandling
        bra \outPrefix\_subs_handle_op_adoptTileAllocList
        bra \outPrefix\_subs_handle_op_writeWord
      
      ;=====
      ; 
      ;=====
      
      ; breaks handler loop
      \outPrefix\_subs_stopOpHandling:
        moveq #1,d0
        rts
      
      ; continues handler loop
      \outPrefix\_subs_continueOpHandling:
        clr.w d0
        rts
      
      ;=====
      ; 
      ;=====
      
      \outPrefix\_subs_handle_op_terminator:
        ; stop engine
        clr.b \outPrefix\_subs_engineOn
        if def(\outPrefix\_onSubtitleScriptTerminated)
          jsr \outPrefix\_onSubtitleScriptTerminated
        endif
        bra \outPrefix\_subs_stopOpHandling
      
      ;=====
      ; 
      ;=====
      
      \outPrefix\_subs_handle_op_br:
        bsr \outPrefix\_subs_startLineFlush
        bra \outPrefix\_subs_stopOpHandling
      
      ;=====
      ; 
      ;=====
      
      \outPrefix\_subs_handle_op_finalize:
        move.b #1,\outPrefix\_subs_lineFinalizeNeeded
        bsr \outPrefix\_subs_startLineFlush
        bra \outPrefix\_subs_stopOpHandling
      
      ;=====
      ; 
      ;=====
      
      \outPrefix\_subs_handle_op_flip:
;        bsr.s \outPrefix\_subs_flipBuffers
        move.b #1,\outPrefix\_subs_bufferFlipQueued
        bra \outPrefix\_subs_stopOpHandling
      
      \outPrefix\_subs_flipBuffers:
        ; flip front and back buffers
        eori.b #1,\outPrefix\_subs_frontBufParity
        ; display on
        move.b #1,\outPrefix\_subs_displayOn
        
        ; reset new back buffer
        bsr \outPrefix\_subs_getBackSubBuf
        bsr \outPrefix\_subs_resetSubBuf
        rts
      
      ;=====
      ; 
      ;=====
      
      \outPrefix\_subs_handle_op_off:
        clr.b \outPrefix\_subs_displayOn
        bra \outPrefix\_subs_continueOpHandling
      
      ;=====
      ; 
      ;=====
      
      \outPrefix\_subs_handle_op_waitForFrameCounter:
        ; 2b target value
;        clr.w d0
        bsr.w \outPrefix\_subs_readScriptWord
        
        move.w \outPrefix\_subs_timer,d1
        
        m_bge.w d1,d0,\outPrefix\_subs_continueOpHandling
        
        ; remain at this op
        suba.w #3,a2
        bra \outPrefix\_subs_stopOpHandling
      
      ;=====
      ; 
      ;=====
      
      \outPrefix\_subs_handle_op_waitForCounter:
        ; 4b addr
        bsr.w \outPrefix\_subs_readScriptLong
        movea.l d0,a0
;         move.b (a0),d0
        
        ; 1b minimum value
        move.b (a2)+,d1
        
        m_bgt.b d1,(a0),@notReady
          bra \outPrefix\_subs_continueOpHandling
        @notReady:
        
        ; remain at this op
        suba.w #6,a2
        bra \outPrefix\_subs_stopOpHandling
      
      ;=====
      ; 
      ;=====
      
      \outPrefix\_subs_handle_op_waitForSyncCounter:
        ; 2b target value
;        move.b (a2)+,d0
        move.b (a2)+,d0
        asl.w #8,d0
        move.b (a2)+,d0
        
        move.w \outPrefix\_subs_syncCounter,d1
        m_blt.w d1,d0,@notReady
          ; clear frame timer
          clr.w \outPrefix\_subs_timer
          bra \outPrefix\_subs_continueOpHandling
        @notReady:
        
        ; remain at this op
        suba.w #3,a2
        bra \outPrefix\_subs_stopOpHandling
      
      ;=====
      ; 
      ;=====
      
      \outPrefix\_subs_handle_op_setPalette:
        ; 1b new value
        clr.w d0
        move.b (a2)+,d0
        move.w d0,\outPrefix\_subs_targetPalette
        
        ; a1 = back subtitle buffer
        bsr \outPrefix\_subs_getBackSubBuf
        ; apply color
        move.w d0,subs_bufStruct_targetPalette(a1)
        
        bra \outPrefix\_subs_continueOpHandling
      
      ;=====
      ; 
      ;=====
      
      \outPrefix\_subs_handle_op_changePaletteImmed:
        ; 1b new value
        clr.w d0
        move.b (a2)+,d0
        move.w d0,\outPrefix\_subs_targetPalette
        
        ; a1 = front subtitle buffer
        bsr \outPrefix\_subs_getFrontSubBuf
        ; apply color
        move.w d0,subs_bufStruct_targetPalette(a1)
        
        ; rewrite palettes of sprites in front buffer
        ; shift palette index to target pos
        lsl.b #5,d0
        ; set priority flag
;         bset.b #7,d0
        ; a0 = current sprites (high byte of flags field)
        lea subs_bufStruct_spriteQueue+4(a1),a0
        ; d1 = counter for sprites in queue
        move.w subs_bufStruct_spriteQueuePutpos(a1),d1
        lsr.w #3,d1
        subq.w #1,d1
        @loop:
          move.b (a0),d2
          andi.b #0x9F,d2
          or.b d0,d2
          move.b d2,(a0)
          adda.l #8,a0
          dbf d1,@loop
        
        bra \outPrefix\_subs_continueOpHandling
      
      ;=====
      ; 
      ;=====
      
      \outPrefix\_subs_handle_op_setFgColor:
        move.b (a2)+,d0
        move.b d0,\outPrefix\_subs_fgColor
        
        ; a1 = back subtitle buffer
        bsr \outPrefix\_subs_getBackSubBuf
        ; apply color
        move.b d0,subs_bufStruct_fgColor(a1)
        
        bra \outPrefix\_subs_continueOpHandling
      
      ;=====
      ; 
      ;=====
      
      \outPrefix\_subs_handle_op_setBgColor:
        move.b (a2)+,d0
        move.b d0,\outPrefix\_subs_bgColor
        
        ; a1 = back subtitle buffer
        bsr \outPrefix\_subs_getBackSubBuf
        ; apply color
        move.b d0,subs_bufStruct_bgColor(a1)
        
        bra \outPrefix\_subs_continueOpHandling
      
      ;=====
      ; 
      ;=====
      
      \outPrefix\_subs_readScriptWord:
        move.b (a2)+,d0
        lsl.w #8,d0
        move.b (a2)+,d0
        rts
      
      \outPrefix\_subs_readScriptLong:
        move.b (a2)+,d0
        lsl.w #8,d0
        move.b (a2)+,d0
        lsl.l #8,d0
        move.b (a2)+,d0
        lsl.l #8,d0
        move.b (a2)+,d0
        rts
      
      \outPrefix\_subs_handle_op_setTileAllocList:
        ; 4b addr
        bsr.w \outPrefix\_subs_readScriptLong
        
        move.l d0,\outPrefix\_tileAllocListAddr
        move.w #0,\outPrefix\_tileAllocListPos
        
        bra \outPrefix\_subs_continueOpHandling
        
      ;=====
      ; 
      ;=====
      
      ; rather than simply changing to a new list and resetting position,
      ; this operation searches the new list for the "next" position in
      ; the allocation sequence and starts from there.
      ; this allows the list to be switched without having to worry about
      ; overwriting tiles that are currently in use.
      ; WARNING: will not work correctly if the destination list is not sorted!
      
      \outPrefix\_subs_handle_op_adoptTileAllocList:
;         movea.l \outPrefix\_tileAllocListAddr,a0
;         move.w \outPrefix\_tileAllocListPos,d0
        ; d2 = ID of the next allocation that would have occurred
        ; under the existing list
        jsr \outPrefix\_allocSubtitleTiles
        lsr.w #3,d0
        move.b d0,d2
        
        ; 4b addr
        bsr.w \outPrefix\_subs_readScriptLong
        move.l d0,\outPrefix\_tileAllocListAddr
        movea.l d0,a0
        
        ; d1 = target position in new list
        moveq #0,d1
        
        ; scan the new list to find the lowest item that is greater than
        ; or equal to the next item in the old list.
        ; if no such item is found (end of new list reached), default to
        ; first item.
        @loop:
          ; terminator (FF 00) check
          cmpi.b #0xFF,(a0,d1.w)
          bne.s @notTerminator
            tst.b 1(a0,d1.w)
            bne.s @notTerminator
              moveq #0,d1
              bra.s @loopDone
          @notTerminator:
          m_ble.b d2,(a0,d1.w),@loopDone
          addq.w #1,d1
          bra.s @loop
        @loopDone:
        
        move.w d1,\outPrefix\_tileAllocListPos
        
        bra \outPrefix\_subs_continueOpHandling
        
      ;=====
      ; 
      ;=====
      
      \outPrefix\_subs_handle_op_writeByte:
        ; 4b addr
        bsr.w \outPrefix\_subs_readScriptLong
        movea.l d0,a0
        
        ; 1b value
        move.b (a2)+,(a0)
        
        bra \outPrefix\_subs_continueOpHandling
        
      ;=====
      ; 
      ;=====
      
      \outPrefix\_subs_handle_op_writeWord:
        ; 4b addr
        bsr.w \outPrefix\_subs_readScriptLong
        movea.l d0,a0
        
        ; 2b value
        bsr.w \outPrefix\_subs_readScriptWord
        move.w d0,(a0)
        
        bra \outPrefix\_subs_continueOpHandling
      
      ;=====
      ; 
      ;=====
      
      \outPrefix\_subs_handle_op_fillWord:
        ; 4b addr
        bsr.w \outPrefix\_subs_readScriptLong
        movea.l d0,a0
        
        ; 2b value
        bsr.w \outPrefix\_subs_readScriptWord
        
        ; 2b size
        move.b (a2)+,d1
        lsl.w #8,d1
        move.b (a2)+,d1
        
        subq.w #1,d1
        @loop:
          move.w d0,(a0)+
          dbf d1,@loop
        
        bra \outPrefix\_subs_continueOpHandling
      
      ;=====
      ; 
      ;=====
      
;       \outPrefix\_subs_handle_op_break:
;         bra \outPrefix\_subs_stopOpHandling
      
      ;=====
      ; *** END OF OP HANDLERS ***
      ;=====
      
      ;=====
      ; add a character to the current line buffer
      ;
      ; d0 = word-length codepoint (with base already subtracted)
      ;=====
      
      \outPrefix\_subs_printLiteral:
        PUSHREGS a0/a2/d1-d5
          if def(\outPrefix\_getCharKerning)
            ; look up kerning for previous character
            move.l d0,-(a7)
              ; d1 = previous char
              move.w \outPrefix\_subs_lastLiteral,d1
              ; update last literal with next character
              move.w d0,\outPrefix\_subs_lastLiteral
              ; convert to original codepoints
              addi.w #subs_ops_end,d0
              addi.w #subs_ops_end,d1
              
              ; temporarily set font to subtitles for kerning
              move.w \outPrefix\_fontNum,d2
                move.w #1,\outPrefix\_fontNum
                ; get kerning
                jsr \outPrefix\_getCharKerning
              move.w d2,\outPrefix\_fontNum
              
              ; d1 = result
              ext.w d0
              move.w d0,d1
            move.l (a7)+,d0
          else
            moveq #0,d1
          endif
          
          ; a0 = pointer to current position in buffer
          lea \outPrefix\_subs_lineCompBuf,a0
          ; d3 = target x
          move.w \outPrefix\_subs_currentLineX,d3
          ; add kerning
          add.w d1,d3
          ; compute offset
          move.w d3,d2
;          addi.w #7,d3
          ; divide by 8 to get number of tiles
          lsr.w #3,d3
          ; multiply by buffer height (10) to get base target
          asl.w #1,d3
          move.w d3,d1
          asl.w #2,d3
          add.w d1,d3
          ; a0 = start of target pattern
          adda.w d3,a0
          
          ; d1 = char's width
;          lea \outPrefix\_subs_fontWidth,a2
          movea.l \outPrefix\_subs_fontWidth_pointer,a2
          clr.w d1
          move.b (a2,d0.w),d1
          ; update line x
          move.w d2,d3
          add.w d1,d3
          ; ensure we don't overflow the buffer
          m_blti.w d3,#subs_lineCompBuf_pixelW+1,@noOverflow
            ; if result would overflow, set x to max and do nothing
            move.w #subs_lineCompBuf_pixelW,\outPrefix\_subs_currentLineX
            bra.s @done
          @noOverflow:
          move.w d3,\outPrefix\_subs_currentLineX
          
          ; a2 = pointer to source data
;          lea \outPrefix\_subs_fontBitmap,a2
          movea.l \outPrefix\_subs_fontBitmap_pointer,a2
          ; d3 = codepoint*charH (10)
          move.w d0,d3
          asl.w #1,d3
          move.w d3,d4
          asl.w #2,d3
          add.w d4,d3
          ; a2 = pointer to target char's data
          adda.w d3,a2
          
          ; d2 = subpixel offset
          andi.w #7,d2
          ; if zero, we can simply do a direct copy
          ; (and indeed must do so, as it's the only thing that ensures the
          ; first pattern of the buffer gets initialized)
          bne.s @shiftCopy
            ; TODO: if both src and dst are guaranteed word-aligned, this could
            ; be realized simply by copying two longwords + one word
            
            rept subs_char_rawH
              move.b (a2)+,(a0)+
            endr
            
            ; if character's width is > 8, zero the next pattern
            ; of data to the right; otherwise, it will be used uninitialized
            ; if another character is printed
            cmpi.w #8,d1
            bls.s @copyDone
            
            moveq #0,d3
            rept subs_char_rawH
              move.b d3,(a0)+
            endr
            
            bra.s @copyDone
          @shiftCopy:
            ; d3 = inverted subpixel offset
            moveq #8,d3
            sub.w d2,d3
            
            ; d5 = row loop counter
            moveq #subs_char_rawH-1,d5
            @shiftCopyLoop:
              ; d1 = next input
              move.b (a2)+,d1
              ; d4 = copy of input
              move.b d1,d4
              ; d1 = left side of output
              lsr.b d2,d1
              ; d4 = right side of output
              asl.b d3,d4
              
              ; write right side
              move.b d4,subs_lineCompBuf_pixelH(a0)
              ; composite left side
;              or.b (a0),d1
              or.b d1,(a0)+
              
              dbf d5,@shiftCopyLoop
          @copyDone:
        @done:
        POPREGS
        rts
      
      ;=====
      ; 
      ;=====
      
      \outPrefix\_subs_startLineFlush:
        PUSHREGS a0/d0-d1
          ; add one extra pixel to width of output, clearing an additional
          ; pattern if needed.
          ; this is necessary to ensure that the very rightmost pixel column
          ; of the generated outline is transferred in edge cases.
          move.w \outPrefix\_subs_currentLineX,d0
          m_bgei.w d0,#subs_lineCompBuf_pixelW-7,@noExtraCol
            addq.w #1,d0
            move.w d0,\outPrefix\_subs_currentLineX
            
            ; only clear extra pattern if we are now at the 0th or 1st subpixel
            move.w d0,d1
            andi.w #0x7,d1
            subq.w #1,d1
            beq.s @noSkip
            bcc.s @noExtraCol
            @noSkip:
            
            lsr.w #3,d0
            ; *10
            asl.w #1,d0
            move.w d0,d1
            asl.w #2,d0
            add.w d1,d0
            ; a0 = dst
            lea \outPrefix\_subs_lineCompBuf,a0
            adda.w d0,a0
            rept subs_lineCompBuf_pixelH
              clr.b (a0)+
            endr
          @noExtraCol:
          
          ; clear comp buffers
          lea \outPrefix\_subs_clearNeededBuffers_start,a0
          move.w #((\outPrefix\_subs_clearNeededBuffers_end-\outPrefix\_subs_clearNeededBuffers_start)/4)-1,d0
          @clearLoop:
            clr.l (a0)+
            dbf.w d0,@clearLoop
          
          ; reset x-pos and flag as on
          clr.w \outPrefix\_subs_lineFlushX
          move.b #1,\outPrefix\_subs_lineFlushInProgress
          ; reset last literal for kerning
          clr.b \outPrefix\_subs_lastLiteral
        POPREGS
        rts
      
      ;=====
      ; 
      ;=====
      
      \outPrefix\_subs_doLineFlushUpdate:
        move.l d7,-(a7)
;         moveq #(subs_maxIterationsPerLineFlush-1),d7
        move.w \outPrefix\_subs_maxIterationsPerLineFlush,d7
        @mainLoop:
          ; d1 = output width in patterns
          move.w \outPrefix\_subs_currentLineX,d0
          move.w d0,d1
          addq.w #7,d1
          lsr.w #3,d1
          ; d2 = current flush position in patterns
          move.w \outPrefix\_subs_lineFlushX,d2
  ;        lsr.w #3,d2
          m_bge_far.w d2,d1,@outputDone
            ; d3 = next output width
            ; (4 patterns, unless fewer than that available)
            moveq #4,d3
            move.w d1,d4
            sub.w d2,d4
            m_bge.w d4,d3,@widthLimitNotReached
              move.w d4,d3
            @widthLimitNotReached:
            
            ; update flushX in memory
  ;           move.w d2,d4
  ;           add.w d3,d4
  ;           move.w d4,\outPrefix\_subs_lineFlushX
            add.w d3,\outPrefix\_subs_lineFlushX
            
            ; a2 = src
            lea \outPrefix\_subs_lineCompBuf,a2
            ; compute offset
            move.w d2,d4
  ;          addi.w #7,d4
            ; divide by 8 to get number of tiles
  ;          lsr.w #3,d2
            ; multiply by buffer height (10) to get base target
            asl.w #1,d2
            move.w d2,d1
            asl.w #2,d2
            add.w d1,d2
            ; a2 = start of base src pattern
            adda.w d2,a2
            
            ; use external allocation routine if defined
            if def(\outPrefix\_allocSubtitleTiles_external)
              move.w d3,d1
              ; d1 = number of tiles to allocate
              lsl.w d1
              ; d1 = number of 4-pattern blocks to allocate
    ;           lsr.w d1
              jsr \outPrefix\_allocSubtitleTiles_external
            else
              ; otherwise, use internal system
              jsr \outPrefix\_allocSubtitleTiles
            endif
            
            ; now, d0 = target tile num
            ; save to d5 for use when generating sprite
            move.w d0,d5
            
            ; set up vdp write
            lea 0xC00000,a3
            ; high word
            asl.w #5,d0
            move.w d0,d1
            andi.w #0x3FFF,d0
            ori.w #0x4000,d0
            move.w d0,4(a3)
            ; low word
            rol.w #2,d1
            andi.w #0x3,d1
            move.w d1,4(a3)
            
            ; output next patterns
            ; save sprite width
            PUSHREGS d3
              ; convert to loop counter
              subq.w #1,d3
              @patternGenLoop:
                bsr \outPrefix\_subs_sendPatternCol
                dbf d3,@patternGenLoop
            POPREGS
            
            ;=====
            ; output sprite for patterns
            ;=====
            
            ; a1 = back buf struct
            ; TODO: should have this preloaded and shared with sendPatternCol
            bsr \outPrefix\_subs_getBackSubBuf
            
            ; a0 = dst
            lea subs_bufStruct_spriteQueue(a1),a0
            move.w subs_bufStruct_spriteQueuePutpos(a1),d0
            adda.w d0,a0
            
            ; y
            move.w subs_bufStruct_currentLineNum(a1),d0
            ; 16-pixel row height
            asl.w #4,d0
            addi.w #0x80,d0
            move.w d0,(a0)+
            
            ; size+dummy link
            subq.w #1,d3
            asl.w #8,d3
            asl.w #2,d3
            ; height = 16px
            bset.l #8,d3
            move.w d3,(a0)+
            
            ; flags+pattern
            move.w subs_bufStruct_targetPalette(a1),d0
            asl.w #8,d0
            asl.w #5,d0
            ; set priority bit
            ori.w #0x8000,d0
            ; pattern num
            or.w d5,d0
            move.w d0,(a0)+
            
            ; x
            ; d0 = base x for line
  ;          move.w \outPrefix\_subs_currentLineX,d0
            move.w #256,d1
            sub.w \outPrefix\_subs_currentLineX,d1
            lsr.w d1
            ; d4 = current pixel x-offset within buffer
            asl.w #3,d4
            ; add to base pos
            add.w d4,d1
            ; add sprite base
            addi.w #0x80,d1
            move.w d1,(a0)
            
            ; update dst
            addi.w #8,subs_bufStruct_spriteQueuePutpos(a1)
            
            dbf d7,@mainLoop
          move.l (a7)+,d7
          rts
        @outputDone:
        move.l (a7)+,d7
        
        ; increment line num
        bsr \outPrefix\_subs_getBackSubBuf
        addi.w #1,subs_bufStruct_currentLineNum(a1)
        
        ;=====
        ; if line flush finished, and \outPrefix\_subs_lineFinalizeNeeded
        ; is nonzero, do finalization update
        ;=====
        
        tst.b \outPrefix\_subs_lineFinalizeNeeded
        beq.s @noFinalizeNeeded
          ; d2 = group num
          move.w subs_bufStruct_currentGroupNum(a1),d2
          asl.w #1,d2
          ; d2 = base y from table
          lea \outPrefix\_subs_lineBaseYArray,a2
          move.w (a2,d2.w),d2
          
          ; apply y-offset based on line count
          ; (16-pixel line separation = shift up 8 pixels per line)
          move.w subs_bufStruct_currentLineNum(a1),d3
          ; line numbers are preincremented, so subtract 1 to get correct value
;           subq.w #1,d3
          asl.w #3,d3
          sub.w d3,d2
          
          ; d0 = start of sprites for current group
          move.w subs_bufStruct_spriteQueueBasePutpos(a1),d0
          ; d1 = end pos
          move.w subs_bufStruct_spriteQueuePutpos(a1),d1
          ; a2 = srcptr
          lea subs_bufStruct_spriteQueue(a1),a2
          
          @spriteFinalizeLoop:
            ; done when basepos = current pos
            cmp.w d0,d1
            beq.s @spriteFinalizeLoopDone
            
            ; d3 = base y-pos
;            move.w (a2,d0.w),d3
            ; apply offset
            add.w d2,(a2,d0.w)
            
            ; move to next sprite
            addq.w #8,d0
            bra.s @spriteFinalizeLoop
          @spriteFinalizeLoopDone:
          
          ; move to next group
          ; base putpos = current putpos
          move.w d0,subs_bufStruct_spriteQueueBasePutpos(a1)
          ; increment group num
          addq.w #1,subs_bufStruct_currentGroupNum(a1)
          ; reset line count
          clr.w subs_bufStruct_currentLineNum(a1)
          
          ; clear finalize flag
          clr.b \outPrefix\_subs_lineFinalizeNeeded
        @noFinalizeNeeded:
        
        ; reset line x
        clr.w \outPrefix\_subs_currentLineX
        ; clear flush flag
        clr.b \outPrefix\_subs_lineFlushInProgress
        rts
      
      ;=====
      ; returns d0 = num of tile to allocate
      ;=====
      
      \outPrefix\_allocSubtitleTiles:
        movea.l \outPrefix\_tileAllocListAddr,a0
        move.w \outPrefix\_tileAllocListPos,d1
        clr.w d0
        @retry:
        move.b (a0,d1.w),d0
        addq.b #1,d1
        cmpi.b #0xFF,d0
        bne.s @done
;           cmp.b (a0,d1.w),d0
          ; terminator sequence = FF 00
          tst.b (a0,d1.w)
          bne.s @done
            moveq #0,d1
            bra.s @retry
        @done:
        move.w d1,\outPrefix\_tileAllocListPos
        
;         andi.w #0x00FF,d0
        lsl.w #3,d0
        rts
      
      ;=====
      ; a2 = src
      ; a3 = VDP data port pointer
      ;=====
      
      \outPrefix\_subs_sendPatternCol:
        PUSHREGS d3-d6
          ; a0 = dst
  ;        lea \outPrefix\_subs_patOutputBuf,a0
          
          ; a0 = pat comp buf main
          ; a1 = pat comb buf remainder
          lea \outPrefix\_subs_patCompBufA+(subs_char_yPlacement),a0
          lea \outPrefix\_subs_patCompBufB+(subs_char_yPlacement),a1
          ; a4 = shadow comp buf main
          ; a5 = shadow comp buf remainder
          lea \outPrefix\_subs_shadowCompBufA+(subs_char_yPlacement),a4
          lea \outPrefix\_subs_shadowCompBufB+(subs_char_yPlacement),a5
          ; swap parity and exchange buffers to match if needed
          bchg.b #1,\outPrefix\_subs_compBufParity
          bne.s @noParitySwap
            exg.l a0,a1
            exg.l a4,a5
          @noParitySwap:
          
          PUSHREGS a0/a4
          
            ;=====
            ; generate horizontally-shifted text and shadow buffers
            ;=====
            
            ; d0 = loop counter
            moveq #subs_lineCompBuf_pixelH-1,d0
            ; d4 = this row's shadow remainder
            move.b (a4),d4
            ; clear top row of shadow, as it otherwise never gets reset
            clr.b -1(a4)
            clr.b -1(a5)
            @textShiftLoop:
              ; d1 = fetch next row
              move.b (a2)+,d1
              ; d3 = copy of raw contents
              move.b d1,d3
              ; d2 = remainder from shift
              clr.b d2
              ; shift right one pixel
              lsr.b d1
              ; shifted-out pixel goes to remainder
              bcc.s @noTextShiftCarry
                bset #7,d2
              @noTextShiftCarry:
              ; compose with previous remainder
              or.b (a0),d1
              
              ; write to output
              move.b d1,(a0)+
              ; set new remainder
              move.b d2,(a1)+
              
              ; d3 = OR raw input with right-shifted version
              or.b d1,d3
              ; d2 = remainder from shift
              clr.b d2
              ; right shift text by another pixel
              lsr.b d1
              ; shifted-out pixel goes to shadow remainder
              bcc.s @noShadowShiftCarry
                bset #7,d2
              @noShadowShiftCarry:
              ; OR with unshifted version
              or.b d3,d1
              ; compose with previous shadow remainder
  ;              or.b (a4),d1
              or.b d4,d1
              
              ; write shadow to output
              ; (combining with result from previous row)
              or.b d1,(a4)+
              ; set new shadow remainder
              move.b d2,(a5)+
              
              ; propagate to row above
              or.b d1,-2(a4)
;              or.b d2,-2(a5)
              
              ; d4 = next row's shadow remainder
              move.b (a4),d4
              
              ; propagate to row below
              move.b d1,(a4)
;              move.b d2,(a5)
              
              dbf d0,@textShiftLoop
          
          POPREGS
          
          ;=====
          ; color-convert and output
          ;=====
          
          ; a1 = back buffer pointer
          bsr \outPrefix\_subs_getBackSubBuf
          ; d4 = text color
          move.b subs_bufStruct_fgColor(a1),d4
          ; d5 = shadow color
          move.b subs_bufStruct_bgColor(a1),d5
          
          ; output top filler
          if subs_char_yPlacement>0
            rept subs_char_yPlacement
              move.l #0,(a3)
            endr
          endif
          
          ; output all rows which possibly contain content
          moveq #(subs_lineCompBuf_pixelH+2)-1,d0
          lea.l -1(a0),a0
          lea.l -1(a4),a4
          @outputLoop:
            ; d1 = text buf line
            move.b (a0)+,d1
            ; d2 = shadow buf line
            move.b (a4)+,d2
            
            ; d3 = output longword
            clr.l d3
            
            ; skip calculations if both line buffers empty
            move.b d1,d6
            or.b d2,d6
            beq.s @colorConvLoop_done
              ; d6 = loop counter for 8 pixels in pattern row
              moveq #8-1,d6
              @colorConvLoop:
                asl.l #4,d3
                
                ; check if text pixel exists
                asl.b d1
                bcc.s @noText
                  ; place text pixel
                  or.b d4,d3
                  ; ignore shadow pixel
                  asl.b d2
                  bra.s @colorConvLoopEnd
                @noText:
                
                ; check if shadow pixel exists
                asl.b d2
                bcc.s @noShadow
                  ; place shadow pixel
                  or.b d5,d3
                @noShadow:
                
                @colorConvLoopEnd:
                dbf d6,@colorConvLoop
            @colorConvLoop_done:
            
            ; write to output
            move.l d3,(a3)
              
            dbf d0,@outputLoop
          
          ; output bottom filler
          if subs_char_bottomFiller>0
            rept subs_char_bottomFiller
              move.l #0,(a3)
            endr
          endif
          
        POPREGS
        rts
      
      ;=====
      ; returns a1 = pointer to front (displayed) subtitle buf struct
      ;=====
      
      \outPrefix\_subs_getFrontSubBuf:
        lea \outPrefix\_subs_bufStructA,a1
        tst.b \outPrefix\_subs_frontBufParity
        bne.s @done
          lea \outPrefix\_subs_bufStructB,a1
        @done:
        rts
      
      ;=====
      ; returns a1 = pointer to back (non-displayed) subtitle buf struct
      ;=====
      
      \outPrefix\_subs_getBackSubBuf:
        lea \outPrefix\_subs_bufStructA,a1
        tst.b \outPrefix\_subs_frontBufParity
        beq.s @done
          lea \outPrefix\_subs_bufStructB,a1
        @done:
        rts
      
      ;=====
      ; a1 = subtitle buf struct pointer
      ;=====
      
      \outPrefix\_subs_resetSubBuf:
        PUSHREGS a1/d0
          ; clear everything
          move.w #(subs_bufStruct_SIZE/4)-1,d0
          @loop:
            clr.l (a1)+
            dbf d0,@loop
        POPREGS
        ; reset properties that are inherited from global values
        move.b \outPrefix\_subs_bgColor,subs_bufStruct_bgColor(a1)
        move.b \outPrefix\_subs_fgColor,subs_bufStruct_fgColor(a1)
        move.w \outPrefix\_subs_targetPalette,subs_bufStruct_targetPalette(a1)
        rts
      
      ;=====
      ; start new subtitle script
      ; 
      ; a2 = script src
      ;=====
      
      \outPrefix\_subs_startNewScript:
        PUSHREGS a0/d0
          ; reset variable block
          ; a0 = dst
          lea \outPrefix\_subtitleVarBlock_start,a0
          ; d0 = loop counter for clear
          move.w #((\outPrefix\_subtitleVarBlock_end-\outPrefix\_subtitleVarBlock_start)/4)-1,d0
          @loop:
            clr.l (a0)+
            dbf d0,@loop
          
          ; reset timer
          ; (currently meaningless since this is in the variable block cleared
          ; above, but i may move it to main memory at some point in order to
          ; make sure it continues ticking even if we don't run the engine on some
          ; frames due to not having possession of word ram.)
          clr.w \outPrefix\_subs_timer
          ; set new script ptr
          move.l a2,\outPrefix\_subs_scriptPtr
          ; enable engine
          move.b #1,\outPrefix\_subs_engineOn
        POPREGS
        rts
      
      ;=====
      ; a3 = vdp data port pointer
      ; d0 = target cram index (0x0-0x3F, word-length)
      ; d1 = color
      ;=====
      
      \outPrefix\_subs_writeCramColor:
        ; set cram target
        asl.w d0
        ori.w #0xC000,d0
        move.w d0,4(a3)
        move.w #0,4(a3)
        ; write value
        move.w d1,(a3)
        rts
      
      ;=====
      ; 
      ;=====
      
      \outPrefix\_subs_overrideTargetColors:
        lea 0xC00000,a3
        ; a1 = front buffer
        bsr \outPrefix\_subs_getFrontSubBuf
        
        ; bg color
        move.w subs_bufStruct_targetPalette(a1),d0
        asl.w #4,d0
        PUSHREGS d0
          or.b subs_bufStruct_bgColor(a1),d0
          move.w #subs_bgColorValue,d1
          bsr.s \outPrefix\_subs_writeCramColor
        POPREGS
        
        ; fg color
        or.b subs_bufStruct_fgColor(a1),d0
        move.w #subs_fgColorValue,d1
        bra.s \outPrefix\_subs_writeCramColor
      
      ;=====
      ; entry point
      ;=====
      
      \outPrefix\_subtitleVsyncUpdate:
        ; do nothing if subtitles not on
        tst.b \outPrefix\_subs_engineOn
        beq.s @done
        
        ; increment timer
        addq.w #1,\outPrefix\_subs_timer
        
        ; override target palette colors if needed
        ; FIXME: do this in the regular palette update code instead?
;         tst.b \outPrefix\_subs_displayOn
;         beq.s @noPaletteOverride
;           bsr \outPrefix\_subs_overrideTargetColors
;         @noPaletteOverride:
        
        ; if a line flush is in progress, do line flush update and return
        tst.b \outPrefix\_subs_lineFlushInProgress
        beq.s @noLineFlush
          ; if vdp send inhibit is on, do nothing, and don't process script
          tst.b \outPrefix\_subs_inhibitVdpSend
          bne.s @noScriptUpdate
          bra \outPrefix\_subs_doLineFlushUpdate
        @noLineFlush:
        
        ; do script update if applicable
        movea.l \outPrefix\_subs_scriptPtr,a2
        cmpa.l #0,a2
        beq.s @noScriptUpdate
          bsr \outPrefix\_subs_doScriptUpdate
          move.l a2,\outPrefix\_subs_scriptPtr
          rts
        @noScriptUpdate:
        
        @done:
        rts
  endm
