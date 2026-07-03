;===============================================================================
; printing
;===============================================================================

talkProg_maxCharsPerFrame equ 3
  
  OPEN_FREESPACE fs_BIOS_eof
    textSpeed:
      dc.w 0x0000
  CLOSE_FREESPACE
  
  GET_ARRAY_SIZE printingFilesArray
arraySize = retInt
file_arrayIterator = 0
  while (file_arrayIterator<arraySize)
    GET_ARRAY_ELEM_STRING printingFilesArray,\#file_arrayIterator
;     PRINT "{retString}"
targetFileId equs "{retString}"
targetFileRefStr equs "F_{targetFileId}"

isBattleBlock = 0
    if (strcmp("{targetFileId}", "SMP0") || strcmp("{targetFileId}", "SMP1") || strcmp("{targetFileId}", "SMP2") || strcmp("{targetFileId}", "SMP3"))
isBattleBlock = 1
    endif

    PRINT "Assembling printing file: {targetFileId}"

    OPEN_FILE {targetFileRefStr}

      ;================================================
      ; unified printing system
      ;================================================
      
      ; the original game manages to have no less than 8 distinct text
      ; printing systems scattered across its various modules, all of
      ; which do more or less the same thing except with mostly minor
      ; differences in VRAM targets, addressing modes, etc.
      ; there's really no reason to subject ourselves to hacking every
      ; single one of those independently, so this new "unified" printer
      ; does the job of all of them, changing constants to variable
      ; parameters where appropriate.
      ; the various top-level printing calls now set up these variables
      ; appropriately and call the main print code.
      
      OPEN_FREESPACE fs_{targetFileId}_fontBlock
        EVEN
        
        ; d0 = initial x-pos (in 4px units)
        ; d1 = initial y-pos (in 4px units)
        ; a0 = string pointer
        ; a5 = vdp control port pointer
        ; a6 = vdp data port pointer
        ; {targetFileId}_print_baseX = x-position to which we reset
        ;   after a line break
        {targetFileId}_uniPrint:
          ; TODO: don't need this anymore?
          move.w d0,{targetFileId}_print_x
          move.w d1,{targetFileId}_print_y
          ; convert x-pos to pixel units
          lsl.w #2,d0
          move.w d0,{targetFileId}_uniPrint_pixelX
          lsl.w #2,d1
          move.w d1,{targetFileId}_uniPrint_pixelY
          clr.b {targetFileId}_uniPrint_skipButtonPressed
          ; !!! drop through !!!
        ; alternate entry point for preserving existing x/y
        {targetFileId}_uniPrint_continue:
          ; reset font
          clr.w {targetFileId}_uniPrint_fontNum
          ; reset kerning
          clr.w {targetFileId}_uniPrint_lastLiteral
          @loop:
            ; fetch next byte of string
            clr.w d7
            move.b (a0)+,d7
            beq.s @done
            
            bpl.s @notDte
            @dte:
              lea {targetFileId}_dteTable,a1
              asl.b #1,d7
              
              bchg.b #0,{targetFileId}_uniPrint_dteFlag
              beq.s @dte_first
              @dte_second:
                addq.b #1,d7
                bra.s @dte_done
              @dte_first:
                suba.w #1,a0
              @dte_done:
              move.b (a1,d7.w),d7
              bra.s @literal
            @notDte:
            cmpi.b #0x20,d7
            bhs.s @notOp
;               ext.w d7
              move.w d7,d0
              lsl.w #2,d0
              lea @opHandlerTable(pc),a1
              movea.l (a1,d0.w),a1
              jsr (a1)
;               jsr (a1,d0.w)
              bra.s @loop
            @notOp:
            @literal:
            bsr.s {targetFileId}_uniPrint_printChar
            
            ; do dialogue delay if applicable
            if def({targetFileId}_doDialogueDelay)
              tst.b {targetFileId}_uniPrint_isSystemString
              bne.s @noDelay
                jsr {targetFileId}_doDialogueDelay
              @noDelay:
            endif
            
            bra.s @loop
          @done:
          ; update tile-level position
          ; (needed for some routines which add to the final values to
          ; e.g. advance to the next line)
          ; some routines also expect to get back these values in d0/d1,
          ; so we try to accommodate
          move.w {targetFileId}_uniPrint_pixelX,d0
          lsr.w #2,d0
          move.w d0,{targetFileId}_print_x
          move.w {targetFileId}_uniPrint_pixelY,d1
          lsr.w #2,d1
          move.w d1,{targetFileId}_print_y
          rts
          @opHandlerTable:
            ; 00 = dummy (hardcoded end-of-string)
            dc.l 0x00000000
            ; 01 = dummy
            dc.l 0x00000000
            ; 02 = char_op_redirect_FFXXXX
            dc.l {targetFileId}_uniPrint_handleTextJump
            ; 03 = char_op_redirect_20XXXX
            dc.l {targetFileId}_uniPrint_handleTextJump
            ; 04 = char_op_redirect_21XXXX
            dc.l {targetFileId}_uniPrint_handleTextJump
            ; 05 = char_op_redirect_22XXXX
            dc.l {targetFileId}_uniPrint_handleTextJump
            ; 06 = char_op_redirect_23XXXX
            dc.l {targetFileId}_uniPrint_handleTextJump
            ; 07 = dummy
            dc.l 0x00000000
            ; 08 = dummy
            dc.l 0x00000000
            ; 09 = dummy
            dc.l 0x00000000
            ; 0A = dummy
            dc.l 0x00000000
            ; 0B = wait (if exists in module)
;             if def({targetFileId}_doDialogueWait)
              dc.l {targetFileId}_uniPrint_handleWait
;             else
;               dc.l 0x00000000
;             endif
            ; 0C = 4px linebreak
            dc.l {targetFileId}_uniPrint_handleBr4px
            ; 0D = linebreak
            dc.l {targetFileId}_uniPrint_handleLinebreak
            ; 0E = toggle overwrite mode
            dc.l {targetFileId}_uniPrint_handleToggleOverwriteMode
            ; 0F = reset x-pos
            dc.l {targetFileId}_uniPrint_handleResetX
            ; 10 = set font
            dc.l {targetFileId}_uniPrint_handleSetFont
        
        ;=======================
        ; character print routine
        ;
        ; d7 = word-extended char id
        ;=======================
        
        {targetFileId}_uniPrint_printChar:
          ; TODO: very wasteful, but this is what the original game does
          PUSHREGS d0-d7/a0-a6
            ; compute kerning and add to initial x-pos
            move.w d7,d0
            move.w {targetFileId}_uniPrint_lastLiteral,d1
            jsr {targetFileId}_getCharKerning
            ext.w d0
  ;           move.w {targetFileId}_uniPrint_pixelX
            add.w d0,{targetFileId}_uniPrint_pixelX
            
            ; save char id for future kerning
            move.w d7,{targetFileId}_uniPrint_lastLiteral
            ; convert char id from codepoint to raw glyph index
            subi.w #char_extendedCodesEnd,d7
            
            ;=====
            ; a0 = pointer to pattern buffer dst base
            ;=====
            
            ; a0 = buffer base pos
            movea.l {targetFileId}_uniPrint_fontPatternCompositeBufPtr,a0
            
            ; compute row offset from y-pos
            move.w {targetFileId}_uniPrint_pixelY,d1
            ; d6 = fine pixel offset, for later use
            ; (never mind, we don't need this since we're assuming
            ; 4px granularity)
;             move.w d1,d6
;             andi.w #0x7,d6
            ; d1 = number of rows from start
            lsr.w #3,d1
            ; multiply by number of bytes per row
            move.w {targetFileId}_uniPrint_patternRowSpacing,d2
            mulu.w d2,d1
            ; add to base
