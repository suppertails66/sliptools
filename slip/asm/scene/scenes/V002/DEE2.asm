
;===============================================================================
; isabella intro subprogram DEE2
;===============================================================================

  OPEN_FILE F_DEE2
  
  ;===============================
  ; new palette location
  ;===============================
  
;   SECTION_OVERWRITE DEE2_useNewPaletteBaseAddr1,0x00200404
;     DEE2_getPaletteAddr_a0:
;       lea V002_newPaletteBaseAddr,a0
;       rts
;     DEE2_getPaletteAddr_a1:
;       lea V002_newPaletteBaseAddr,a0
;       rts
;   ENDS
  
  SECTION_OVERWRITE DEE2_useNewPaletteBaseAddr1,0x002049BC
    MOVE.W   #0xF,V002_newPaletteBaseAddr
  ENDS
  
  SECTION_OVERWRITE DEE2_useNewPaletteBaseAddr2,0x00204A3A
    MOVE.W   #0xF,V002_newPaletteBaseAddr
  ENDS
  
  SECTION_OVERWRITE DEE2_useNewPaletteBaseAddr3,0x00204A6C
    MOVE.W   #0xF,V002_newPaletteBaseAddr
  ENDS
  
  SECTION_OVERWRITE DEE2_useNewPaletteBaseAddr4,0x00205298
    MOVE.W   #0xFFF,V002_newPaletteBaseAddr
  ENDS
  
  SECTION_OVERWRITE DEE2_useNewPaletteBaseAddr5,0x002052CE
    CLR.W    V002_newPaletteBaseAddr
  ENDS
  
  SECTION_OVERWRITE DEE2_useNewPaletteBaseAddr6,0x00205306
    MOVE.W   #0xF,V002_newPaletteBaseAddr
  ENDS
  
  SECTION_OVERWRITE DEE2_useNewPaletteBaseAddr7,0x0020532A
    MOVE.W   #0xF,V002_newPaletteBaseAddr
  ENDS
  
  patchPaletteAccess_getPaletteAddr_a1 DEE2,0x002055C2
  
  SECTION_OVERWRITE DEE2_useNewPaletteBaseAddr8,0x002055EA
    CLR.W    V002_newPaletteBaseAddr
  ENDS
  
  patchPaletteAccess_getPaletteAddr_a0 DEE2,0x002056B0
  patchPaletteAccess_getPaletteAddr_a0 DEE2,0x002058B4
  patchPaletteAccess_getPaletteAddr_a0 DEE2,0x00205944
  patchPaletteAccess_getPaletteAddr_a0 DEE2,0x00205968
  
  ;===============================
  ; prevent subtitle vdp send
  ; during tile transfers in
  ; sendPendingTileData
  ;===============================
  
  SECTION_OVERWRITE DEE2_sendPendingTileData_vdpInhibit1,0x00205644
    jmp DEE2_sendPendingTileData_vdpInhibit2
  ENDS
  
  OPEN_FREESPACE fs_DEE2_eof
    DEE2_sendPendingTileData_vdpInhibit2:
      ; inhibit subtitle vdp send
      move.b #1,V002_subs_inhibitVdpSend
      
      ; make up work
      move.w 0x2057A6,d0
      lea 0x2056D4,a2
      
      ; call original code
      jsr 0x0020564C
      
      ; uninhibit subtitle vdp send
      clr.b V002_subs_inhibitVdpSend
      rts
  CLOSE_FREESPACE
  
  ;===============================
  ; reduce maximum size of
  ; "dynamic" tile send
  ;===============================
  
  ; no, not good enough; almost the full range is required for ketcha's teleport
  ; animation. we'll have to modify this dynamically.
;   SECTION_OVERWRITE DEE2_sendPendingTileData_maxBufferSize1,0x0020567C
; ;     move.w #(0x7000/4)-1,d7
;     move.w #(0x6800/4)-1,d7
;   ENDS
  
  ;===============================
  ; don't disable display before
  ; switching to DEE3, as we need
  ; to show subtitles then
  ;===============================
  
  SECTION_OVERWRITE DEE2_noEndDisplayOff1,0x00205638
    jmp DEE2_noEndDisplayOff2
  ENDS
  
  OPEN_FREESPACE fs_DEE2_eof
    DEE2_noEndDisplayOff2:
      ; black out palettes
      movea.l paletteTablePointer.w,a0
      move.w #(0x80/4)-1,d0
      move.l #0,d1
      @clearLoop:
        move.l d1,(a0)+
        dbf d0,@clearLoop
      
      ; refresh palettes
      bset #vsyncActionFlags_bit_sendPalettes,vsyncActionFlags.w
      bset #vsyncReadyFlags_bit_triggerVdpSend,vsyncReadyFlags.w
      BIOS_WAIT_FRAME
      
      jmp 0x23A000
  CLOSE_FREESPACE
  
;   SECTION_OVERWRITE DEE2_syncUp1,0x00204A10
;     ; convert audio wait code to callable routine
;     rts
;   ENDS
;   
;   SECTION_OVERWRITE DEE2_syncUp2,0x002049F4
;     jmp V002_doSyncUp
;   ENDS
;     
;   ;===============================
;   ; 
;   ;===============================
;   
;   OPEN_FREESPACE fs_DEE2_eof
;     
;   CLOSE_FREESPACE
