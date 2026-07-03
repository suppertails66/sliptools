
;===============================================================================
; ed credits
;===============================================================================

  OPEN_FILE F_V008
  
  include "asm/gen/V008_cmp.inc"
  
  ;=====
  ; constants
  ;=====
  
V008_numCreditsPages equ 8
V008_grpPageVramLoadAddr equ 0x8000
; adjust timing to account for music now starting slightly earlier relative
; to visuals as a result of doing proper audio sync before running the scene
; V008_slidePauseTime equ 1020
; V008_slidePauseTime equ 960
V008_slidePauseTime equ 1005
  
  ;=====
  ; existing variables
  ;=====
  
V008_decmpBuffer equ 0x201726
  
  ;=====
  ; existing routines
  ;=====
  
V008_addObjToSpriteList equ 0x201112
  
  ;===============================
  ; set sync flag once cd audio
  ; is started
  ;===============================
  
  SECTION_OVERWRITE V008_syncUp1,0x002000C8
    jmp V008_doSyncUp
  ENDS
    
  ;===============================
  ; decompressor
  ;===============================
    
  OPEN_FREESPACE fs_V008_eof
    MAKE_decmpRuxLz V008
  CLOSE_FREESPACE
    
  ;===============================
  ; new graphics and maps
  ;===============================
  
  MAKE_ARRAY V008_autoFsArray
  ARRAY_PUSH_STRING V008_autoFsArray,"fs_V008_eof"
;   ARRAY_PUSH_STRING V008_autoFsArray,"fs_V008_eof2"

  SETVAR iterator_incBin,0
  while (iterator_incBin<V008_numCreditsPages)
    NUM2STR iterator_incBin
    AUTOFREESPACE_INCBIN V008_autoFsArray,V008_creditsGrpPage_{retStr},"out/rsrc/ed_credits{retStr}_grp.bin"
    INCVAR iterator_incBin
  endw

  SETVAR iterator_incBin,0
  while (iterator_incBin<V008_numCreditsPages)
    NUM2STR iterator_incBin
    AUTOFREESPACE_INCBIN V008_autoFsArray,V008_creditsSpriteObj_{retStr},"out/rsrc/ed_credits{retStr}_sprites.bin"
    INCVAR iterator_incBin
  endw
    
  ;===============================
  ; macros
  ;===============================
  
V008_doExtraGrpLoad macro pageNum,dst
  SECTION_OVERWRITE V008_doExtraGrpLoad_\@,\dst\+6
    jmp V008_doExtraGrpLoad_sub_\@
  ENDS
  
  OPEN_FREESPACE fs_V008_eof
    V008_doExtraGrpLoad_sub_\@:
;       move.l a1,-(a7)
;         jsr V008_loadExtraCreditsPageGrp
;       move.l +(a7),a1
;       ; make up work
;       lea V008_decmpBuffer,a0
      
      ; make up work
      lea V008_decmpBuffer,a0
      jsr \dst\+12
      move.w #pageNum,d0
      jmp V008_loadExtraCreditsPageGrp
  CLOSE_FREESPACE
  
  endm
  
V008_patchSpriteObjAdd macro pageNum,dst
  SECTION_OVERWRITE V008_patchSpriteObjAdd_\@,\dst\,18
    move.w #pageNum,d0
    jsr V008_addPageSpriteObj
    bra.s \dst\+18
  ENDS
  endm
  
V008_patchSpriteObjAddWithAddr macro addr,dst
  SECTION_OVERWRITE V008_patchSpriteObjAddWithAddr_\@,\dst\
    lea \addr\,a1
  ENDS
  endm
  
V008_patchSlideTime macro dst
  SECTION_OVERWRITE V008_patchSlideTime_\@,\dst\,4
    move.w #V008_slidePauseTime,-(a7)
  ENDS
  endm
  
  ;===============================
  ; 
  ;===============================
  
  ; they couldn't even get the pages in order, so never mind