;             adda.l d1,a0
            
            ; d2 = base pattern = 8-pixel strip corresponding to pixelX
            ; divide by 8, multiply by pattern size
            move.w {targetFileId}_uniPrint_pixelX,d0
;             clr.l d2
            move.w d0,d2
;             and.w #0xFFF8,d2
            lsr.w #3,d2
            lsl.w #5,d2
            add.w d2,d1
            
            add.w {targetFileId}_uniPrint_vramOffset,d1
            
            ; save total offset for future vram address calculation
            move.w d1,-(a7)
              adda.w d1,a0
              ; d5 = (8-fineX) =  shift amount for input bitmap
              moveq #8,d5
              andi.w #0x7,d0
              ; d4 = fineX
              move.w d0,d4
              sub.w d0,d5
              
              ; save base position as src for later vram send
              move.l a0,{targetFileId}_uniPrint_fontPatternCompositeBufUpdatePtr
              
              ;=====
              ; a1 = pointer to char bitmap
              ;=====
              
              move.w {targetFileId}_uniPrint_fontNum,d0
              move.w d0,d1
              lsl.w #2,d1
              lea {targetFileId}_uniPrint_glyphTable(pc),a1
              movea.l (a1,d1.w),a1
              move.w d7,d2
              mulu.w #bytesPerFontChar,d2
              adda.w d2,a1
              
              ;=====
              ; do width calculations
              ;=====
              
              ; d3 = width of symbol being printed
              lea {targetFileId}_uniPrint_widthTable(pc),a2
              movea.l (a2,d1.w),a2
              move.b (a2,d7.w),d3
              ext.w d3
              
              ; determine how many patterns we're covering horizontally,
              ; minus one
              ; ((fineX + width) / 8)
              add.w d3,d4
              lsr.w #3,d4
  ;             addq.w #1,d4
              move.w d4,{targetFileId}_uniPrint_currentTransferWidth
              
              ;=====
              ; determine line count for first/second transfer
              ;=====
              
              ; HACK: again, assuming 4px granularity, so the only
              ; options are:
              ; - 0px interval
              ;   - 1 line start pad
              ;   - 7 lines upper row
              ;   - 3 lines lower row
              ;   - 1 line end pad
              ; - 4px interval
              ;   - 1 line start pad
              ;   - 3 lines upper row
              ;   - 7 lines lower row
              ;   - 1 line end pad
              
              ; a3 = base pos for buffer pattern row, so we can advance
              ; to the top of the next row later
              movea.l a0,a3
              
              ; d4 = first transfer, d2 = second
              moveq #8-1,d4
              moveq #4-1,d2
              btst #2,{targetFileId}_uniPrint_pixelX
              beq.s @yInterval0px
                exg d4,d2
                ; skip 4 pixel rows within the target pattern
                adda.w #4*4,a0
              @yInterval0px:

              ; save updated width
              add.w d3,{targetFileId}_uniPrint_pixelX
              
              move.w d2,-(a7)
                ;=====
                ; skip top pad row
                ;=====
                
;                 adda.w #4*fontCharPrePadLines,a0
                
                ;=====
                ; do top-row composition
                ;=====
                
                bsr {targetFileId}_uniPrint_composeToDst
                
              move.w (a7)+,d4
            
              ; HACK: assume transfer covers 2 patterns vertically
              ; (it always will for the 4-pixel vertical granularity that we're
              ; actually using)
              
              ;=====
              ; update variables for bottom row
              ;=====
              
              ; advance dst to next pattern row
              movea.l a3,a0
;               move.w {targetFileId}_uniPrint_patternRowSpacing,d0
;               ext.l d0
;               adda.w d0,a0
              adda.w {targetFileId}_uniPrint_patternRowSpacing,a0
              
              ;=====
              ; do bottom-row composition
              ;=====
              
              bsr {targetFileId}_uniPrint_composeToDst
              
              ; compose 16-px-wide area
            ; retrieve vram offset of target area
            move.w (a7)+,d0
            
            ;=====
            ; send updated area to vram (if needed)
            ;=====
            
            tst.b {targetFileId}_uniPrint_noSendAfterCharPrint
            bne.s @noUpdatedAreaSend
              add.w {targetFileId}_uniPrint_baseVramAddr,d0
              BIOS_SET_VRAM_WRITE_ADDR
              
              ; HACK: again assuming 2-pattern-high area
              
              movea.l {targetFileId}_uniPrint_fontPatternCompositeBufUpdatePtr,a0
              
              ; send needed number of patterns horizontally
              move.w {targetFileId}_uniPrint_currentTransferWidth,d7
              lsl.w #3,d7
              addq.w #7,d7
              move.l d7,-(a7)
                move.l a0,-(a7)
                  @sendLoop1:
                    move.l (a0)+,(a6)
                    dbf d7,@sendLoop1
                movea.l (a7)+,a0
                
                ; advance to next row in src/dst
                adda.w {targetFileId}_uniPrint_patternRowSpacing,a0
                add.w {targetFileId}_uniPrint_patternRowSpacing,d0
                BIOS_SET_VRAM_WRITE_ADDR
              move.l (a7)+,d7
              @sendLoop2:
                move.l (a0)+,(a6)
                dbf d7,@sendLoop2
            @noUpdatedAreaSend:
            
          POPREGS
          rts
        
        ;=======================
        ; a0 = dst
        ; a1 = src
        ; d4 = row count (do not cross pattern boundaries)
        ; d5 = left shift amount for src
        ; {targetFileId}_uniPrint_currentTransferWidth
        ;   = zero if one pattern wide, nonzero if two
        ;=======================
        
        {targetFileId}_uniPrint_composeToDst:
          ; d2/d6 = foreground composition values for left/right pixels
          move.b {targetFileId}_uniPrint_fgColor,d2
          move.b d2,d6
          andi.b #0xF0,d2
          andi.b #0x0F,d6
          @loop:
            ;=====
            ; left-shift raw bitmap line by (8-fineX) to get 1bpp composition
            ; data for the current row
            ;=====
            
            clr.w d0
            move.b (a1)+,d0
            lsl.w d5,d0
            
            ;=====
            ; perform composition on left half
            ;=====
            
            tst.b {targetFileId}_uniPrint_overwriteModeOn
            beq.s @notOwMode1
              bsr.s {targetFileId}_uniPrint_composePattern_overwrite
              bra.s @owMode1Done
            @notOwMode1:
              bsr.s {targetFileId}_uniPrint_composePattern
            @owMode1Done:
              
;             adda.w #-4,a0
            
            ;=====
            ; if transfer is only one pattern wide, we're done
            ;=====
            
            tst.w {targetFileId}_uniPrint_currentTransferWidth
            beq.s @nextNoAdv
            
            ;=====
            ; perform composition on right half
            ;=====
            
            ; advance to next pattern horizontally
            adda.w #vdp_patternSize-4,a0
            
;             bsr.s {targetFileId}_uniPrint_composePattern
            tst.b {targetFileId}_uniPrint_overwriteModeOn
            beq.s @notOwMode2
              bsr.s {targetFileId}_uniPrint_composePattern_overwrite
              bra.s @owMode2Done
            @notOwMode2:
              bsr.s {targetFileId}_uniPrint_composePattern
            @owMode2Done:
            
;             adda.w #-(vdp_patternSize+4),a0
            adda.w #-vdp_patternSize,a0
          
