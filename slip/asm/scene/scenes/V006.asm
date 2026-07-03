
;===============================================================================
; magic world ending
;===============================================================================

  OPEN_FILE F_V006
  
V006_addObjToSpriteTable equ 0x203B88
  
  ;===============================
  ; set sync flag once cd audio
  ; is started
  ;===============================
  
  SECTION_OVERWRITE V006_syncUp1,0x0020003A
    jmp V006_doSyncUp
  ENDS
    
  ;===============================
  ; sprite patch for stupid fucking 10 pixels or so
  ; during a fadeout
  ;===============================
  
  SECTION_OVERWRITE V006_familySpritePatch1,0x00200AC8
    jmp V006_familySpritePatch2
  ENDS
  
  OPEN_FREESPACE fs_V006_eof
    V006_familySpritePatch2:
      ; make up work (fade)
      jsr 0x20009C
      
      ; generate patch sprites
      lea vdp_dataPort,a0
      START_VRAM_WRITE 0x9000,a0
      
      move.l #0xF0000000,(a0)
      move.l #0x00000000,(a0)
      move.l #0x00000000,(a0)
      move.l #0x00000000,(a0)
      move.l #0x00000000,(a0)
      move.l #0x00000000,(a0)
      move.l #0x00000000,(a0)
      move.l #0x00000000,(a0)
      
      move.l #0x0FF00000,(a0)
      move.l #0x000F0000,(a0)
      move.l #0xFF000000,(a0)
      move.l #0x00F00000,(a0)
      move.l #0x00000000,(a0)
      move.l #0x00000000,(a0)
      move.l #0x00000000,(a0)
      move.l #0x00000000,(a0)
      
      jmp 0x00200ACE
    
    familySpritePatchObj1:
      ; x
      dc.w 130+0x80
      ; y
      dc.w 47+0x78
      ; size + dummy link + end-of-list flag (bit 15)
      dc.w 0x0000
      ; flags
      dc.w 0x8000|(0x9020/0x20)
      
      ; x
      dc.w 116+0x80
      ; y
      dc.w 62+0x78
      ; size + dummy link + end-of-list flag (bit 15)
      dc.w 0x0000
      ; flags
      dc.w 0x8400|(0x9000/0x20)
      
      ; x
      dc.w 125+0x80
      ; y
      dc.w 62+0x78
      ; size + dummy link + end-of-list flag (bit 15)
      dc.w 0x0000
      ; flags
      dc.w 0x8400|(0x9000/0x20)
      
      ; x
      dc.w 127+0x80
      ; y
      dc.w 62+0x78
      ; size + dummy link + end-of-list flag (bit 15)
      dc.w 0x8000
      ; flags
      dc.w 0x8400|(0x9000/0x20)
    
    V006_familySpritePatch_doLastFrame:
      move.w #0,d0
      move.w #0,d1
      lea familySpritePatchObj1(pc),a1
      jsr V006_addObjToSpriteTable
      
      ; make up work
      lea 0x2014C4,a1
      jsr 0x00200F40
      jmp 0x00200F30
  CLOSE_FREESPACE
  
  SECTION_OVERWRITE V006_familySpritePatch3,0x00200F26
    jmp V006_familySpritePatch_doLastFrame
  ENDS
    
  ;===============================
  ; fade-out counter
  ;===============================
  
  SECTION_OVERWRITE V006_doFadeOutCount,0x0020009C
    jmp V006_doFadeOutCount2
  ENDS
  
  OPEN_FREESPACE fs_V006_eof
    V006_doFadeOutCount2:
      ; make up work: do fade
      lea 0xFFD080,a1
      jsr 0x002000A2
      
;       tst.b V006_forcePlaneARefreshAtNextFadeEnd
;       beq.s @noPlaneA
;         move.b #1,V006_forcePlaneARefreshFlag
;         clr.b V006_forcePlaneARefreshAtNextFadeEnd
;       @noPlaneA:
;       
;       tst.b V006_forcePlaneBRefreshAtNextFadeEnd
;       beq.s @noPlaneB
;         move.b #1,V006_forcePlaneBRefreshFlag
;         clr.b V006_forcePlaneBRefreshAtNextFadeEnd
;       @noPlaneB:
      
      ; increment counter
      addq.b #1,V006_fadeOutCounter
      rts
    
    V006_fadeOutCounter:
      dc.b 0x00
    V006_forcePaletteRefreshFlag:
      dc.b 0x00
