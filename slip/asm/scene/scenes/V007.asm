
;===============================================================================
; credits
;===============================================================================

  OPEN_FILE F_V007
  
  include "asm/gen/V007_cmp.inc"
  
  ;=====
  ; constants
  ;=====

V007_numCreditsPages equ 8
V007_numCreditsTextSections equ 25
V007_planeABuffer equ 0x201634
  
  ;=====
  ; existing variables
  ;=====
  
; V007_addObjToSpriteTable equ 0x203B88
V007_creditsPageNum equ 0x201196
V007_decmpBuffer equ 0x238000
  
  ;=====
  ; existing routines
  ;=====
  
V007_fadeIn equ 0x2002E2
V007_fadeTextIn equ 0x20030E
V007_fadeTextOut equ 0x20033E
V007_fadeOut equ 0x20037E
V007_addFixedPosObjToSpriteTable equ 0x200434
V007_loadPlaneATilemap equ 0x200446
V007_loadTileGraphics equ 0x20046C
V007_loadPalette equ 0x2004B8
  
  ;===============================
  ; set sync flag once cd audio
  ; is started
  ;===============================
  
  SECTION_OVERWRITE V007_syncUp1,0x00200136
    jmp V007_doSyncUp
  ENDS
    
  ;===============================
  ; begin in 32-tile width mode
  ;===============================
  
  ; original game uses 40-tile res for the game logo at the start and
  ; 32-tile res for everything else. unfortunately, we need to keep
  ; subtitles on screen across this transition, so that simply won't work:
  ; even if we account for the differing horizontal position needed to
  ; center the subtitles sprites, there will be a very jarring jump
  ; when this occurs.
  ; but we have to redraw the logo anyway, so we can just drop it to low-res
  ; mode and make the problem go away.
  
  SECTION_OVERWRITE V007_startLowRes,0x002006C2
;     dc.w 0x8C81
    dc.w 0x8C00
  ENDS
    
  ;===============================
  ; decompressor
  ;===============================
    
  OPEN_FREESPACE fs_V007_eof
    MAKE_decmpRuxLz V007
  CLOSE_FREESPACE
    
  ;===============================
  ; new graphics and maps
  ;===============================
  
  MAKE_ARRAY V007_autoFsArray
  ARRAY_PUSH_STRING V007_autoFsArray,"fs_V007_eof"
;   ARRAY_PUSH_STRING V007_autoFsArray,"fs_V007_eof2"
  
;   AUTOFREESPACE_START V007_autoFsArray
;   while (autoFreeSpace_allPassesDone == 0)
;   AUTOFREESPACE_STARTSUB testAutoFreeSpaceLabel1
;     
;   AUTOFREESPACE_ENDSUB
;   endw
  