;   V008_doExtraGrpLoad 0x00200C8C
;   V008_doExtraGrpLoad 0x00200CB6
;   V008_doExtraGrpLoad 0x00200CE0
;   V008_doExtraGrpLoad 0x00200D0A
;   V008_doExtraGrpLoad 0x00200D34
;   V008_doExtraGrpLoad 0x00200D86
;   V008_doExtraGrpLoad 0x00200DB0
;   V008_doExtraGrpLoad 0x00200DDA
  
  V008_doExtraGrpLoad 0,0x00200C8C
  V008_doExtraGrpLoad 1,0x00200CB6
  V008_doExtraGrpLoad 2,0x00200CE0
  V008_doExtraGrpLoad 3,0x00200D0A
  V008_doExtraGrpLoad 4,0x00200D34
  V008_doExtraGrpLoad 6,0x00200D86
  V008_doExtraGrpLoad 5,0x00200DB0
  V008_doExtraGrpLoad 7,0x00200DDA
    
  ;===============================
  ; 
  ;===============================
  
  V008_patchSpriteObjAdd 0,0x002000A4
  V008_patchSpriteObjAdd 1,0x00200198
  V008_patchSpriteObjAdd 2,0x00200E7E
  V008_patchSpriteObjAdd 3,0x00200EB4
  V008_patchSpriteObjAdd 4,0x00200F08
  V008_patchSpriteObjAdd 6,0x00200F3E
  V008_patchSpriteObjAdd 5,0x00200F94
;   V008_patchSpriteObjAdd 7,0x00200860
;   V008_patchSpriteObjAdd 7,0x0020088A
;   V008_patchSpriteObjAdd 7,0x002008DE
;   V008_patchSpriteObjAdd 7,0x00200908
;   V008_patchSpriteObjAdd 7,0x00200952
;   V008_patchSpriteObjAdd 7,0x0020097C

  ; you know what, i'm going to use my executive authority to declare that
  ; the pendant sprites really shouldn't be overlaying the copyright text.
  ; let's flip the order of those.
  
  V008_patchSpriteObjAdd 7,0x0020084E
  V008_patchSpriteObjAdd 7,0x00200878
  V008_patchSpriteObjAdd 7,0x002008CC
  V008_patchSpriteObjAdd 7,0x002008F6
  V008_patchSpriteObjAdd 7,0x00200940
  V008_patchSpriteObjAdd 7,0x0020096A
  V008_patchSpriteObjAddWithAddr 0x201552,0x00200860
  V008_patchSpriteObjAddWithAddr 0x2015C2,0x0020088A
  V008_patchSpriteObjAddWithAddr 0x201552,0x002008DE
  V008_patchSpriteObjAddWithAddr 0x2015C2,0x00200908
  V008_patchSpriteObjAddWithAddr 0x201552,0x00200952
  V008_patchSpriteObjAddWithAddr 0x2015C2,0x0020097C
  
  ;===============================
  ; 
  ;===============================
  
  V008_patchSlideTime 0x00200122
  V008_patchSlideTime 0x0020020A
  V008_patchSlideTime 0x002002DC
  V008_patchSlideTime 0x002003AE
  V008_patchSlideTime 0x00200480
  V008_patchSlideTime 0x00200552
  V008_patchSlideTime 0x00200624
  
  ;===============================
  ; clean up subtitles if
  ; cancelled with start
  ;===============================
  
  SECTION_OVERWRITE V008_cleanUpOnCancel1,0x00200C28
    jmp V008_cleanUpOnCancel2
  ENDS
  
  OPEN_FREESPACE fs_V008_eof
    V008_cleanUpOnCancel2:
      jsr V008_stopSubtitles
      
      ; make up work
      lea 0xFFD080,a1
      jmp 0x00200C2E
  CLOSE_FREESPACE
  
  ;===============================
  ; fade-out counter
  ;===============================
  
;   SECTION_OVERWRITE V008_doFadeOutCount,0x0020009C
;     jmp V008_doFadeOutCount2
;   ENDS
;   
;   OPEN_FREESPACE fs_V008_eof
;     V008_doFadeOutCount2:
;       ; make up work: do fade
;       lea 0xFFD080,a1
;       jsr 0x002000A2
;       
; ;       tst.b V008_forcePlaneARefreshAtNextFadeEnd
; ;       beq.s @noPlaneA
; ;         move.b #1,V008_forcePlaneARefreshFlag
; ;         clr.b V008_forcePlaneARefreshAtNextFadeEnd
; ;       @noPlaneA:
; ;       
; ;       tst.b V008_forcePlaneBRefreshAtNextFadeEnd
; ;       beq.s @noPlaneB
; ;         move.b #1,V008_forcePlaneBRefreshFlag
; ;         clr.b V008_forcePlaneBRefreshAtNextFadeEnd
; ;       @noPlaneB:
;       
;       ; increment counter
;       addq.b #1,V008_fadeOutCounter
;       rts
;     
;     V008_fadeOutCounter:
;       dc.b 0x00
;     V008_forcePaletteRefreshFlag:
;       dc.b 0x00
; ;     V008_forcePlaneARefreshFlag:
; ;       dc.b 0x00
; ;     V008_forcePlaneBRefreshFlag:
; ;       dc.b 0x00
; ;     V008_forcePlaneARefreshAtNextFadeEnd:
; ;       dc.b 0x00
; ;     V008_forcePlaneBRefreshAtNextFadeEnd:
; ;       dc.b 0x00
;     EVEN
;   CLOSE_FREESPACE
    
  ;===============================
  ; subtitles
  ;===============================
  
  OPEN_FREESPACE fs_V008_eof
    V008_subtitleScript:
      subs_resetTimescale