;     V006_forcePlaneARefreshFlag:
;       dc.b 0x00
;     V006_forcePlaneBRefreshFlag:
;       dc.b 0x00
;     V006_forcePlaneARefreshAtNextFadeEnd:
;       dc.b 0x00
;     V006_forcePlaneBRefreshAtNextFadeEnd:
;       dc.b 0x00
    EVEN
  CLOSE_FREESPACE
    
  ;===============================
  ; subtitles
  ;===============================
  
  OPEN_FREESPACE fs_V006_eof
    V006_subtitleScript:
      subs_resetTimescale
;       subs_setTimescale 9950
      
      subOp_setTileAllocList V006_tileAllocList_main
      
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
      
      ; "dou?"
      subOp_waitUntilMsf 0,3,743
      subOp_incAndFinalize "out/script/scene/v006-sub_0.bin"
      subOp_waitUntilMsf 0,4,143
      subOp_flip
      
      ; "lip, yoku mieru"
;       subOp_incAndFinalize "out/script/scene/v006-sub_1.bin"
;       subOp_waitUntilMsf 0,5,062
;       subOp_flip
      
      subOp_waitUntilMsf 0,6,570
      subOp_off
      
      ; "cha-chako!"
      subOp_waitUntilMsf 0,8,701
      subOp_incAndFinalize "out/script/scene/v006-sub_3.bin"
      subOp_waitUntilMsf 0,9,101
      subOp_flip
      
      subOp_waitUntilMsf 0,10,974
      subOp_off
      
      ; "imouto yo"
      subOp_waitUntilMsf 0,12,567
      subOp_incAndFinalize "out/script/scene/v006-sub_4.bin"
      subOp_waitUntilMsf 0,12,967
      subOp_flip
      
      subOp_waitUntilMsf 0,14,502
      subOp_off
      
      ; "kaa-san ni da na"
      subOp_incAndFinalize "out/script/scene/v006-sub_5.bin"
      subOp_waitUntilMsf 0,15,143
      subOp_flip
      
      subOp_waitUntilMsf 0,16,305
      subOp_off
      
        subOp_setPalette 1
      
      ; "kawaii!"
      subOp_waitUntilMsf 0,16,889
      subOp_incAndFinalize "out/script/scene/v006-sub_6.bin"
      subOp_waitUntilMsf 0,17,089
      subOp_flip
      
      subOp_waitUntilMsf 0,18,387
      subOp_off
      
        subOp_setPalette 3
      
      ; "atashi ne"
      subOp_waitUntilMsf 0,20,631
      subOp_incAndFinalize "out/script/scene/v006-sub_7.bin"
      subOp_waitUntilMsf 0,21,031
      subOp_flip
      
      subOp_waitUntilMsf 0,23,692
      subOp_off
      
      ; "nani kana"
      subOp_waitUntilMsf 0,24,766
      subOp_incAndFinalize "out/script/scene/v006-sub_8.bin"
      subOp_waitUntilMsf 0,25,166
      subOp_flip
      
      ; "kikasete, chako"
      subOp_incAndFinalize "out/script/scene/v006-sub_9.bin"
      subOp_waitUntilMsf 0,26,024
      subOp_flip
      
      subOp_waitUntilMsf 0,27,467
      subOp_off
      
      ; "sore wa ne"
      subOp_waitUntilMsf 0,27,995
      subOp_incAndFinalize "out/script/scene/v006-sub_10.bin"
      subOp_waitUntilMsf 0,28,195
      subOp_flip
      
      subOp_waitUntilMsf 0,29,304
      subOp_off
      
      ; "'lip' tte iu no"
      subOp_waitUntilMsf 0,31,297
      subOp_incAndFinalize "out/script/scene/v006-sub_12.bin"
      subOp_waitUntilMsf 0,31,697
      subOp_flip
      
      ; "kawatteru namae"
      subOp_incAndFinalize "out/script/scene/v006-sub_13.bin"
      subOp_waitUntilMsf 0,33,881
      subOp_flip
      
      ; "nandaka atama kara"
      subOp_incAndFinalize "out/script/scene/v006-sub_14.bin"
      subOp_waitUntilMsf 0,36,152
      subOp_flip
      
      subOp_waitUntilMsf 0,38,588
      subOp_off
      
        subOp_setPalette 2
      
      ; "kaa-san wa ii"
      subOp_waitUntilMsf 0,39,254
      subOp_incAndFinalize "out/script/scene/v006-sub_15.bin"
      subOp_waitUntilMsf 0,39,654
      subOp_flip
      
      ; "mou mae kara"
      subOp_incAndFinalize "out/script/scene/v006-sub_16.bin"
      subOp_waitUntilMsf 0,41,760
      subOp_flip
      
      subOp_waitUntilMsf 0,44,968
      subOp_off
      
        subOp_setPalette 3
      
      ; "kaa-san mo"
      subOp_incAndFinalize "out/script/scene/v006-sub_17.bin"
      subOp_waitUntilMsf 0,45,600
      subOp_flip
      
      ; "jitsu wa, watashi mo"
      subOp_incAndFinalize "out/script/scene/v006-sub_18.bin"
      subOp_waitUntilMsf 0,47,291
      subOp_flip
      
      subOp_waitUntilMsf 0,49,137
      subOp_off
      
      ; "ne, ii deshou"
      subOp_waitUntilMsf 0,55,143
      subOp_incAndFinalize "out/script/scene/v006-sub_19.bin"
      subOp_waitUntilMsf 0,55,543
      subOp_flip
      
      subOp_waitUntilMsf 0,57,(744-200)
      subOp_off
      
        subOp_setPalette 2
      
      ; "fun, sou da na"