;             @next:
;             ; advance to next row
;             adda.w #4,a0
            @nextNoAdv:
            dbf d4,@loop
          rts
        
        ; d0 = 1bpp data (only upper byte of word is processed)
        {targetFileId}_uniPrint_composePattern:
          ; d3 = counter for bytes to process
          moveq #3,d3
          @loop:
;             move.b {targetFileId}_uniPrint_bgColor,d1
            move.b (a0),d1
            
            lsl.w d0
            bcc.s @leftNotFg
              andi.b #0x0F,d1
              or.b d2,d1
            @leftNotFg:
            
            lsl.w d0
            bcc.s @rightNotFg
              andi.b #0xF0,d1
              or.b d6,d1
            @rightNotFg:
            
            move.b d1,(a0)+
            dbf d3,@loop
          rts
        
        ; performs original game's behavior of overwriting non-fg pixels
        ; with the background color
        {targetFileId}_uniPrint_composePattern_overwrite:
          ; d3 = counter for bytes to process
          moveq #3,d3
          @loop:
            move.b {targetFileId}_uniPrint_bgColor,d1
            
            lsl.w d0
            bcc.s @leftNotFg
              andi.b #0x0F,d1
              or.b d2,d1
            @leftNotFg:
            
            lsl.w d0
            bcc.s @rightNotFg
              andi.b #0xF0,d1
              or.b d6,d1
            @rightNotFg:
            
            move.b d1,(a0)+
            dbf d3,@loop
          rts
          
        ;=======================
        ; op handlers
        ;=======================

        {targetFileId}_uniPrint_handleTextJump:
          ; look up third byte from table using opcode
          clr.l d1
          subq.b #char_op_redirect_FFXXXX,d7
          lea @targetTable(pc),a1
          move.b (a1,d7.w),d1
          swap d1
          
          ; fetch low word of target address
          move.b (a0)+,d1
          lsl.w #8,d1
          move.b (a0)+,d1
          
          ; set as new src
          movea.l d1,a0
          rts
          @targetTable:
          dc.b 0xFF
          dc.b 0x20
          dc.b 0x21
          dc.b 0x22
          dc.b 0x23
        EVEN
        
        {targetFileId}_uniPrint_handleWait:
          if def({targetFileId}_doDialogueWait)
            jsr {targetFileId}_doDialogueWait
          endif
          clr.b {targetFileId}_uniPrint_skipButtonPressed
          ; original logic obviously doesn't clear these, so we do it manually
          clr.w {targetFileId}_uniPrint_pixelX
          clr.w {targetFileId}_uniPrint_pixelY
          clr.w {targetFileId}_uniPrint_lastLiteral
          rts
        
        {targetFileId}_uniPrint_handleLinebreak:
          ; TODO?
;           addq.w #4,{targetFileId}_print_y
;           move.w {targetFileId}_print_baseX,{targetFileId}_print_x
          ; x = baseX
          move.w {targetFileId}_print_baseX,d0
          lsl.w #2,d0
          move.w d0,{targetFileId}_uniPrint_pixelX
          ; y += 16
          addi.w #16,{targetFileId}_uniPrint_pixelY
          clr.w {targetFileId}_uniPrint_lastLiteral
          rts
        
        {targetFileId}_uniPrint_handleBr4px:
          ; TODO: remove?
;           addq.w #1,{targetFileId}_print_y
          addq.w #4,{targetFileId}_uniPrint_pixelY
          rts
        
        {targetFileId}_uniPrint_handleToggleOverwriteMode:
          bchg.b #0,{targetFileId}_uniPrint_overwriteModeOn
          rts
          
        {targetFileId}_uniPrint_handleResetX:
          clr.w {targetFileId}_uniPrint_pixelX
          rts
          
        {targetFileId}_uniPrint_handleSetFont:
          clr.w d0
          move.b (a0)+,d0
          move.w d0,{targetFileId}_uniPrint_fontNum
          rts
        
        ;=======================
        ; kerning
        ;=======================
        
        ;=====
        ; d0 = current char
        ; d1 = previous char
        ; 
        ; returns d0 = SIGNED BYTE-LENGTH kerning offset
        ;=====
        
        {targetFileId}_getCharKerning:
          PUSHREGS d1-d3/a2-a3
            ;=====
            ; convert inputs from codepoints to raw indices
            ;=====
            
            ; ensure word-length
            andi.w #0x00FF,d0
            andi.w #0x00FF,d1
            subi.w #char_extendedCodesEnd,d0
            bcs @done_null