;   AUTOFREESPACE_INCBIN V007_autoFsArray,V007_test1,"out/grp/credits_page0.bin"
;   AUTOFREESPACE_INCBIN V007_autoFsArray,V007_test2,"out/grp/credits_page1.bin"

  SETVAR iterator_incBin,0
  while (iterator_incBin<V007_numCreditsPages)
    NUM2STR iterator_incBin
    AUTOFREESPACE_INCBIN V007_autoFsArray,V007_creditsGrpPage_{retStr},"out/grp/credits_page{retStr}.bin"
    INCVAR iterator_incBin
  endw

  SETVAR iterator_incBin,0
  while (iterator_incBin<V007_numCreditsTextSections)
    NUM2STR iterator_incBin
    AUTOFREESPACE_INCBIN V007_autoFsArray,V007_creditsMap_{retStr},"out/maps/credits_{retStr}.bin"
    INCVAR iterator_incBin
  endw
  
  AUTOFREESPACE_INCBIN V007_autoFsArray,V007_creditsLogo_grp,"out/grp/credits_title_grp.bin"
  AUTOFREESPACE_INCBIN V007_autoFsArray,V007_creditsLogo_map,"out/maps/credits_title_map.bin"
  AUTOFREESPACE_INCBIN V007_autoFsArray,V007_creditsEnd_grp,"out/grp/credits_end_grp.bin"
  AUTOFREESPACE_INCBIN V007_autoFsArray,V007_creditsEnd_map,"out/maps/credits_end_map.bin"
    
  ;===============================
  ; new logo
  ;===============================
  
  SECTION_OVERWRITE V007_doNewLogo,0x00200146
    jmp V007_newCreditsLogo
  ENDS
  
  OPEN_FREESPACE fs_V007_eof
    V007_newCreditsLogo:
      ; decmp and load grp
      lea V007_creditsLogo_grp,a0
      lea V007_decmpBuffer,a1
      jsr V007_decmpRuxLz
      START_VRAM_WRITE 0x0000,a6
      move.w #V007_credits_title_grp_decmpSize,d0
      jsr V007_doVramLoadFromDecmpBuf
      
      ; make up work: load palette
      lea 0x22176A,a2
      jsr V007_loadPalette
      
      ; decmp and load map
      lea V007_creditsLogo_map,a0
      lea V007_planeABuffer+0x000,a1
      jsr V007_decmpRuxLz
      bset #vsyncActionFlags_bit_sendPlaneA,vsyncActionFlags
      bset #vsyncReadyFlags_bit_triggerVdpSend,vsyncReadyFlags
      BIOS_WAIT_FRAME
      
      jmp 0x00200164
  CLOSE_FREESPACE
    
  ;===============================
  ; new display loop
  ;===============================
  
  SECTION_OVERWRITE V007_doNewCreditsDisplay,0x0020017A
    jmp V007_newCreditsDisplay
  ENDS
    
  OPEN_FREESPACE fs_V007_eof
    V007_newCreditsDisplay:
      move.w #0,V007_textSectionNum
      @loop:
        LEA      0x2006FA,A1
        MOVE.W   V007_creditsPageNum,D0
        LSL.W    #2,D0
        ADDA.L   D0,A1
        MOVEA.L  (A1),A1
        jsr      V007_loadTileGraphics
        
        LEA      0x20075A,A1
        MOVE.W   V007_creditsPageNum,D0
        LSL.W    #2,D0
        ADDA.L   D0,A1
        MOVEA.L  (A1),A1
        jsr      0x200492
        LEA      0x20071A,A2
        MOVE.W   V007_creditsPageNum,D0
        LSL.W    #2,D0
        ADDA.L   D0,A2
        MOVEA.L  (A2),A2
        jsr      V007_loadPalette
        jsr      0x2004D6
        LEA      0x20073A,A0
        MOVE.W   V007_creditsPageNum,D0
        LSL.W    #2,D0
        ADDA.L   D0,A0
        MOVEA.L  (A0),A0
        jsr      V007_loadPlaneATilemap
        
        jsr V007_loadExtraCreditsPageGrp
        
        ;=====
        ; text section 0
        ;=====
        
        jsr      V007_resetSpriteTable_type3
;         LEA      0x20077A,A1
;         MOVE.W   V007_creditsPageNum,D0
;         LSL.W    #2,D0
;         ADDA.W   D0,A1
;         MOVEA.L  (A1),A1
;         jsr      V007_addFixedPosObjToSpriteTable
        jsr      V007_finishSpriteTable_type3
        jsr V007_loadCreditsTextSection
        addq.w #1,V007_textSectionNum
        
        ; fade in everything
        jsr      V007_fadeIn
        ; wait 346 frames
        MOVE.L   #0x15A,D0
        MOVEQ    #0x6,D7
        TRAP     #0x0
        
        ;=====
        ; text section 1
        ;=====
        
        jsr      V007_fadeTextOut
        jsr      V007_resetSpriteTable_type3
