
;===============================================================================
; isabella intro subprogram DEE3
;===============================================================================

  OPEN_FILE F_DEE3
  
  ;===============================
  ; new palette location
  ;===============================
  
  patchPaletteAccess_getPaletteAddr_a0 DEE3,0x00204C40
  
  SECTION_OVERWRITE DEE3_useNewPaletteBaseAddr1,0x00204C66
    CLR.W    V002_newPaletteBaseAddr
  ENDS
  
  patchPaletteAccess_getPaletteAddr_a0 DEE3,0x00204D8E
  patchPaletteAccess_getPaletteAddr_a0 DEE3,0x00204DD8
  patchPaletteAccess_getPaletteAddr_a0 DEE3,0x00204E4A
  
  V002_patchPaletteBaseSet 0x00204ED0
  
  patchPaletteAccess_getPaletteAddr_a0 DEE3,0x00204F84
  
  V002_patchPaletteBaseSet 0x0020500A
  
  patchPaletteAccess_getPaletteAddr_a0 DEE3,0x002051A0
  patchPaletteAccess_getPaletteAddr_a0 DEE3,0x00205230
  patchPaletteAccess_getPaletteAddr_a0 DEE3,0x00205254
  
  ;===============================
  ; prevent subtitle vdp send
  ; during tile transfers in
  ; sendPendingTileData
  ;===============================
  
  SECTION_OVERWRITE DEE3_sendPendingTileData_vdpInhibit1,0x00204BDC
    jmp DEE3_sendPendingTileData_vdpInhibit2
  ENDS
  
  OPEN_FREESPACE fs_DEE3_eof
    DEE3_sendPendingTileData_vdpInhibit2:
      ; inhibit subtitle vdp send
      move.b #1,V002_subs_inhibitVdpSend
      
      ; make up work
      move.w 0x204D30,d0
      lea 0x204C6E,a2
      
      ; call original code
      jsr 0x00204BE4
      
      ; uninhibit subtitle vdp send
      clr.b V002_subs_inhibitVdpSend
      rts
  CLOSE_FREESPACE
  
  ;===============================
  ; reduce maximum size of
  ; "dynamic" tile send
  ;===============================
  
;   SECTION_OVERWRITE DEE3_sendPendingTileData_maxBufferSize1,0x00204C14
; ;     move.w #(0x5200/4)-1,d7
;     move.w #(0x5200/4)-1,d7
;   ENDS
  
  ;===============================
  ; slightly adjust delay between
  ; scenes for sync, since
  ; we have to leave the screen on
  ; across load transitions where
  ; it was originally off,
  ; inducing lag
  ;===============================
  
  SECTION_OVERWRITE DEE3_syncAdjust1,0x00204B18
    move.w #0xC8-6,d0
  ENDS
  
  ;===============================
  ; 
  ;===============================
  
;   SECTION_OVERWRITE DEE3_syncUp1,0x00204A10
;     ; convert audio wait code to callable routine
;     rts
;   ENDS
;   
;   SECTION_OVERWRITE DEE3_syncUp2,0x002049F4
;     jmp V002_doSyncUp
;   ENDS
;     
;   ;===============================
;   ; 
;   ;===============================
;   
;   OPEN_FREESPACE fs_DEE3_eof
;     
;   CLOSE_FREESPACE