;             subi.w #char_extendedCodesEnd,d1
;             bcs @done_null
            tst.w d1
            beq @done_null
            
            ;=====
            ; get kerning index/data pointers for target font
            ;=====
            
            ; d2 = font num*4
            move.w {targetFileId}_uniPrint_fontNum,d2
            asl.w #2,d2
            ; a2 = index pointer
            lea {targetFileId}_uniPrint_kerningIndexTable,a2
            movea.l (a2,d2.w),a2
            ; a3 = data pointer
            lea {targetFileId}_uniPrint_kerningDataTable,a3
            movea.l (a3,d2.w),a3
          
            ;=====
            ; first, check if current character
            ; has a no-kerning marker (0xFFFF) in the index.
            ; if so, there are no characters it can be kerned against,
            ; so use the null kerning.
            ;=====
            
  ;           ; prev char
  ;           move.w d1,d2
  ;           asl.w d2
  ;           move.w (a2,d2.w),d2
  ;           cmpi.w #0xFFFF,d2
  ;           beq.s @done_null
            
            ; next char
  ;          move.w d0,d2
            asl.w d0
            move.w (a2,d0.w),d2
            cmpi.w #0xFFFF,d2
            beq.s @done_null
          
            ;=====
            ; look up kerning
            ;=====
            
            ; a3 = pointer to data start
            adda.w d2,a3
            ; d2 = default kerning value (initially -1)
            moveq #-1,d2
            
            @checkLoop:
              ; d0 = next byte
              move.b (a3)+,d0
              
              cmpi.b #0xF0,d0
              ; check for 0xF0 == terminator
              ; if terminator, assume null kerning
              beq.s @done_null
              ; if 0xFX, this is a kerning value change command
              blo.s @notIncrement
                ; kerning += signed value
                add.b d0,d2
                bra.s @checkLoop
              @notIncrement:
              
              ; 0xE0-0xEF = repeat
              cmpi.b #0xE0,d0
              blo.s @notRepeat
                ; d3 = base value for repeat
                move.b (a3)+,d3
                ; no match if prev char < range base
                cmp.b d3,d1
                blo.s @checkLoop
                
                ; d3 = upper value of range
                andi.b #0xF,d0
                add.b d0,d3
                addi.b #kerning_runLenBase,d3
                ; no match if prev char >= range limit
                cmp.b d3,d1
                bhs.s @checkLoop
                bra.s @matched
              @notRepeat:
              
              ; literal
              ; if ID of previous character, return current kerning
              cmp.b d1,d0
              bne.s @checkLoop
              
            @matched:
            ; return current kerning
            move.b d2,d0
            ; look up global kerning for target font
            move.w {targetFileId}_uniPrint_fontNum,d2
            lea {targetFileId}_uniPrint_defaultKerningOffsetTable,a2
  ;           move.b (a2,d2.w),d1
  ;           add.b d1,d0
            add.b (a2,d2.w),d0
            bra.s @done
            
            @done_null:
              ; no kerning
              clr.b d0
  ;            bra @done
            
            @done:
          POPREGS
          rts
        
        ;=======================
        ; font data
        ;=======================
        
        {targetFileId}_dteTable:
          incbin "out/script/script_dictionary_2b.bin"
        
        {targetFileId}_font_std_glyphs:
          incbin "out/font/std/font.bin"
        {targetFileId}_font_std_widthData:
          incbin "out/font/std/width.bin"
        EVEN
        {targetFileId}_font_std_kerningIndex:
          incbin "out/font/std/kerning_index.bin"
        {targetFileId}_font_std_kerningData:
          incbin "out/font/std/kerning_data.bin"
        
        {targetFileId}_font_stdItalic_glyphs:
          incbin "out/font/std_italic/font.bin"
        {targetFileId}_font_stdItalic_widthData:
          incbin "out/font/std_italic/width.bin"
        EVEN
        {targetFileId}_font_stdItalic_kerningIndex:
          incbin "out/font/std_italic/kerning_index.bin"
        {targetFileId}_font_stdItalic_kerningData:
          incbin "out/font/std_italic/kerning_data.bin"
        
        if isBattleBlock
          {targetFileId}_font_stdNarrow_glyphs:
            incbin "out/font/std_narrow/font.bin"
          {targetFileId}_font_stdNarrow_widthData:
            incbin "out/font/std_narrow/width.bin"
          EVEN
          {targetFileId}_font_stdNarrow_kerningIndex:
            incbin "out/font/std_narrow/kerning_index.bin"
          {targetFileId}_font_stdNarrow_kerningData:
            incbin "out/font/std_narrow/kerning_data.bin"
        endif
        
        EVEN
        
        ;=======================
        ; font tables
        ;=======================
        
        ; NOTE: use of def() here means these must lexically follow
        ; the actual fonts
        
        {targetFileId}_uniPrint_glyphTable:
          ; std
          dc.l {targetFileId}_font_std_glyphs
          dc.l {targetFileId}_font_stdItalic_glyphs
          WRITE_LONG_IF_EXISTS {targetFileId}_font_stdNarrow_glyphs
        
        {targetFileId}_uniPrint_widthTable:
          ; std
          dc.l {targetFileId}_font_std_widthData
          dc.l {targetFileId}_font_stdItalic_widthData
          WRITE_LONG_IF_EXISTS {targetFileId}_font_stdNarrow_widthData
        
        {targetFileId}_uniPrint_kerningIndexTable:
          ; std
          dc.l {targetFileId}_font_std_kerningIndex
          dc.l {targetFileId}_font_stdItalic_kerningIndex
          WRITE_LONG_IF_EXISTS {targetFileId}_font_stdNarrow_kerningIndex
        
        {targetFileId}_uniPrint_kerningDataTable:
          ; std
          dc.l {targetFileId}_font_std_kerningData
          dc.l {targetFileId}_font_stdItalic_kerningData
          WRITE_LONG_IF_EXISTS {targetFileId}_font_stdNarrow_kerningData
        
        {targetFileId}_uniPrint_defaultKerningOffsetTable:
          ; std
          dc.b 0
          dc.b 0
          dc.b 0
        EVEN
        
        ;=======================
        ; variables
        ;=======================
        
        ;=====
        ; "private" variables
        ;=====
        
        ; pointer to the base position in the buffer
        ; that is modified by the operation, for use when sending
        ; the modified material to vram
        {targetFileId}_uniPrint_fontPatternCompositeBufUpdatePtr:
          dc.l 0x00000000
        
        ; pixel-level x-pos
        {targetFileId}_uniPrint_pixelX:
          dc.w 0x0000
        {targetFileId}_uniPrint_pixelY:
          dc.w 0x0000
        ; for kerning
        {targetFileId}_uniPrint_lastLiteral:
          dc.w 0x0000
        {targetFileId}_uniPrint_fontNum:
          dc.w 0x0000
        ; width in patterns (minus one) of current transfer
        {targetFileId}_uniPrint_currentTransferWidth:
          dc.w 0x0000
        
        {targetFileId}_uniPrint_overwriteModeOn:
          dc.b 0x00
        {targetFileId}_uniPrint_dteFlag:
          dc.b 0x00
        
        {targetFileId}_uniPrint_skipButtonPressed:
          dc.b 0x00
        
        EVEN
        
        ;=====
        ; "public" variables (callers must set before using uniPrint)
        ;=====
        
        ; long
        
        ; pointer to the start of the buffer where the output patterns
        ; are generated.
        ; this is simply a series of row-order patterns of the same
        ; size as the bitmapped screen area.
        {targetFileId}_uniPrint_fontPatternCompositeBufPtr:
          dc.l 0x00000000
        
        ; word
        
        ; count of patterns in a row of the output buffer
        {targetFileId}_uniPrint_patternsPerBufferRow:
          dc.w 0x0000
        ; number of bytes per row of patterns in the composition buffer
        ; (i.e. patternsPerRow*32)
        {targetFileId}_uniPrint_patternRowSpacing:
          dc.w 0x0000
        ; the "normal" vram base address for sending data
        {targetFileId}_uniPrint_baseVramAddr:
          dc.w 0x0000
        ; a "global" offset to initial vram write position.
        ; modules i've looked at always leave this at zero, but we should
        ; copy it over just in case.
        {targetFileId}_uniPrint_vramOffset:
          dc.w 0x0000
        
        ; byte
        
        ; nonzero if printing in system mode, i.e. no delay between characters
        {targetFileId}_uniPrint_isSystemString:
          dc.b 0x00
        ; nonzero if updated area of bitmap should not be sent to vram
        ; after each character is printed (used in battle modules)
        {targetFileId}_uniPrint_noSendAfterCharPrint:
          dc.b 0x00
        ; background/foreground colors, expressed as matching nybble pairs
        ; e.g. index 0xF = 0xFF, 0xE = 0xEE, etc.
        {targetFileId}_uniPrint_bgColor:
          dc.b 0x00
        {targetFileId}_uniPrint_fgColor:
          dc.b 0x00
        EVEN
      CLOSE_FREESPACE

      ;================================================
      ; entry points to unified printing system
      ;================================================

      ;===============================
      ; printDialogueString_map
      ;===============================
      
      if def({targetFileId}_printDialogueString_map)
        SECTION_OVERWRITE {targetFileId}_printDialogueString_map_uni,{targetFileId}_printDialogueString_map,({targetFileId}_printDialogueString_map_end-{targetFileId}_printDialogueString_map)
          bsr.s {targetFileId}_setUpStdPrintParams
          clr.b {targetFileId}_uniPrint_isSystemString
          jmp {targetFileId}_uniPrint
          
          {targetFileId}_setUpStdPrintParams:
            clr.b {targetFileId}_uniPrint_noSendAfterCharPrint
            move.w {targetFileId}_fontVramOffset,{targetFileId}_uniPrint_vramOffset
            ; HACK: bg/fg colors are always located at these addresses in these
            ; modules
            move.b 0xFFFFDF36.w,{targetFileId}_uniPrint_bgColor
            move.b 0xFFFFDF3A.w,{targetFileId}_uniPrint_fgColor
            move.w #0x6000,{targetFileId}_uniPrint_baseVramAddr
            move.w #0x12,{targetFileId}_uniPrint_patternsPerBufferRow
            move.w #(0x12*0x20),{targetFileId}_uniPrint_patternRowSpacing
            move.l #{targetFileId}_fontPatternCompositeBuf,{targetFileId}_uniPrint_fontPatternCompositeBufPtr
            rts
        ENDS
      endif

      ;===============================
      ; printSystemString_map
      ;===============================
      
      if def({targetFileId}_printSystemString_map)
        
        ;=====
        ; main entry point
        ;=====
        
        SECTION_OVERWRITE {targetFileId}_printSystemString_map_uni,{targetFileId}_printSystemString_map,({targetFileId}_printSystemString_continue_map-{targetFileId}_printSystemString_map)
          ; this call is immediately followed by an alternate entry point
          ; for the case where the game wants to continue the previous
          ; print (preserving existing x and y),
          ; so we need to jump away to accommodate
          jmp {targetFileId}_printSystemString_map_redirect
        ENDS
        
        ;=====
        ; alternate entry point for continuing previous print
        ;=====
        
        SECTION_OVERWRITE {targetFileId}_printSystemString_continue_map_uni,{targetFileId}_printSystemString_continue_map,({targetFileId}_printSystemString_map_end-{targetFileId}_printDialogueString_continue_map)
          ;=====
          ; entry
          ;=====
          
          ; set up, then call continue variant of routine
          bsr.s {targetFileId}_printSystemString_map_setUpParams
          jsr {targetFileId}_uniPrint_continue
          ; rejoin normal logic
          bra.s {targetFileId}_printSystemString_map_redirect_reentry
        
          ;=====
          ; parameter setup
          ;=====
          
          {targetFileId}_printSystemString_map_setUpParams:
            bsr {targetFileId}_setUpStdPrintParams
            move.b #1,{targetFileId}_uniPrint_isSystemString
            move.b #1,{targetFileId}_uniPrint_noSendAfterCharPrint
            rts
          
          ;=====
          ; jump target for standard routine
          ;=====
          
          {targetFileId}_printSystemString_map_redirect:
            bsr.s {targetFileId}_printSystemString_map_setUpParams
            jsr {targetFileId}_uniPrint
          ; shared code
          {targetFileId}_printSystemString_map_redirect_reentry:
            ; make up work: resend entire bitmapped area
            ; (original game BUG: despite the fact that it was already sent!!
            ; we now disable immediate transfer above to prevent this)
            lea {targetFileId}_printSystemString_map_transferSrc,a1
            move.l #0x60000001,(a5)
            move.w #0x11F,d0
            @loop:
              move.l (a1)+,(a6)
              move.l (a1)+,(a6)
              move.l (a1)+,(a6)
              move.l (a1)+,(a6)
              dbf d0,@loop
            rts
        ENDS
        