;       subs_setTimescale 9950
      
      subOp_setTileAllocList V008_tileAllocList_main
      
;       subOp_writeWord (V008_subs_lineBaseYArray+0),(subs_groupA_defaultBaseY+9)
;       subOp_writeWord (V008_subs_lineBaseYArray+2),(subs_groupB_defaultBaseY-15)
      
      subOp_waitForSyncCounter 1
        
        subOp_setPalette 3
        subOp_setFgColor 0xF
        subOp_setBgColor 0x1
      
      ; "miurosu machi"
      subOp_waitUntilMsf 0,14,420
      subOp_incAndFinalize "out/script/scene/v008-sub_0.bin"
      subOp_incAndFinalize "out/script/scene/v008-sub_1.bin"
      subOp_waitUntilMsf 0,15,420
      subOp_flip
      
      ; "minna no koto"
      subOp_incAndFinalize "out/script/scene/v008-sub_2.bin"
      subOp_incAndFinalize "out/script/scene/v008-sub_3.bin"
      subOp_waitUntilMsf 0,21,599
      subOp_flip
      
      ; "haru sakura no"
      subOp_incAndFinalize "out/script/scene/v008-sub_4.bin"
      subOp_incAndFinalize "out/script/scene/v008-sub_5.bin"
      subOp_waitUntilMsf 0,27,171
      subOp_flip
      
      ; "natsu poolside"
      subOp_incAndFinalize "out/script/scene/v008-sub_6.bin"
      subOp_incAndFinalize "out/script/scene/v008-sub_7.bin"
      subOp_waitUntilMsf 0,33,027
      subOp_flip
      
      ; "aki poplar"
      subOp_incAndFinalize "out/script/scene/v008-sub_8.bin"
      subOp_incAndFinalize "out/script/scene/v008-sub_9.bin"
      subOp_waitUntilMsf 0,39,231
      subOp_flip
      
      ; "fuyu yuki no"
      subOp_incAndFinalize "out/script/scene/v008-sub_10.bin"
      subOp_incAndFinalize "out/script/scene/v008-sub_11.bin"
      subOp_waitUntilMsf 0,45,419
      subOp_flip
      
      ; "minna minna"
      subOp_incAndFinalize "out/script/scene/v008-sub_12.bin"
      subOp_incAndFinalize "out/script/scene/v008-sub_13.bin"
      subOp_waitUntilMsf 0,51,507
      subOp_flip
      
      ; "donna koto mo"
      subOp_incAndFinalize "out/script/scene/v008-sub_14.bin"
      subOp_incAndFinalize "out/script/scene/v008-sub_15.bin"
      subOp_waitUntilMsf 0,57,695
      subOp_flip
      
      ; "minna minna"
      subOp_incAndFinalize "out/script/scene/v008-sub_12.bin"
      subOp_incAndFinalize "out/script/scene/v008-sub_13.bin"
      subOp_waitUntilMsf 1,3,849
      subOp_flip
      
      ; "lip wa shiawase"
      subOp_incAndFinalize "out/script/scene/v008-sub_18.bin"
      subOp_incAndFinalize "out/script/scene/v008-sub_19.bin"
      subOp_waitUntilMsf 1,9,987
      subOp_flip
      
