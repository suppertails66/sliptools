
;===============================================================================
; title screen
; 
; NOTE: this is not really a "scene" to us (no subtitles), but it makes the
; most organizational sense to group it with those files
;===============================================================================

  OPEN_FILE F_OP01
  
  include "asm/gen/OP01_cmp.inc"
  
  ;=====
  ; constants
  ;=====
  
  
  
  ;=====
  ; existing variables
  ;=====
  
OP01_decmpBuffer equ 0x203C1A
  
  ;=====
  ; existing routines
  ;=====
  
OP01_addObjToSpriteList equ 0x20114E
OP01_finishSpriteList equ 0x2012E2
  
  ;===============================
  ; set sync flag once cd audio
  ; is started
  ;===============================
  
;   SECTION_OVERWRITE OP01_syncUp1,0x002000C8
;     jmp OP01_doSyncUp
;   ENDS
    
  ;===============================
  ; decompressor
  ;===============================
    
  OPEN_FREESPACE fs_OP01_eof
    MAKE_decmpRuxLz OP01
  CLOSE_FREESPACE
    
  ;===============================
  ; new graphics and maps
  ;===============================
  
  ; TODO
  
;   MAKE_ARRAY OP01_autoFsArray
;   ARRAY_PUSH_STRING OP01_autoFsArray,"fs_OP01_eof"
; ;   ARRAY_PUSH_STRING OP01_autoFsArray,"fs_OP01_eof2"
; 
;   SETVAR iterator_incBin,0
;   while (iterator_incBin<OP01_numCreditsPages)
;     NUM2STR iterator_incBin
;     AUTOFREESPACE_INCBIN OP01_autoFsArray,OP01_creditsGrpPage_{retStr},"out/rsrc/ed_credits{retStr}_grp.bin"
;     INCVAR iterator_incBin
;   endw
; 
;   SETVAR iterator_incBin,0
;   while (iterator_incBin<OP01_numCreditsPages)
;     NUM2STR iterator_incBin
;     AUTOFREESPACE_INCBIN OP01_autoFsArray,OP01_creditsSpriteObj_{retStr},"out/rsrc/ed_credits{retStr}_sprites.bin"
;     INCVAR iterator_incBin
;   endw
    
  ;===============================
  ; macros
  ;===============================
  