;         OPEN_FREESPACE fs_{targetFileId}_fontBlock
;           
; ;           {targetFileId}_printSystemString_continue_map_redirect:
;             
;         CLOSE_FREESPACE
      endif

      ;===============================
      ; printDialogueString_talk
      ;===============================
      
      if def({targetFileId}_printDialogueString_talk)
        
        ;=====
        ; main entry point
        ;=====
        
        SECTION_OVERWRITE {targetFileId}_printDialogueString_talk_uni,{targetFileId}_printDialogueString_talk,({targetFileId}_printDialogueString_continue_talk-{targetFileId}_printDialogueString_talk)
          jmp {targetFileId}_printDialogueString_talk_redirect
        ENDS
        
        ;=====
        ; alternate entry point for continuing previous print
        ;=====
        
        SECTION_OVERWRITE {targetFileId}_printDialogueString_continue_talk_uni,{targetFileId}_printDialogueString_continue_talk,({targetFileId}_printDialogueString_talk_end-{targetFileId}_printDialogueString_continue_talk)
          ;=====
          ; entry
          ;=====
          
          ; set up, then call continue variant of routine
          bsr.s {targetFileId}_printDialogueString_talk_setUpParams
          jsr {targetFileId}_uniPrint_continue
          ; rejoin normal logic
          bra.s {targetFileId}_printDialogueString_talk_redirect_reentry
        
          ;=====
          ; parameter setup
          ;=====
          
          {targetFileId}_printDialogueString_talk_setUpParams:
            jsr {targetFileId}_setUpStdPrintParams
            move.w #0xA000,{targetFileId}_uniPrint_baseVramAddr
            move.w #0x12,{targetFileId}_uniPrint_patternsPerBufferRow
            move.w #(0x12*0x20),{targetFileId}_uniPrint_patternRowSpacing
            move.l #{targetFileId}_fontPatternCompositeBuf,{targetFileId}_uniPrint_fontPatternCompositeBufPtr
            clr.b {targetFileId}_uniPrint_isSystemString
            clr.b {targetFileId}_uniPrint_noSendAfterCharPrint
            rts
          
          ;=====
          ; jump target for standard routine
          ;=====
          
          {targetFileId}_printDialogueString_talk_redirect:
            bsr.s {targetFileId}_printDialogueString_talk_setUpParams
            jsr {targetFileId}_uniPrint
          ; shared code
          {targetFileId}_printDialogueString_talk_redirect_reentry:
            ; make up work: resend entire bitmapped area
            ; (original game BUG: despite the fact that it was already sent!!
            ; we now disable immediate transfer above to prevent this)
;             lea {targetFileId}_printDialogueString_talk_transferSrc,a1
;             move.l #0x60000001,(a5)
;             move.w #0x11F,d0
;             @loop:
;               move.l (a1)+,(a6)
;               move.l (a1)+,(a6)
;               move.l (a1)+,(a6)
;               move.l (a1)+,(a6)
;               dbf d0,@loop
            rts
        ENDS
      endif

      ;===============================
      ; printSystemString_talk
      ;===============================
      
      if def({targetFileId}_printSystemString_talk)
        SECTION_OVERWRITE {targetFileId}_printSystemString_talk_uni,{targetFileId}_printSystemString_talk,({targetFileId}_printSystemString_talk_end-{targetFileId}_printSystemString_talk)
          bsr.s {targetFileId}_setUpStdPrintParams
          move.b #1,{targetFileId}_uniPrint_isSystemString
          move.w #0xB200,{targetFileId}_uniPrint_baseVramAddr
          move.w #0x0E,{targetFileId}_uniPrint_patternsPerBufferRow
          move.w #(0x0E*0x20),{targetFileId}_uniPrint_patternRowSpacing
          move.l #{targetFileId}_fontPatternCompositeBuf+0x1200,{targetFileId}_uniPrint_fontPatternCompositeBufPtr
          jmp {targetFileId}_uniPrint
          
          {targetFileId}_setUpStdPrintParams:
            clr.b {targetFileId}_uniPrint_noSendAfterCharPrint
            move.w {targetFileId}_fontVramOffset,{targetFileId}_uniPrint_vramOffset
            ; HACK: bg/fg colors are always located at these addresses in these
            ; modules
            move.b 0xFFFFDF36.w,{targetFileId}_uniPrint_bgColor
            move.b 0xFFFFDF3A.w,{targetFileId}_uniPrint_fgColor
            rts
        ENDS
      endif

      ;===============================
      ; printSystemString_battle_type1
      ;===============================
      
      if def({targetFileId}_printSystemString_battle_type1)
        ;=====
        ; main entry point
        ;=====
        
        SECTION_OVERWRITE {targetFileId}_printSystemString_battle_type1_uni,{targetFileId}_printSystemString_battle_type1,({targetFileId}_printSystemString_continue_battle_type1-{targetFileId}_printSystemString_battle_type1)
          jmp {targetFileId}_printSystemString_battle_type1_redirect
        ENDS
        
        ;=====
        ; alternate entry point for continuing previous print
        ;=====
        
        SECTION_OVERWRITE {targetFileId}_printSystemString_continue_battle_type1_uni,{targetFileId}_printSystemString_continue_battle_type1,({targetFileId}_printSystemString_battle_type1_end-{targetFileId}_printSystemString_continue_battle_type1)
          ;=====
          ; entry
          ;=====
          
          ; set up, then call continue variant of routine
          bsr.s {targetFileId}_printSystemString_battle_type1_setUpParams
          jsr {targetFileId}_uniPrint_continue
          ; rejoin normal logic
          bra.s {targetFileId}_printSystemString_battle_type1_redirect_reentry
        
          ;=====
          ; parameter setup
          ;=====
          
          {targetFileId}_printSystemString_battle_type1_setUpParams:
            jsr {targetFileId}_setUpStdPrintParams