;         LEA      0x20079A,A1
;         MOVE.W   V007_creditsPageNum,D0
;         LSL.W    #2,D0
;         ADDA.W   D0,A1
;         MOVEA.L  (A1),A1
;         jsr      V007_addFixedPosObjToSpriteTable
        jsr      V007_finishSpriteTable_type3
        jsr V007_loadCreditsTextSection
        addq.w #1,V007_textSectionNum
        
        jsr      V007_fadeTextIn
        ; wait 345 frames
        MOVE.L   #0x159,D0
        MOVEQ    #0x6,D7
        TRAP     #0x0
        
        ;=====
        ; text section 2
        ;=====
        
        jsr      V007_fadeTextOut
        jsr      V007_resetSpriteTable_type3
;         LEA      0x2007BA,A1
;         MOVE.W   V007_creditsPageNum,D0
;         LSL.W    #2,D0
;         ADDA.W   D0,A1
;         MOVEA.L  (A1),A1
;         jsr      V007_addFixedPosObjToSpriteTable
        jsr      V007_finishSpriteTable_type3
        jsr V007_loadCreditsTextSection
        addq.w #1,V007_textSectionNum
        
        jsr      V007_fadeTextIn
        ; wait 345 frames
        MOVE.L   #0x159,D0
        MOVEQ    #0x6,D7
        TRAP     #0x0
        MOVE.W   V007_creditsPageNum,D0
        CMPI.W   #0x2,D0
        BNE.S    @noFourthPage
        ; only for page 2, display a fourth text section
          ;=====
          ; text section 3
          ;=====
          jsr      V007_fadeTextOut
          jsr      V007_resetSpriteTable_type3
;           LEA      0x2007DA,A1
;           MOVEA.L  (A1),A1
;           jsr      V007_addFixedPosObjToSpriteTable
          jsr      V007_finishSpriteTable_type3
          jsr V007_loadCreditsTextSection
          addq.w #1,V007_textSectionNum
          
          jsr      V007_fadeTextIn
          ; wait 345 frames
          MOVE.L   #0x159,D0
          MOVEQ    #0x6,D7
          TRAP     #0x0
        @noFourthPage:
        jsr      V007_fadeOut
        ADDI.W   #0x1,V007_creditsPageNum
        CMPI.W   #0x8,V007_creditsPageNum
        BNE      @loop
      @done:
      ;=====
      ; display end card
      ;=====
      
      ; decmp and load grp
      lea V007_creditsEnd_grp,a0
      lea V007_decmpBuffer,a1
      jsr V007_decmpRuxLz
      START_VRAM_WRITE 0x0000,a6
      move.w #V007_credits_end_grp_decmpSize,d0
      jsr V007_doVramLoadFromDecmpBuf
      
      ; make up work: load palette
      lea 0x223A64,a2
      jsr V007_loadPalette
      
      ; decmp and load map
      lea V007_creditsEnd_map,a0
      lea V007_planeABuffer+0x000,a1
      jsr V007_decmpRuxLz
      bset #vsyncActionFlags_bit_sendPlaneA,vsyncActionFlags
      bset #vsyncReadyFlags_bit_triggerVdpSend,vsyncReadyFlags
      BIOS_WAIT_FRAME
      
      ; wait 3472 frames (~58 seconds)
      jsr V007_fadeIn
      MOVE.L   #0xD90,D0
      MOVEQ    #0x6,D7
      TRAP     #0x0
      
      jmp 0x002002D8
    
    V007_textSectionNum:
      dc.w 0x0000
    
    V007_creditsGrpPageTable:
      SETVAR iterator_num,0
      while (iterator_num<V007_numCreditsPages)
        NUM2STR iterator_num
        
        dc.l V007_creditsGrpPage_{retStr}
        dc.w V007_credits_page{retStr}_decmpSize
        dc.w 0x0000
        
        INCVAR iterator_num
      endw
    
    V007_creditsTextMapTable:
      SETVAR iterator_num,0
      while (iterator_num<V007_numCreditsTextSections)
        NUM2STR iterator_num
        
        dc.l V007_creditsMap_{retStr}
        dc.w V007_credits_{retStr}_decmpSize
        dc.w 0x0000
        
        INCVAR iterator_num
      endw
    
    V007_loadExtraCreditsPageGrp:
      lea V007_creditsGrpPageTable,a2
      move.w V007_creditsPageNum,d0
      lsl.w #3,d0
      
      movea.l (a2,d0.w),a0
      move.w 4(a2,d0.w),d0
      
      lea V007_decmpBuffer,a1
      jsr V007_decmpRuxLz
      
      START_VRAM_WRITE 0x6000,a6
    ; d0 = size in bytes
    V007_doVramLoadFromDecmpBuf:
      lea V007_decmpBuffer,a0
      lsr.w #2,d0
      subq.w #1,d0
      @loop:
        move.l (a0)+,(a6)
        dbf d0,@loop
      rts
    
    V007_loadCreditsTextSection:
      lea V007_creditsTextMapTable,a2
      move.w V007_textSectionNum,d0
      lsl.w #3,d0
      
      movea.l (a2,d0.w),a0
      move.w 4(a2,d0.w),d0
      