;       subOp_waitUntilMsf 1,14,204
      subOp_waitUntilMsf 1,14,404
      subOp_off
      
      ; "minna minna"
      subOp_incAndFinalize "out/script/scene/v008-sub_12.bin"
      subOp_incAndFinalize "out/script/scene/v008-sub_13.bin"
      subOp_waitUntilMsf 1,25,361
      subOp_flip
      
      ; "donna koto mo"
      subOp_incAndFinalize "out/script/scene/v008-sub_14.bin"
      subOp_incAndFinalize "out/script/scene/v008-sub_15.bin"
      subOp_waitUntilMsf 1,31,482
      subOp_flip
      
      ; "omoidetachi"
      subOp_incAndFinalize "out/script/scene/v008-sub_16.bin"
      subOp_incAndFinalize "out/script/scene/v008-sub_17.bin"
      subOp_waitUntilMsf 1,37,599
      subOp_flip
      
      ; "lip wa shiawase"
      subOp_incAndFinalize "out/script/scene/v008-sub_18.bin"
      subOp_incAndFinalize "out/script/scene/v008-sub_19.bin"
      subOp_waitUntilMsf 1,43,754
      subOp_flip
      
;       subOp_waitUntilMsf 1,47,996
      subOp_waitUntilMsf 1,48,196
      subOp_off
      
      ; done
      subOp_break
      dc.b subs_op_terminator
    
    V008_tileAllocList_main:
      subs_makeTileAllocListRange 0xA800,0xB000
      subs_makeTileAllocListRange 0xF000,0x10000
      subs_makeTileAllocListEnd
    
    EVEN
    V008_doSyncUp:
      ; ensure audio has actually started
      jsr V008_waitForCdAudioStart
      
      ; cd audio has started, so increment sync counter
;       addi.w #1,V008_subs_syncCounter
      
      ; make up work
      lea 0x22153A,a0
      jmp 0x002000CE
;     V008_doSyncUp:
;       ; make up work
;       bset #3,0xFFFFFC01.w
;       ; call original audio wait logic
;       jsr 0x002049FA
;       
;       ; cd audio has started, so increment sync counter
;       addi.w #1,V008_subs_syncCounter
;       
;       ; make up work
;       moveq #0xC,d0
;       jmp 0x00204A12
  CLOSE_FREESPACE
    
  ;===============================
  ; 
  ;===============================
  
;   SECTION_OVERWRITE V008_doNewCreditsDisplay,0x0020017A
;     jmp V008_newCreditsDisplay
;   ENDS
    
  OPEN_FREESPACE fs_V008_eof
;     V008_creditsPageNum:
;       dc.w 0xFFFF
    
    V008_creditsGrpPageTable:
      SETVAR iterator_num,0
      while (iterator_num<V008_numCreditsPages)
        NUM2STR iterator_num
        
        dc.l V008_creditsGrpPage_{retStr}
        dc.w V008_ed_credits{retStr}_grp_decmpSize
        dc.w 0x0000
        
        INCVAR iterator_num
      endw
    
    V008_creditsSpriteObjTable:
      SETVAR iterator_num,0
      while (iterator_num<V008_numCreditsPages)
        NUM2STR iterator_num
        
        dc.l V008_creditsSpriteObj_{retStr}
        dc.w V008_ed_credits{retStr}_sprites_size
        dc.w 0x0000
        
        INCVAR iterator_num
      endw
    
    V008_addPageSpriteObj:
;       move.w V008_creditsPageNum,d0
      lsl.w #3,d0
      lea V008_creditsSpriteObjTable,a2
      movea.l (a2,d0.w),a1
      
      moveq #0,d0
      moveq #0,d1
      jmp V008_addObjToSpriteList
    
    V008_loadExtraCreditsPageGrp:
;       addq.w #1,V008_creditsPageNum
      lea V008_creditsGrpPageTable,a2
;       move.w V008_creditsPageNum,d0
      lsl.w #3,d0
      
      movea.l (a2,d0.w),a0
      move.w 4(a2,d0.w),d0
      
      lea V008_decmpBuffer,a1
      jsr V008_decmpRuxLz
      
      START_VRAM_WRITE V008_grpPageVramLoadAddr,a6
    ; d0 = size in bytes
    V008_doVramLoadFromDecmpBuf:
      lea V008_decmpBuffer,a0
      lsr.w #2,d0
      subq.w #1,d0
      @loop:
        move.l (a0)+,(a6)
        dbf d0,@loop
      rts
  CLOSE_FREESPACE

;   OPEN_FREESPACE fs_V008_eof
;     ; HACK: anti-blastem measures
;     rept 0x2000
;       dc.b 0
;     endr
;   CLOSE_FREESPACE