;             move.b #1,{targetFileId}_uniPrint_isSystemString
            ; NOTE: probably don't actually need this address, since
            ; game always refreshes entire block
            move.w #0xA800,{targetFileId}_uniPrint_baseVramAddr
            move.w #0x06,{targetFileId}_uniPrint_patternsPerBufferRow
            move.w #(0x06*0x20),{targetFileId}_uniPrint_patternRowSpacing
            move.l #{targetFileId}_fontPatternCompositeBuf,{targetFileId}_uniPrint_fontPatternCompositeBufPtr
            rts
          
          ;=====
          ; jump target for standard routine
          ;=====
          
          {targetFileId}_printSystemString_battle_type1_redirect:
            bsr.s {targetFileId}_printSystemString_battle_type1_setUpParams
            jsr {targetFileId}_uniPrint
          ; shared code
          {targetFileId}_printSystemString_battle_type1_redirect_reentry:
            ; make up work: resend entire bitmapped area
            lea {targetFileId}_printSystemString_battle_transferSrc,a1
            move.l #0x78000002,(a5)
            move.w #0xBF,d0
            @loop:
              move.l (a1)+,(a6)
              move.l (a1)+,(a6)
              move.l (a1)+,(a6)
              move.l (a1)+,(a6)
              dbf d0,@loop
            rts
        ENDS
          
        OPEN_FREESPACE fs_{targetFileId}_fontBlock
          {targetFileId}_setUpStdPrintParams:
;             clr.b {targetFileId}_uniPrint_noSendAfterCharPrint
            move.b #1,{targetFileId}_uniPrint_isSystemString
            move.b #1,{targetFileId}_uniPrint_noSendAfterCharPrint
            move.w {targetFileId}_fontVramOffset,{targetFileId}_uniPrint_vramOffset
            ; battles use hardcoded color values
            move.b #0x11,{targetFileId}_uniPrint_bgColor
            move.b #0xFF,{targetFileId}_uniPrint_fgColor
            rts
        CLOSE_FREESPACE
      endif

      ;===============================
      ; printSystemString_battle_type2
      ;===============================
      
      if def({targetFileId}_printSystemString_battle_type2)
        ;=====
        ; main entry point
        ;=====
        
        SECTION_OVERWRITE {targetFileId}_printSystemString_battle_type2_uni,{targetFileId}_printSystemString_battle_type2,({targetFileId}_printSystemString_continue_battle_type2-{targetFileId}_printSystemString_battle_type2)
          jmp {targetFileId}_printSystemString_battle_type2_redirect
        ENDS
        
        ;=====
        ; alternate entry point for continuing previous print
        ;=====
        
        SECTION_OVERWRITE {targetFileId}_printSystemString_continue_battle_type2_uni,{targetFileId}_printSystemString_continue_battle_type2,({targetFileId}_printSystemString_battle_type2_end-{targetFileId}_printSystemString_continue_battle_type2)
          ;=====
          ; entry
          ;=====
          
          ; set up, then call continue variant of routine
          bsr.s {targetFileId}_printSystemString_battle_type2_setUpParams
          jsr {targetFileId}_uniPrint_continue
          ; rejoin normal logic
          bra.s {targetFileId}_printSystemString_battle_type2_redirect_reentry
        
          ;=====
          ; parameter setup
          ;=====
          
          {targetFileId}_printSystemString_battle_type2_setUpParams:
            jsr {targetFileId}_setUpStdPrintParams
;             move.b #1,{targetFileId}_uniPrint_isSystemString
            ; NOTE: probably don't actually need this address, since
            ; game always refreshes entire block
            move.w #0xA800,{targetFileId}_uniPrint_baseVramAddr
            move.w #0x08,{targetFileId}_uniPrint_patternsPerBufferRow
            move.w #(0x08*0x20),{targetFileId}_uniPrint_patternRowSpacing
            move.l #{targetFileId}_fontPatternCompositeBuf,{targetFileId}_uniPrint_fontPatternCompositeBufPtr
            rts
          
          ;=====
          ; jump target for standard routine
          ;=====
          
          {targetFileId}_printSystemString_battle_type2_redirect:
            bsr.s {targetFileId}_printSystemString_battle_type2_setUpParams
            jsr {targetFileId}_uniPrint
          ; shared code
          {targetFileId}_printSystemString_battle_type2_redirect_reentry:
            ; make up work: resend entire bitmapped area
            lea {targetFileId}_printSystemString_battle_transferSrc,a1
            move.l #0x78000002,(a5)
            move.w #0xBB,d0
            @loop:
              move.l (a1)+,(a6)
              move.l (a1)+,(a6)
              move.l (a1)+,(a6)
              move.l (a1)+,(a6)
              dbf d0,@loop
            rts
        ENDS
      endif

      ;===============================
      ; printSystemString_battle_type3
      ;===============================
      
      if def({targetFileId}_printSystemString_battle_type3)
        ;=====
        ; main entry point
        ;=====
        
        SECTION_OVERWRITE {targetFileId}_printSystemString_battle_type3_uni,{targetFileId}_printSystemString_battle_type3,({targetFileId}_printSystemString_continue_battle_type3-{targetFileId}_printSystemString_battle_type3)
          jmp {targetFileId}_printSystemString_battle_type3_redirect
        ENDS
        
        ;=====
        ; alternate entry point for continuing previous print
        ;=====
        
        SECTION_OVERWRITE {targetFileId}_printSystemString_continue_battle_type3_uni,{targetFileId}_printSystemString_continue_battle_type3,({targetFileId}_printSystemString_battle_type3_end-{targetFileId}_printSystemString_continue_battle_type3)
          ;=====
          ; entry
          ;=====
          
          {targetFileId}_printSystemString_type3_continue_entry:
          ; set up, then call continue variant of routine
          bsr.s {targetFileId}_printSystemString_battle_type3_setUpParams
          jsr {targetFileId}_uniPrint_continue
          ; rejoin normal logic
          bra.s {targetFileId}_printSystemString_battle_type3_redirect_reentry
        
          ;=====
          ; parameter setup
          ;=====
          
          {targetFileId}_printSystemString_battle_type3_setUpParams:
            jsr {targetFileId}_setUpStdPrintParams