;       lea V007_decmpBuffer,a1
;       jsr V007_decmpRuxLz
;       
;       START_VRAM_WRITE 0xE880,a6
;       bra.s V007_doVramLoadFromDecmpBuf
      
      lea V007_planeABuffer+0x800,a1
      jsr V007_decmpRuxLz
      bset #vsyncActionFlags_bit_sendPlaneA,vsyncActionFlags
      bset #vsyncReadyFlags_bit_triggerVdpSend,vsyncReadyFlags
      BIOS_WAIT_FRAME
      rts
      
  CLOSE_FREESPACE
  
  ;===============================
  ; fade-out counter
  ;===============================
  
;   SECTION_OVERWRITE V007_doFadeOutCount,0x0020009C
;     jmp V007_doFadeOutCount2
;   ENDS
;   
;   OPEN_FREESPACE fs_V007_eof
;     V007_doFadeOutCount2:
;       ; make up work: do fade
;       lea 0xFFD080,a1
;       jsr 0x002000A2
;       
; ;       tst.b V007_forcePlaneARefreshAtNextFadeEnd
; ;       beq.s @noPlaneA
; ;         move.b #1,V007_forcePlaneARefreshFlag
; ;         clr.b V007_forcePlaneARefreshAtNextFadeEnd
; ;       @noPlaneA:
; ;       
; ;       tst.b V007_forcePlaneBRefreshAtNextFadeEnd
; ;       beq.s @noPlaneB
; ;         move.b #1,V007_forcePlaneBRefreshFlag
; ;         clr.b V007_forcePlaneBRefreshAtNextFadeEnd
; ;       @noPlaneB:
;       
;       ; increment counter
;       addq.b #1,V007_fadeOutCounter
;       rts
;     
;     V007_fadeOutCounter:
;       dc.b 0x00
;     V007_forcePaletteRefreshFlag:
;       dc.b 0x00
; ;     V007_forcePlaneARefreshFlag:
; ;       dc.b 0x00
; ;     V007_forcePlaneBRefreshFlag:
; ;       dc.b 0x00
; ;     V007_forcePlaneARefreshAtNextFadeEnd:
; ;       dc.b 0x00
; ;     V007_forcePlaneBRefreshAtNextFadeEnd:
; ;       dc.b 0x00
;     EVEN
;   CLOSE_FREESPACE
    
  ;===============================
  ; subtitles
  ;===============================
  
  OPEN_FREESPACE fs_V007_eof
    V007_subtitleScript:
      subs_resetTimescale