;       subOp_waitUntilMsf 0,58,142
      subOp_waitUntilMsf 0,58,811
      subOp_incAndFinalize "out/script/scene/v006-sub_20.bin"
;       subOp_waitUntilMsf 0,58,342
      subOp_waitUntilMsf 0,59,211
      subOp_flip
      
      subOp_waitUntilMsf 1,0,345
      subOp_off
      
      ; "'teraoka lip' ka"
      subOp_waitUntilMsf 1,1,323
      subOp_incAndFinalize "out/script/scene/v006-sub_21.bin"
      subOp_waitUntilMsf 1,1,723
      subOp_flip
      
      subOp_waitUntilMsf 1,3,(309+100)
      subOp_off
      
      ; done
      subOp_break
      dc.b subs_op_terminator
    
    V006_tileAllocList_main:
      subs_makeTileAllocListRange 0x9800,0xB000
      subs_makeTileAllocListEnd
    
    EVEN
    V006_doSyncUp:
      ; ensure audio has actually started
;       jsr V006_waitForCdAudioStart
      
      ; make up work: do audio sync
      jsr 0x203D8E
      
      ; cd audio has started, so increment sync counter
      addi.w #1,V006_subs_syncCounter
      
      jmp 0x00200040
;     V006_doSyncUp:
;       ; make up work
;       bset #3,0xFFFFFC01.w
;       ; call original audio wait logic
;       jsr 0x002049FA
;       
;       ; cd audio has started, so increment sync counter
;       addi.w #1,V006_subs_syncCounter
;       
;       ; make up work
;       moveq #0xC,d0
;       jmp 0x00204A12

    ; HACK: fucking blastem.
    ; for this cutscene, it will usually, randomly, decide to "just not"
    ; load the entire file.
    ; the last part, including all the new code, simply won't be there,
    ; for no reason. this sometimes happens with other files as well, such
    ; as the opening sequence (causing e.g. the game logo to get corrupted),
    ; but is extremely frequent when trying to run this particular cutscene.
    ; 
    ; blastem's cd drive emulation is pathetic to the point of unusability,
    ; so there's a 99% chance this is completely spurious.
    ; but it's the only emulator with something resembling a real debugging
    ; environment, so i guess we have to do whatever it takes to make it run!
    ; in this case, padding the file to a large enough size that the portion
    ; that it randomly "just doesn't" load won't contain anything important.
    ; this project is bad enough without having to actively fight the emulator
    ; at every step of the process, thanks!
    rept 0x4000
      dc.b 0
    endr
  CLOSE_FREESPACE