;             move.b #1,{targetFileId}_uniPrint_isSystemString
            ; NOTE: probably don't actually need this address, since
            ; game always refreshes entire block
            move.w #0xC400,{targetFileId}_uniPrint_baseVramAddr
            move.w #0x12,{targetFileId}_uniPrint_patternsPerBufferRow
            move.w #(0x12*0x20),{targetFileId}_uniPrint_patternRowSpacing
            move.l #{targetFileId}_fontPatternCompositeBuf,{targetFileId}_uniPrint_fontPatternCompositeBufPtr
            rts
          
          ;=====
          ; jump target for standard routine
          ;=====
          
          {targetFileId}_printSystemString_type3_entry:
          {targetFileId}_printSystemString_battle_type3_redirect:
            bsr.s {targetFileId}_printSystemString_battle_type3_setUpParams
            jsr {targetFileId}_uniPrint
          ; shared code
          {targetFileId}_printSystemString_battle_type3_redirect_reentry:
            ; make up work: resend entire bitmapped area
            lea {targetFileId}_printSystemString_battle_transferSrc,a1
            move.l #0x44000003,(a5)
            move.w #0x17B,d0
            @loop:
              move.l (a1)+,(a6)
              move.l (a1)+,(a6)
              move.l (a1)+,(a6)
              move.l (a1)+,(a6)
              dbf d0,@loop
            rts
        ENDS
      endif

      ;===============================
      ; printSystemString_battle_type3_alt
      ;===============================
      
      if def({targetFileId}_printSystemString_battle_type3_alt)
        ;=====
        ; main entry point
        ;=====
        
        SECTION_OVERWRITE {targetFileId}_printSystemString_battle_type3_alt_uni,{targetFileId}_printSystemString_battle_type3_alt,({targetFileId}_printSystemString_continue_battle_type3_alt-{targetFileId}_printSystemString_battle_type3_alt)
          jmp {targetFileId}_printSystemString_battle_type3_alt_redirect
        ENDS
        
        ;=====
        ; alternate entry point for continuing previous print
        ;=====
        
        SECTION_OVERWRITE {targetFileId}_printSystemString_continue_battle_type3_alt_uni,{targetFileId}_printSystemString_continue_battle_type3_alt,({targetFileId}_printSystemString_battle_type3_alt_end-{targetFileId}_printSystemString_continue_battle_type3_alt)
          ;=====
          ; entry
          ;=====
          
          {targetFileId}_printSystemString_type3_continue_entry:
          ; set up, then call continue variant of routine
          bsr.s {targetFileId}_printSystemString_battle_type3_alt_setUpParams
          jsr {targetFileId}_uniPrint_continue
          ; rejoin normal logic
          bra.s {targetFileId}_printSystemString_battle_type3_alt_redirect_reentry
        
          ;=====
          ; parameter setup
          ;=====
          
          {targetFileId}_printSystemString_battle_type3_alt_setUpParams:
            jsr {targetFileId}_setUpStdPrintParams
;             move.b #1,{targetFileId}_uniPrint_isSystemString
            move.w #0xC400,{targetFileId}_uniPrint_baseVramAddr
            move.w #0x12,{targetFileId}_uniPrint_patternsPerBufferRow
            move.w #(0x12*0x20),{targetFileId}_uniPrint_patternRowSpacing
            move.l #{targetFileId}_fontPatternCompositeBuf,{targetFileId}_uniPrint_fontPatternCompositeBufPtr
            rts
          
          ;=====
          ; jump target for standard routine
          ;=====
          
          {targetFileId}_printSystemString_type3_entry:
          {targetFileId}_printSystemString_battle_type3_alt_redirect:
            bsr.s {targetFileId}_printSystemString_battle_type3_alt_setUpParams
            jsr {targetFileId}_uniPrint
          ; shared code
          {targetFileId}_printSystemString_battle_type3_alt_redirect_reentry:
            ; make up work: resend entire bitmapped area
            lea {targetFileId}_printSystemString_battle_transferSrc,a1
            move.l #0x44000003,(a5)
            move.w #0x17B,d0
            @loop:
              move.l (a1)+,(a6)
              move.l (a1)+,(a6)
              move.l (a1)+,(a6)
              move.l (a1)+,(a6)
              dbf d0,@loop
            ; the addition of this line is the only difference from the
            ; non-alt version of the routine
            bset #0x0,0xFFFC02
            rts
        ENDS
      endif

      ;================================================
      ; convert end-of-box wait code into callable
      ; subroutine
      ;================================================
      
      ; original game directly branches back into the print loop.
      ; to avoid having to actually rewrite each version of this code,
      ; we just turn them into callable subroutines instead.
      
      if def({targetFileId}_doDialogueWait_clas)
        SECTION_OVERWRITE {targetFileId}_callableDialogueWait_clas,{targetFileId}_doDialogueWait_clas_exitPoint
          rts
        ENDS
      endif
      
      if def({targetFileId}_doDialogueWait_load)
        SECTION_OVERWRITE {targetFileId}_callableDialogueWait_load,{targetFileId}_doDialogueWait_load_exitPoint
          rts
        ENDS
      endif
      
      if def({targetFileId}_doDialogueWait_map)
        SECTION_OVERWRITE {targetFileId}_callableDialogueWait_map,{targetFileId}_doDialogueWait_map_exitPoint
          rts
        ENDS
      endif
      
      if def({targetFileId}_doDialogueWait_talk)
        SECTION_OVERWRITE {targetFileId}_callableDialogueWait_talk,{targetFileId}_doDialogueWait_talk_exitPoint
          rts
        ENDS
      endif

      ;================================================
      ; printing speedup
      ;================================================

      if def({targetFileId}_dlogDelay_type1) || def({targetFileId}_dlogDelay_type2) || def({targetFileId}_dlogDelay_type3) || def({targetFileId}_dlogDelay_type4)
        OPEN_FREESPACE fs_{targetFileId}_fontBlock
          {targetFileId}_getPrintingFrameDelay:
            move.w textSpeed,d0
            ; speed of 3 or greater = instant, so no speedup check
            cmpi.w #3,d0
            bhs.s @speedupCheckDone
              tst.b {targetFileId}_uniPrint_skipButtonPressed
              bne.s @useInstant
              btst #button_b_index,buttonsPressed.w
              beq.s @speedupCheckDone
              
              @useSpeedup:
                ; advance text at next-fastest speed
;                 addq.w #1,d0
                ; advance text at "fast" speed, unless speed is already
                ; set to fast, in which case use instant
                cmpi.w #2,d0
                bhs.s @useInstant
                moveq #2,d0
                bra.s @speedupCheckDone
              @useInstant:
                moveq #3,d0
            @speedupCheckDone:
            
            lea {targetFileId}_printSpeedArray(pc),a0
            move.b (a0,d0.w),d0
            ext.w d0
            rts
          
          ; delay in frames per character
          {targetFileId}_printSpeedArray:
            dc.b 0x03 ; slow
            dc.b 0x02 ; normal
            dc.b 0x01 ; fast
            dc.b 0x00 ; instant
          EVEN
          
          {targetFileId}_doSkipButtonTriggeredCheck:
            btst #button_c_index,buttonsTriggered.w
            beq.s @done
              move.b #1,{targetFileId}_uniPrint_skipButtonPressed
            @done:
            rts
        CLOSE_FREESPACE
      endif

      ; LOAD
      if def({targetFileId}_dlogDelay_type1)
        SECTION_OVERWRITE {targetFileId}_noDelay,{targetFileId}_dlogDelay_type1
          jmp {targetFileId}_doNewDlogDelay_type1
        ENDS
          
        OPEN_FREESPACE fs_{targetFileId}_fontBlock
          {targetFileId}_doNewDlogDelay_type1:
;             PUSHREGS d6/a0
;               btst #button_a_index,buttonsPressed.w
;               bne.s @skipFirstDelay
;               btst #button_c_index,buttonsPressed.w
;               bne.s @skipFirstDelay
;                 moveq #2,d6
;                 @firstDelayLoop:
;                   jsr {targetFileId}_dlogDelay_type1_waitRoutine
;                   dbf d6,@firstDelayLoop
;               @skipFirstDelay:
;               
;               moveq #2,d6
;               @secondDelayLoop:
;                 jsr {targetFileId}_dlogDelay_type1_waitRoutine
;                 dbf d6,@secondDelayLoop
;             @done:
;             POPREGS
            PUSHREGS d0/d6/a0
              bsr {targetFileId}_getPrintingFrameDelay
              subq.w #1,d0
              bmi.s @done
              move.w d0,d6
              @loop:
                jsr {targetFileId}_dlogDelay_type1_waitRoutine
                bsr {targetFileId}_doSkipButtonTriggeredCheck
                dbf d6,@loop
            @done:
            POPREGS
            rts
        CLOSE_FREESPACE
        
      ; P***
      elseif def({targetFileId}_dlogDelay_type2)
      
        SECTION_OVERWRITE {targetFileId}_noDelay,{targetFileId}_dlogDelay_type2