;       subs_setTimescale 9950
      
      subOp_setTileAllocList V007_tileAllocList_main
      
      subOp_writeWord (V007_subs_lineBaseYArray+0),(subs_groupA_defaultBaseY+9)
      subOp_writeWord (V007_subs_lineBaseYArray+2),(subs_groupB_defaultBaseY-15)
      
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
      
      ; "li la lu lu"
      subOp_waitUntilMsf 0,1,000
      subOp_incAndFinalize "out/script/scene/op02-sub_0.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_1.bin"
      subOp_waitUntilMsf 0,1,829
      subOp_flip
      
      ; "li la lu lu lip"
      subOp_incAndFinalize "out/script/scene/op02-sub_2.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_3.bin"
      subOp_waitUntilMsf 0,5,239
      subOp_flip
      
      ; "li la lu lu"
      subOp_incAndFinalize "out/script/scene/op02-sub_0.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_1.bin"
      subOp_waitUntilMsf 0,8,659
      subOp_flip
      
      ; "li la lu lu lip"
      subOp_incAndFinalize "out/script/scene/op02-sub_2.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_3.bin"
      subOp_waitUntilMsf 0,12,047
      subOp_flip
      
      ; "lip wa mahou no"
      subOp_incAndFinalize "out/script/scene/op02-sub_8.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_9.bin"
      subOp_waitUntilMsf 0,15,895
      subOp_flip
      
      ; "lip lip"
      subOp_incAndFinalize "out/script/scene/op02-sub_10.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_11.bin"
      subOp_waitUntilMsf 0,22,(302-100)
      subOp_flip
      
      subOp_waitUntilMsf 0,27,874
      subOp_off
      
      ;===================
      
      ; "toshigoro da mono"
      subOp_incAndFinalize "out/script/scene/op02-sub_12.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_13.bin"
      subOp_waitUntilMsf 0,32,786
      subOp_flip
      
      ; "nayamigoto nado"
      subOp_incAndFinalize "out/script/scene/op02-sub_14.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_15.bin"
      subOp_waitUntilMsf 0,39,618
      subOp_flip
      
      ; "mainichi deau"
      subOp_incAndFinalize "out/script/scene/op02-sub_16.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_17.bin"
      subOp_waitUntilMsf 0,46,447
      subOp_flip
      
      ; "kuyokuyo shiteru"
      subOp_incAndFinalize "out/script/scene/op02-sub_18.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_19.bin"
      subOp_waitUntilMsf 0,53,270
      subOp_flip
      
      subOp_waitUntilMsf 0,58,(378+100)
      subOp_off
      
      ; "aa sekai no"
      subOp_incAndFinalize "out/script/scene/op02-sub_20.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_21.bin"
      subOp_waitUntilMsf 0,59,920
      subOp_flip
      
      ; "mekurumeku tokimeki"
      subOp_incAndFinalize "out/script/scene/op02-sub_22.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_23.bin"
      subOp_waitUntilMsf 1,6,075
      subOp_flip
      
      subOp_waitUntilMsf 1,12,507
      subOp_off
      
      ;===================
      
      ; "li la lu lu"
      subOp_incAndFinalize "out/script/scene/op02-sub_0.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_1.bin"
      subOp_waitUntilMsf 1,13,577
      subOp_flip
      
      ; "li la lu lu lip"
      subOp_incAndFinalize "out/script/scene/op02-sub_2.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_3.bin"
      subOp_waitUntilMsf 1,16,984
      subOp_flip
      
      ; "li la lu lu"
      subOp_incAndFinalize "out/script/scene/op02-sub_0.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_1.bin"
      subOp_waitUntilMsf 1,20,404
      subOp_flip
      
      ; "li la lu lu lip"
      subOp_incAndFinalize "out/script/scene/op02-sub_2.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_3.bin"
      subOp_waitUntilMsf 1,23,828
      subOp_flip
      
      ; "lip wa mahou no"
      subOp_incAndFinalize "out/script/scene/op02-sub_8.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_9.bin"
      subOp_waitUntilMsf 1,27,665
      subOp_flip
      
      ; "lip lip"
      subOp_incAndFinalize "out/script/scene/op02-sub_10.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_11.bin"