; OP01_doExtraGrpLoad macro pageNum,dst
;   SECTION_OVERWRITE OP01_doExtraGrpLoad_\@,\dst\+6
;     jmp OP01_doExtraGrpLoad_sub_\@
;   ENDS
;   
;   OPEN_FREESPACE fs_OP01_eof
;     OP01_doExtraGrpLoad_sub_\@:
; ;       move.l a1,-(a7)
; ;         jsr OP01_loadExtraCreditsPageGrp
; ;       move.l +(a7),a1
; ;       ; make up work
; ;       lea OP01_decmpBuffer,a0
;       
;       ; make up work
;       lea OP01_decmpBuffer,a0
;       jsr \dst\+12
;       move.w #pageNum,d0
;       jmp OP01_loadExtraCreditsPageGrp
;   CLOSE_FREESPACE
;   
;   endm
;   
; OP01_patchSpriteObjAdd macro pageNum,dst
;   SECTION_OVERWRITE OP01_patchSpriteObjAdd_\@,\dst\,18
;     move.w #pageNum,d0
;     jsr OP01_addPageSpriteObj
;     bra.s \dst\+18
;   ENDS
;   endm
;   
; OP01_patchSpriteObjAddWithAddr macro addr,dst
;   SECTION_OVERWRITE OP01_patchSpriteObjAddWithAddr_\@,\dst\
;     lea \addr\,a1
;   ENDS
;   endm
;   
; OP01_patchSlideTime macro dst
;   SECTION_OVERWRITE OP01_patchSlideTime_\@,\dst\,4
;     move.w #OP01_slidePauseTime,-(a7)
;   ENDS
;   endm
    
  ;===============================
  ; title logo sprite states
  ;===============================
  
  ; every single frame of the sparkle animation is its own individually
  ; defined, fully prebaked state including the entire logo plus the
  ; additional sparkle graphics.
  ; ugh. this game is disgusting to look at.
    
  OPEN_FREESPACE fs_OP01_eof
    ; logo by itself, no sparkles
    OP01_titleSparkle_spriteState0:
      incbin "out/rsrc/title_logo_sprites.bin"
      
    OP01_titleSparkle_spriteState1:
      dc.w $0021,$00C2,$0500,$C0EE
      dc.w $005E,$00D4,$0500,$C0EE
      dc.w $00DA,$00BE,$0500,$C0EE
      dc.w $004F,$0093,$0500,$C0EE
      dc.w $0086,$0098,$0500,$C0EE
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState2:
      dc.w $0021,$00C2,$0500,$C0F2
      dc.w $005E,$00D4,$0500,$C0F2
      dc.w $00DA,$00BE,$0500,$C0F2
      dc.w $0077,$009C,$0500,$C0EE
      dc.w $004F,$0093,$0500,$C0F2
      dc.w $0086,$0098,$0500,$C0F2
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState3:
      dc.w $00AB,$00C0,$0500,$C0EE
      dc.w $0021,$00C2,$0500,$C0F6
      dc.w $005E,$00D4,$0500,$C0F6
      dc.w $00DA,$00BE,$0500,$C0F6
      dc.w $0077,$009C,$0500,$C0F2
      dc.w $004F,$0093,$0500,$C0F6
      dc.w $0086,$0098,$0500,$C0F6
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState4:
      dc.w $00AB,$00C0,$0500,$C0F2
      dc.w $0021,$00C2,$0500,$C0F2
      dc.w $005E,$00D4,$0500,$C0F6
      dc.w $00DA,$00BE,$0500,$C0F2
      dc.w $0077,$009C,$0500,$C0F6
      dc.w $004F,$0093,$0500,$C0F2
      dc.w $0086,$0098,$0500,$C0F6
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState5:
      dc.w $00AB,$00C0,$0500,$C0F6
      dc.w $0021,$00C2,$0500,$C0EE
      dc.w $005E,$00D4,$0500,$C0F2
      dc.w $00DA,$00BE,$0500,$C0EE
      dc.w $0077,$009C,$0500,$C0F2
      dc.w $004F,$0093,$0500,$C0EE
      dc.w $0086,$0098,$0500,$C0F2
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState6:
      dc.w $00AB,$00C0,$0500,$C0F2
      dc.w $008A,$00B4,$0500,$C0EE
      dc.w $005E,$00D4,$0500,$C0EE
      dc.w $003B,$00B8,$0500,$C0EE
      dc.w $0077,$009C,$0500,$C0EE
      dc.w $009F,$009C,$0500,$C0EE
      dc.w $0086,$0098,$0500,$C0EE
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState7:
      dc.w $00AB,$00C0,$0500,$C0EE
      dc.w $008A,$00B4,$0500,$C0F2
      dc.w $00CE,$00D8,$0500,$C0EE
      dc.w $003B,$00B8,$0500,$C0F2
      dc.w $004F,$00A3,$0500,$C0EE
      dc.w $009F,$009C,$0500,$C0F2
      dc.w $0062,$00A0,$0500,$C0EE
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState8:
      dc.w $008A,$00B4,$0500,$C0F6
      dc.w $00CE,$00D8,$0500,$C0F2
      dc.w $003B,$00B8,$0500,$C0F6
      dc.w $004F,$00A3,$0500,$C0F2
      dc.w $009F,$009C,$0500,$C0F6
      dc.w $0062,$00A0,$0500,$C0F2
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState9:
      dc.w $008A,$00B4,$0500,$C0F2
      dc.w $00CE,$00D8,$0500,$C0F6
      dc.w $003B,$00B8,$0500,$C0F2
      dc.w $004F,$00A3,$0500,$C0F6
      dc.w $009F,$009C,$0500,$C0F6
      dc.w $0062,$00A0,$0500,$C0F6
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState10:
      dc.w $008A,$00B4,$0500,$C0EE
      dc.w $00CE,$00D8,$0500,$C0F2
      dc.w $003B,$00B8,$0500,$C0F6
      dc.w $004F,$00A3,$0500,$C0F2
      dc.w $009F,$009C,$0500,$C0F2
      dc.w $0062,$00A0,$0500,$C0F6
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState11:
      dc.w $0018,$00D8,$0500,$C0EE
      dc.w $00CE,$00D8,$0500,$C0EE
      dc.w $003B,$00B8,$0500,$C0F2
      dc.w $004F,$00A3,$0500,$C0EE
      dc.w $009F,$009C,$0500,$C0F2
      dc.w $0062,$00A0,$0500,$C0F2
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState12:
      dc.w $0018,$00D8,$0500,$C0F2
      dc.w $0086,$00C4,$0500,$C0EE
      dc.w $003B,$00B8,$0500,$C0EE
      dc.w $008A,$00A6,$0500,$C0EE
      dc.w $009F,$009C,$0500,$C0EE
      dc.w $0062,$00A0,$0500,$C0EE
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState13:
      dc.w $0018,$00D8,$0500,$C0F6
      dc.w $0086,$00C4,$0500,$C0F2
      dc.w $00D6,$00B5,$0500,$C0EE
      dc.w $008A,$00A6,$0500,$C0F2
      dc.w $0054,$009E,$0500,$C0F2
      dc.w $007C,$00A2,$0500,$C0EE
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState14:
      dc.w $0018,$00D8,$0500,$C0F2
      dc.w $0086,$00C4,$0500,$C0F6
      dc.w $00D6,$00B5,$0500,$C0F2
      dc.w $008A,$00A6,$0500,$C0F6
      dc.w $0054,$009E,$0500,$C0F6
      dc.w $007C,$00A2,$0500,$C0F2
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState15:
      dc.w $0018,$00D8,$0500,$C0F6
      dc.w $0086,$00C4,$0500,$C0F2
      dc.w $00D6,$00B5,$0500,$C0F6
      dc.w $008A,$00A6,$0500,$C0F2
      dc.w $0054,$009E,$0500,$C0F6
      dc.w $007C,$00A2,$0500,$C0F6
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState16:
      dc.w $0018,$00D8,$0500,$C0F2
      dc.w $0086,$00C4,$0500,$C0EE
      dc.w $00D6,$00B5,$0500,$C0F2
      dc.w $008A,$00A6,$0500,$C0EE
      dc.w $0054,$009E,$0500,$C0F2
      dc.w $007C,$00A2,$0500,$C0F2
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState17:
      dc.w $0018,$00D8,$0500,$C0EE
      dc.w $0066,$00BC,$0500,$C0EE
      dc.w $00D6,$00B5,$0500,$C0EE
      dc.w $00A8,$00A8,$0500,$C0EE
      dc.w $0054,$009E,$0500,$C0EE
      dc.w $007C,$00A2,$0500,$C0F2
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState18:
      dc.w $0012,$00BA,$0500,$C0EE
      dc.w $0066,$00BC,$0500,$C0F2
      dc.w $00B6,$00D9,$0500,$C0EE
      dc.w $00A8,$00A8,$0500,$C0F2
      dc.w $004A,$00A7,$0500,$C0EE
      dc.w $007C,$00A2,$0500,$C0EE
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState19:
      dc.w $0012,$00BA,$0500,$C0F2
      dc.w $0066,$00BC,$0500,$C0F6
      dc.w $00B6,$00D9,$0500,$C0F2
      dc.w $00A8,$00A8,$0500,$C0F2
      dc.w $004A,$00A7,$0500,$C0F2
      dc.w $0072,$009C,$0500,$C0EE
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState20:
      dc.w $0012,$00BA,$0500,$C0F6
      dc.w $0066,$00BC,$0500,$C0F2
      dc.w $00B6,$00D9,$0500,$C0F6
      dc.w $00A8,$00A8,$0500,$C0F6
      dc.w $004A,$00A7,$0500,$C0F6
      dc.w $0072,$009C,$0500,$C0F2
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState21:
      dc.w $0012,$00BA,$0500,$C0F2
      dc.w $0066,$00BC,$0500,$C0EE
      dc.w $00B6,$00D9,$0500,$C0F2
      dc.w $00A8,$00A8,$0500,$C0F6
      dc.w $004A,$00A7,$0500,$C0F6
      dc.w $0072,$009C,$0500,$C0F6
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState22:
      dc.w $0012,$00BA,$0500,$C0EE
      dc.w $0047,$00CC,$0500,$C0EE
      dc.w $00B6,$00D9,$0500,$C0EE
      dc.w $00A8,$00A8,$0500,$C0F2
      dc.w $004A,$00A7,$0500,$C0F2
      dc.w $0072,$009C,$0500,$C0F2
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState23:
      dc.w $0078,$00D4,$0500,$C0EE
      dc.w $0047,$00CC,$0500,$C0F2
      dc.w $00CA,$00B6,$0500,$C0EE
      dc.w $00A8,$00A8,$0500,$C0EE
      dc.w $004A,$00A7,$0500,$C0EE
      dc.w $0072,$009C,$0500,$C0EE
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState24:
      dc.w $0078,$00D4,$0500,$C0F2
      dc.w $0047,$00CC,$0500,$C0F6
      dc.w $00CA,$00B6,$0500,$C0F2
      dc.w $00A8,$00A8,$0500,$C0EE
      dc.w $004A,$00A7,$0500,$C0EE
      dc.w $0072,$009C,$0500,$C0EE
      incbin "out/rsrc/title_logo_sprites.bin"

    OP01_titleSparkle_spriteState25:
      dc.w $0078,$00D4,$0500,$C0EE
      dc.w $0047,$00CC,$0500,$C0F2
      dc.w $00CA,$00B6,$0500,$C0EE
      dc.w $00A8,$00A8,$0500,$C0EE
      dc.w $004A,$00A7,$0500,$C0EE
      dc.w $0072,$009C,$0500,$C0EE
      incbin "out/rsrc/title_logo_sprites.bin"
    
    OP01_pressStart_1:
      incbin "out/rsrc/title_pressstart_1_sprites.bin"
      
    OP01_pressStart_2:
      incbin "out/rsrc/title_pressstart_2_sprites.bin"
  CLOSE_FREESPACE
    
  ;===============================
  ; patch sparkle animation
  ;===============================
  
  ; we've defined all those sparkle states, so now we have to patch over
  ; all references to them.
  ; simple!
  
  SETVAR iterator_num,0
  while (iterator_num<26)
    NUM2STR iterator_num
    
    SECTION_OVERWRITE OP01_sparklePatch_{retStr},(0x00200802+(iterator_num*12))
      lea OP01_titleSparkle_spriteState{retStr},a1
    ENDS
    
    INCVAR iterator_num
  endw
  
  ; other references to logo alone
  
  SECTION_OVERWRITE OP01_sparklePatch_final1,0x0020094C
    lea OP01_titleSparkle_spriteState0,a1
  ENDS
  
  SECTION_OVERWRITE OP01_sparklePatch_final2,0x0020097E
    lea OP01_titleSparkle_spriteState0,a1
  ENDS
  
  SECTION_OVERWRITE OP01_sparklePatch_final3,0x002009DC
    lea OP01_titleSparkle_spriteState0,a1
  ENDS
  
  SECTION_OVERWRITE OP01_sparklePatch_final4,0x00200B38
    lea OP01_titleSparkle_spriteState0,a1
  ENDS
  
  SECTION_OVERWRITE OP01_sparklePatch_final5,0x00200B6C
    lea OP01_titleSparkle_spriteState0,a1
  ENDS
  
  SECTION_OVERWRITE OP01_sparklePatch_final6,0x0020074E
    lea OP01_titleSparkle_spriteState0,a1
  ENDS
    
  ;===============================
  ; patch "press start" sprites
  ;===============================
  
  SECTION_OVERWRITE OP01_pressStartPatch_1,0x00200992
    lea OP01_pressStart_1,a1
  ENDS
  
  SECTION_OVERWRITE OP01_pressStartPatch_2,0x002009F0
    lea OP01_pressStart_2,a1
  ENDS
    
  ;===============================
  ; load new graphics
  ;===============================
  
  SECTION_OVERWRITE OP01_loadGrpPart2_1,0x00200DEE
    jmp OP01_loadGrpPart2_2
  ENDS
  
  OPEN_FREESPACE fs_OP01_eof
    OP01_loadGrpPart2_2:
      ; make up work: load normal graphics
      lea 0x22C74E,a1
      jsr 0x00200DF4
      
      ; load new title logo graphics
      
      lea OP01_titleLogoGrp,a0
      lea OP01_decmpBuffer,a1
      jsr OP01_decmpRuxLz
      
      START_VRAM_WRITE 0x9000,a6
      move.w #(OP01_title_logo_grp_decmpSize/4)-1,d0
      lea OP01_decmpBuffer,a0
      @logoLoadLoop:
        move.l (a0)+,(a6)
        dbf d0,@logoLoadLoop
      
      rts
      
    OP01_titleLogoGrp:
      incbin "out/rsrc/title_logo_grp.bin"
      
  CLOSE_FREESPACE
    
  ;===============================
  ; 
  ;===============================
    