;           rts
          jmp {targetFileId}_doNewDlogDelay_type2
        ENDS
          
        OPEN_FREESPACE fs_{targetFileId}_fontBlock
          {targetFileId}_doNewDlogDelay_type2:
;             PUSHREGS d0/a0
;               btst #button_c_index,buttonsPressed.w
;               bne.s @skipFirstDelay
;                 moveq #2,d0
;                 @firstDelayLoop:
;                   bclr #1,0xFFFFE766.w
;                   move.b #0,0xFFFFF603.w
;                   jsr {targetFileId}_dlogDelay_type2_waitRoutine
;                   dbf d0,@firstDelayLoop
;               @skipFirstDelay:
;               
;               moveq #2,d0
;               @secondDelayLoop:
;                 bclr #1,0xFFFFE766.w
;                 move.b #0,0xFFFFF603.w
;                 jsr {targetFileId}_dlogDelay_type2_waitRoutine
;                 dbf d0,@secondDelayLoop
;             @done:
;             POPREGS
;             rts
            PUSHREGS d0/a0
              bsr {targetFileId}_getPrintingFrameDelay
              subq.w #1,d0
              bmi.s @done
              @loop:
                bclr #1,0xFFFFE766.w
                move.b #0,0xFFFFF603.w
                jsr {targetFileId}_dlogDelay_type2_waitRoutine
                bsr {targetFileId}_doSkipButtonTriggeredCheck
                dbf d0,@loop
            @done:
            POPREGS
            rts
        CLOSE_FREESPACE
        
      ; T***
      elseif def({targetFileId}_dlogDelay_type3)
      
        SECTION_OVERWRITE {targetFileId}_noDelay,{targetFileId}_dlogDelay_type3
;           rts
          jmp {targetFileId}_doNewDlogDelay_type3
        ENDS
          
        OPEN_FREESPACE fs_{targetFileId}_fontBlock
          {targetFileId}_doNewDlogDelay_type3:
;             PUSHREGS d6/a0
;               btst #button_c_index,buttonsPressed.w
;               bne.s @skipFirstDelay
;                 moveq #2,d6
;                 @firstDelayLoop:
;                   tst.w {targetFileId}_dlogDelay_type3_205C98
;                   beq.s @firstDelaySkipSomething
;                     subi.l #{targetFileId}_dlogDelay_type3_subtractionAmt,{targetFileId}_dlogDelay_type3_205C94
;                   @firstDelaySkipSomething:
;                   jsr {targetFileId}_dlogDelay_type3_waitRoutine
;                   moveq #5,d7
;                   trap #0
;                   dbf d6,@firstDelayLoop
;               @skipFirstDelay:
;               
;               moveq #2,d6
;               @secondDelayLoop:
;                 tst.w {targetFileId}_dlogDelay_type3_205C98
;                 beq.s @secondDelaySkipSomething
;                   subi.l #{targetFileId}_dlogDelay_type3_subtractionAmt,{targetFileId}_dlogDelay_type3_205C94
;                 @secondDelaySkipSomething:
;                 jsr {targetFileId}_dlogDelay_type3_waitRoutine
;                 moveq #5,d7
;                 trap #0
;                 dbf d6,@secondDelayLoop
;             @done:
;             POPREGS
;             rts
            PUSHREGS d0/d6/a0
              ; HACK: clear pcm cancel status.
              ; this is done purely to reset this field at the start of
              ; each new clip.
              clr.w {targetFileId}_lastPcmClipWasCancelled
              
              bsr {targetFileId}_getPrintingFrameDelay
              subq.w #1,d0
;               bmi.s @done
              
              ; due to the nature of the timing used in talk scenes,
              ; we actually can't do instant printing here, because the lag
              ; will result in the remaining-time counter for voice clips
              ; lagging behind the hardware playback. the clips will thus
              ; play slightly too long and some garbage will be heard at
              ; the end.
              ; so specifically for these modules, we cap the minimum speed
              ; at a lower value.
              bpl.s @notInstant
;                 moveq #0,d0
                subq.w #1,@instantPrintCounter
                bne.s @done
                move.w #talkProg_maxCharsPerFrame,@instantPrintCounter
                moveq #0,d0
              @notInstant:
              
              move.w d0,d6
              @loop:
                ; here we're checking if pcm playback is done or not and
                ; updating the remaining time counter if not
                tst.w {targetFileId}_dlogDelay_type3_205C98
                beq.s @firstDelaySkipSomething
                  subi.l #{targetFileId}_dlogDelay_type3_subtractionAmt,{targetFileId}_dlogDelay_type3_205C94
                @firstDelaySkipSomething:
                jsr {targetFileId}_dlogDelay_type3_waitRoutine
                bsr {targetFileId}_doSkipButtonTriggeredCheck
                
                ; TODO: do we need this?
                moveq #5,d7
                trap #0
                bsr {targetFileId}_doSkipButtonTriggeredCheck
                
                dbf d6,@loop
            @done:
            POPREGS
            rts
            
            @instantPrintCounter:
              dc.w talkProg_maxCharsPerFrame
        CLOSE_FREESPACE
        
      ; CLAS/ROOM
      elseif def({targetFileId}_dlogDelay_type4)
        
        SECTION_OVERWRITE {targetFileId}_noDelay,{targetFileId}_dlogDelay_type4
;           rts
          jmp {targetFileId}_doNewDlogDelay_type4
        ENDS
          
        OPEN_FREESPACE fs_{targetFileId}_fontBlock
          {targetFileId}_doNewDlogDelay_type4:
;             PUSHREGS d0/a0
;               btst #button_c_index,buttonsPressed.w
;               bne.s @skipFirstDelay
;                 moveq #2,d0
;                 moveq #6,d7
;                 trap #0
;               @skipFirstDelay:
; ;               clr.l 0xFFDA8A
; ;               bset #3,0xFFFC02
; ;               bset #3,0xFFFC01
;               clr.l 0xFFFFDA8A.w
;               bset #vsyncActionFlags_bit_sendSpriteTable,vsyncActionFlags.w
;               bset #vsyncReadyFlags_bit_triggerVdpSend,vsyncReadyFlags.w
;               moveq #2,d0
;               moveq #6,d7
;               trap #0
;             @done:
;             POPREGS
;             rts
            PUSHREGS d0/d6/a0
              bsr {targetFileId}_getPrintingFrameDelay
              subq.w #1,d0
              bmi.s @done
              move.w d0,d6
              @loop:
                clr.l 0xFFFFDA8A.w
                bset #vsyncActionFlags_bit_sendSpriteTable,vsyncActionFlags.w
                bset #vsyncReadyFlags_bit_triggerVdpSend,vsyncReadyFlags.w
                ; wait 1 frame at a time instead of all at once like the
                ; original routine
                moveq #5,d7
                trap #0
                bsr {targetFileId}_doSkipButtonTriggeredCheck
                dbf d6,@loop
            @done:
            POPREGS
            rts
        CLOSE_FREESPACE
        
      else
        ; perfectly valid not to have a dialogue delay function (battles don't)
;         PRINT "no dialogue delay in: {targetFileId}"
      endif
    
file_arrayIterator=file_arrayIterator+1
  endw