;       subOp_waitUntilMsf 1,34,025
      subOp_waitUntilMsf 1,33,950
      subOp_flip
      
      subOp_waitUntilMsf 1,40,069
      subOp_off
      
      ;===================
      
      ; "tatoe namida ga"
      subOp_waitUntilMsf 2,14,312
      subOp_incAndFinalize "out/script/scene/op02-sub_24.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_25.bin"
      subOp_waitUntilMsf 2,15,312
      subOp_flip
      
      ; "tanoshii koto o"
      subOp_incAndFinalize "out/script/scene/op02-sub_26.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_27.bin"
      subOp_waitUntilMsf 2,22,135
      subOp_flip
      
      ; "fushigi to genki"
      subOp_incAndFinalize "out/script/scene/op02-sub_28.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_29.bin"
      subOp_waitUntilMsf 2,28,969
      subOp_flip
      
      ; "wakuwaku yuuki"
      subOp_incAndFinalize "out/script/scene/op02-sub_30.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_31.bin"
      subOp_waitUntilMsf 2,35,808
      subOp_flip
      
;       subOp_waitUntilMsf 2,40,951
      subOp_waitUntilMsf 2,41,(151-50)
      subOp_off
      
      ;===================
      
      ; "aa sekai no"
      subOp_incAndFinalize "out/script/scene/op02-sub_20.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_21.bin"
      subOp_waitUntilMsf 2,42,420
      subOp_flip
      
      ; "mekurumeku tokimeki"
      subOp_incAndFinalize "out/script/scene/op02-sub_22.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_23.bin"
      subOp_waitUntilMsf 2,48,610
      subOp_flip
      
      subOp_waitUntilMsf 2,54,672
      subOp_off
      
        subOp_setPalette 1
      
      ; "li la lu lu"
      subOp_incAndFinalize "out/script/scene/op02-sub_0.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_1.bin"
      subOp_waitUntilMsf 2,56,080
      subOp_flip
      
      ; "li la lu lu lip"
      subOp_incAndFinalize "out/script/scene/op02-sub_2.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_3.bin"
      subOp_waitUntilMsf 2,59,508
      subOp_flip
      
      ; "li la lu lu"
      subOp_incAndFinalize "out/script/scene/op02-sub_0.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_1.bin"
      subOp_waitUntilMsf 3,2,932
      subOp_flip
      
      ; "li la lu lu lip"
      subOp_incAndFinalize "out/script/scene/op02-sub_2.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_3.bin"
      subOp_waitUntilMsf 3,6,345
      subOp_flip
      
        subOp_setPalette 3
        subOp_setFgColor 0x1
        subOp_setBgColor 0x7
      
      ; "lip wa mahou no"
      subOp_incAndFinalize "out/script/scene/op02-sub_8.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_9.bin"
      subOp_waitUntilMsf 3,10,210
      subOp_flip
      
      ; "lip lip"
      subOp_incAndFinalize "out/script/scene/op02-sub_10.bin"
      subOp_incAndFinalize "out/script/scene/op02-sub_11.bin"
      subOp_waitUntilMsf 3,16,(593-100)
      subOp_flip
      
      subOp_waitUntilMsf 3,21,(601+100)
      subOp_off
      
      ; done
      subOp_break
      dc.b subs_op_terminator
    
    V007_tileAllocList_main:
;       subs_makeTileAllocListRange 0xC000,0xD000
      subs_makeTileAllocListRange 0xD000,0xD800
      subs_makeTileAllocListRange 0xF000,0x10000
      subs_makeTileAllocListEnd
    
    EVEN
    V007_doSyncUp:
      ; ensure audio has actually started
      jsr V007_waitForCdAudioStart
      
      ; cd audio has started, so increment sync counter
;       addi.w #1,V007_subs_syncCounter
      
      ; make up work: wait
;       move.w #0x3C,d0
;       move.w #6,d7
;       trap #0
      BIOS_WAIT_FRAME
      
      jmp 0x0020013E
;     V007_doSyncUp:
;       ; make up work
;       bset #3,0xFFFFFC01.w
;       ; call original audio wait logic
;       jsr 0x002049FA
;       
;       ; cd audio has started, so increment sync counter
;       addi.w #1,V007_subs_syncCounter
;       
;       ; make up work
;       moveq #0xC,d0
;       jmp 0x00204A12

    ; HACK
;     rept 0x4000
;       dc.b 0
;     endr
  CLOSE_FREESPACE