;   OPEN_FREESPACE fs_OP01_eof
;     OP01_creditsGrpPageTable:
;       SETVAR iterator_num,0
;       while (iterator_num<OP01_numCreditsPages)
;         NUM2STR iterator_num
;         
;         dc.l OP01_creditsGrpPage_{retStr}
;         dc.w OP01_ed_credits{retStr}_grp_decmpSize
;         dc.w 0x0000
;         
;         INCVAR iterator_num
;       endw
;     
;     OP01_creditsSpriteObjTable:
;       SETVAR iterator_num,0
;       while (iterator_num<OP01_numCreditsPages)
;         NUM2STR iterator_num
;         
;         dc.l OP01_creditsSpriteObj_{retStr}
;         dc.w OP01_ed_credits{retStr}_sprites_size
;         dc.w 0x0000
;         
;         INCVAR iterator_num
;       endw
;     
;     OP01_addPageSpriteObj:
; ;       move.w OP01_creditsPageNum,d0
;       lsl.w #3,d0
;       lea OP01_creditsSpriteObjTable,a2
;       movea.l (a2,d0.w),a1
;       
;       moveq #0,d0
;       moveq #0,d1
;       jmp OP01_addObjToSpriteList
;     
;     OP01_loadExtraCreditsPageGrp:
; ;       addq.w #1,OP01_creditsPageNum
;       lea OP01_creditsGrpPageTable,a2
; ;       move.w OP01_creditsPageNum,d0
;       lsl.w #3,d0
;       
;       movea.l (a2,d0.w),a0
;       move.w 4(a2,d0.w),d0
;       
;       lea OP01_decmpBuffer,a1
;       jsr OP01_decmpRuxLz
;       
;       START_VRAM_WRITE OP01_grpPageVramLoadAddr,a6
;     ; d0 = size in bytes
;     OP01_doVramLoadFromDecmpBuf:
;       lea OP01_decmpBuffer,a0
;       lsr.w #2,d0
;       subq.w #1,d0
;       @loop:
;         move.l (a0)+,(a6)
;         dbf d0,@loop
;       rts
;   CLOSE_FREESPACE

;   OPEN_FREESPACE fs_OP01_eof
;     ; HACK
;     rept 0x2000
;       dc.b 0
;     endr
;   CLOSE_FREESPACE
