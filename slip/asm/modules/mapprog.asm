;===============================================================================
; map programs
;===============================================================================

;=============================================================
; various setup
;=============================================================

; HACK: these are the same in all map files, so i'm saving myself the trouble
; of defining them all separately
map_endFrameStd equ 0xFFFF4ACE
map_addObjToSpriteTable_alt equ 0xFFFF54BA
map_waitForButtonPress equ 0xFFFF90BE
map_getUserMenuSelection equ 0xFFFF9B40
map_addObjToSpriteTable equ 0xFFFFAF76
map_clearPrintBuf equ 0xFFFFB042
  
  OPEN_FREESPACE fs_BIOS_eof
    cappedWalkSpeed:
      dc.w 0x0000
    ; needed so we can restore player's true walk speed correctly
    savedWalkSpeed:
      dc.w 0x0000
    ; these must go in permanent memory, as the game will sometimes temporarily
    ; load other files to word memory as part of a script, then reload the
    ; original file to continue running code from it.
    ; these values must persist across such transitions.
    runningContactScript:
      dc.w 0x0000
    runningTalkScript:
      dc.w 0x0000
    runningLookScript:
      dc.w 0x0000
  CLOSE_FREESPACE

    ;================================================
    ; handle faster movement speeds than original
    ;================================================

  ; seems to work fine.
  ; this does slightly exacerbate an issue present in the original game where
  ; lip can clip slightly into walls if speed is more than 1; changing direction
  ; to move along the wall will then cause a slight hiccup as she's first ejected
  ; by the redirection algorithm before moving in the target direction.
  ; but good enough for me.
MAKE_NEWMOVEALGO macro dirName
    SECTION_OVERWRITE {targetFileId}_new\dirName\MoveValidation1,{targetFileId}_moveLip\dirName\Snippet_injectionPoint
      jmp {targetFileId}_doNew\dirName\MoveValidation
    ENDS
    
    OPEN_FREESPACE fs_{targetFileId}_fontBlock
      {targetFileId}_doNew\dirName\MoveValidation:
        if DEBUG_FAST_WALK
          move.w #3,playerWalkSpeed.w
        endif
        
        ; set the capped walk speed used for movement redirection.
        ; redirection speed of 3+ causes bugs, so cap at 2.
        move.w playerWalkSpeed.w,d7
        cmpi.w #2,d7
        ble.s @notFast
          moveq #2,d7
        @notFast:
        move.w d7,cappedWalkSpeed.l
        
        ; WARNING: the call below will never return if lip touches a map warp,
        ; so make sure anything that happens afterward isn't critical
        
        ; make up work
        jsr {targetFileId}_move\dirName\ValidationFunc
        bne.s @nobranch
          jsr {targetFileId}_move\dirName\Branch1Target
          bra.s @branchDone
        @nobranch:
          jsr {targetFileId}_moveLip\dirName\Snippet_callPoint
        @branchDone:
        rts
    CLOSE_FREESPACE
  endm
  
DO_CAPPED_SPEED_OVERWRITE macro addr,op,dst
  SECTION_OVERWRITE cappedSpeedOverwrite_\@,\addr
    \op cappedWalkSpeed(pc),dst
  ENDS
  endm
  
  
  
MAKE_CITYMAP_INDEX_ENTRY macro mapNum,addr
  dc.w mapNum
  dc.w \addr\-{targetFileId}_cityMapIndex
  endm
  
MAKE_CITYMAP_INDEX_END_ENTRY macro
  dc.w 0xFFFF
  endm

cityMapGridW equ 7
cityMapGridH equ 7
cityMapGridSquarePixelW equ 9
cityMapGridSquarePixelH equ 9
cityMapGridBasePixelX equ 256-4
cityMapGridBasePixelY equ 167-1

cityMap_iconsLoadIndex equ 0x07F2
cityMap_cursorIcon_spritePatIndex equ 0x07F6

MAKE_CITYMAP_CAM_ENTRY macro mapX,mapY,camXMin,camYMin,camXMax,camYMax
  ASSERT (mapX<cityMapGridW)
  ASSERT (mapY<cityMapGridH)
  
  dc.w \mapX\+(\mapY\ * cityMapGridW)
  dc.w \camXMin\
  dc.w \camYMin\
  dc.w \camXMax\
  dc.w \camYMax\
  endm

MAKE_CITYMAP_CAM_ENTRIES_STD_SQUARE macro stdsq_mapX,stdsq_mapY
  MAKE_CITYMAP_CAM_ENTRY (\stdsq_mapX\+0),(\stdsq_mapY\+0),0x0,0x0,0x400,0x400
  MAKE_CITYMAP_CAM_ENTRY (\stdsq_mapX\+1),(\stdsq_mapY\+0),0x400,0x0,0x7FFF,0x400
  MAKE_CITYMAP_CAM_ENTRY (\stdsq_mapX\+0),(\stdsq_mapY\+1),0x0,0x400,0x400,0x7FFF
  MAKE_CITYMAP_CAM_ENTRY (\stdsq_mapX\+1),(\stdsq_mapY\+1),0x400,0x400,0x7FFF,0x7FFF
  endm

MAKE_CITYMAP_CAM_END_ENTRY macro
  dc.w 0xFFFF
  endm
  
IMPORT_MAP_LOCATION_STRING macro importName
  {targetFileId}_mapLocationNameString_\importName\:
    incbin "out/script/new_citymap/new_citymap_arealabel_\importName\.bin"
  endm
  
MAKE_MAP_LOCATION_NAME_LIST_ENTRY macro xPos,yPos,importName
  dc.w (\yPos\ * cityMapGridW) + \xPos\
  dc.l {targetFileId}_mapLocationNameString_\importName\
  endm
  
MAKE_MAP_LOCATION_NAME_LIST_END macro
  dc.w 0xFFFF
  endm
  
DO_CITYMAP_GRID_GEN_LOOP_INNER macro
  SETVAR cityMapGridGenCounter_x,0
  rept cityMapGridW
    dc.w cityMapGridBasePixelX + (cityMapGridGenCounter_x * cityMapGridSquarePixelW)
    dc.w cityMapGridBasePixelY + (cityMapGridGenCounter_y * cityMapGridSquarePixelH)
    INCVAR cityMapGridGenCounter_x
  endr
  endm
; you know, i wonder if embedded loops didn't work in the original assembler,
; or if this is something i broke while adding my "improvements".
; i can imagine which is more likely.
DO_CITYMAP_GRID_GEN_LOOP_OUTER macro
  SETVAR cityMapGridGenCounter_y,0
  rept cityMapGridH
    DO_CITYMAP_GRID_GEN_LOOP_INNER
    INCVAR cityMapGridGenCounter_y
  endr
  endm
  
; eventNotificationIcon_baseXOffset equ 0
; eventNotificationIcon_baseYOffset equ 36

; eventNotificationIcon_baseXOffset equ 1
; eventNotificationIcon_baseYOffset equ -24
; eventNotificationIcon_bounceFactor equ 8
; eventNotificationIcon_multiIconXOffset equ 10

eventNotificationIcon_baseXOffset equ 1
eventNotificationIcon_baseYOffset equ -24
eventNotificationIcon_bounceFactor equ 6
eventNotificationIcon_multiIconXOffset equ 8

;=============================================================
; actual modifications
;=============================================================
  
  GET_ARRAY_SIZE mapProgFilesArray
arraySize = retInt
file_arrayIterator = 0
  while (file_arrayIterator<arraySize)
    GET_ARRAY_ELEM_STRING mapProgFilesArray,\#file_arrayIterator
;     PRINT "{retString}"
targetFileId equs "{retString}"
targetFileRefStr equs "F_{targetFileId}"

    PRINT "Assembling map file: {targetFileId}"

    OPEN_FILE {targetFileRefStr}

    ;================================================
    ; new stat window
    ;================================================
      
    OPEN_FREESPACE fs_{targetFileId}_fontBlock
      {targetFileId}_newStatWin_grp:
        incbin "out/grp/ingame_statwin.bin"
      {targetFileId}_newStatWin_grp_end:
    CLOSE_FREESPACE
    
    ;=====
    ; load new graphics
    ;=====
    
    ; src
    SECTION_OVERWRITE {targetFileId}_newStatWin_loadGrp1,0xFFFFA564
;       lea 0x237D50,a0
      lea {targetFileId}_newStatWin_grp,a0
    ENDS
    
    ; size
    SECTION_OVERWRITE {targetFileId}_newStatWin_loadGrp2,0xFFFFA570
      move.w #(({targetFileId}_newStatWin_grp_end-{targetFileId}_newStatWin_grp)/4)-1,d0
    ENDS
    
    ;=====
    ; window background map
    ;=====
    
    SECTION_OVERWRITE {targetFileId}_newStatWin_map1,0xFFFFA768,0x190
      {targetFileId}_newStatWin_map:
        incbin "out/maps/ingame_statwin.bin"
      {targetFileId}_newStatWin_map_end:
    ENDS
    
    ;=====
    ; don't draw now-unneeded window interior map
    ;=====
    
    SECTION_OVERWRITE {targetFileId}_newStatWin_skipInterior1,0xFFFFA596
      bra.s 0xFFFFA5B4
    ENDS
    
    ;=====
    ; episode num position
    ;=====
    
    SECTION_OVERWRITE {targetFileId}_newStatWin_epNumPos1,0xFFFFA5BA
      lea 0xFFFFD226+(2*2).w,a0
    ENDS
    
    ;=====
    ; hp position
    ;=====
    
    SECTION_OVERWRITE {targetFileId}_newStatWin_hpNumPos1,0xFFFFA5C6
      lea 0xFFFFD320+(0*2).w,a0
    ENDS
    
    ;=====
    ; mp position
    ;=====
    
    SECTION_OVERWRITE {targetFileId}_newStatWin_mpNumPos1,0xFFFFA5D2
      lea 0xFFFFD420+(0*2).w,a0
    ENDS
    
    ;=====
    ; magic lv pos
    ;=====
    
    SECTION_OVERWRITE {targetFileId}_newStatWin_magLvPos1,0xFFFFA5DA
      lea 0xFFFFD524+(0*2).w,a0
    ENDS
    
    ;=====
    ; happiness pos
    ;=====
    
    SECTION_OVERWRITE {targetFileId}_newStatWin_hapPos1,0xFFFFA5E6
      lea 0xFFFFD330+(1*2).w,a0
    ENDS
    
    ;=====
    ; anger pos
    ;=====
    
    SECTION_OVERWRITE {targetFileId}_newStatWin_angPos1,0xFFFFA5F2
      lea 0xFFFFD430+(1*2).w,a0
    ENDS
    
    ;=====
    ; sadness pos
    ;=====
    
    SECTION_OVERWRITE {targetFileId}_newStatWin_sadPos1,0xFFFFA5FE
      lea 0xFFFFD530+(1*2).w,a0
    ENDS
    
    ;=====
    ; time of day pos
    ;=====
    
    SECTION_OVERWRITE {targetFileId}_newStatWin_timePos1,0xFFFFA606
      lea 0xFFFFD22E+(0*2).w,a0
    ENDS
    
    ;=====
    ; time of day src
    ;=====
      
    OPEN_FREESPACE fs_{targetFileId}_fontBlock
      {targetFileId}_statWin_timeMap_morning:
        incbin "out/maps/ingame_statwin_time_morning.bin"
      {targetFileId}_statWin_timeMap_midday:
        incbin "out/maps/ingame_statwin_time_midday.bin"
      {targetFileId}_statWin_timeMap_evening:
        incbin "out/maps/ingame_statwin_time_evening.bin"
      {targetFileId}_statWin_timeMap_night:
        incbin "out/maps/ingame_statwin_time_night.bin"
    CLOSE_FREESPACE
    
    SECTION_OVERWRITE {targetFileId}_newStatWin_timeDraw1,0xFFFFA740,(0x00FFA768-0x00FFA740)
      move.w 0xFFFFF820.w,d0
      lsl.w #2,d0
      movea.l {targetFileId}_statWin_timeTable(pc,d0.w),a1
      jmp {targetFileId}_newStatWin_timeDraw2
      
      {targetFileId}_statWin_timeTable:
        dc.l {targetFileId}_statWin_timeMap_morning
        dc.l {targetFileId}_statWin_timeMap_midday
        dc.l {targetFileId}_statWin_timeMap_evening
        dc.l {targetFileId}_statWin_timeMap_night
    ENDS
      
    OPEN_FREESPACE fs_{targetFileId}_fontBlock
      {targetFileId}_newStatWin_timeDraw2:
        move.w #6-1,d1
        
        @loop:
          move.w 12(a1),d0
          move.w d0,0x80(a0)
          move.w (a1)+,d0
          move.w d0,(a0)+
          
          dbf d1,@loop
        
        if DEBUG_SHOW_MAP_NUM
          jsr {targetFileId}_getCurrentMapFileId
          lea 0xFFFFD22E+4,a0
          jsr 0xFFA6C0
        endif
        
        rts
    CLOSE_FREESPACE

    ;===============================
    ; less glitchy portrait
    ; transitions
    ;===============================
    
    SECTION_OVERWRITE {targetFileId}_improvedPortraitTransition1,0xFFFFA17C
      jsr {targetFileId}_improvedPortraitTransition2
    ENDS
      
    OPEN_FREESPACE fs_{targetFileId}_fontBlock
      {targetFileId}_improvedPortraitTransition2:
        ; i can't stand seeing the portrait graphics get garbled every time
        ; they're switched out, so clear the damn tilemap before sending
        ; the graphics to make this as clean as we can within the game's
        ; existing framework
        move.w {targetFileId}_upcomingPortraitId,d0
        cmp.w {targetFileId}_lastLoadedPortraitId,d0
        beq.s @noClear
        PUSHREGS a0
          move.w d0,{targetFileId}_lastLoadedPortraitId
          
          ; blank tile containing background color
          ;        pri    pal 2  flip   pat
          move.l #(0x8000|0x4000|0x0000|0x0783)|((0x8000|0x4000|0x0000|0x0783)<<16),d0
          lea 0xFFFFD23E.w,a1
          moveq #7,d6
          @clearLoopOuter:
            moveq #3,d7
            @clearLoopInner:
              move.l d0,(a1)+
              dbf d7,@clearLoopInner
            adda.w #0x70,a1
            dbf d6,@clearLoopOuter
          
          ; also clear the graphics area used for portrait sprite overlays,
          ; so that any that happen to be on screen aren't visible during
          ; the transition
          START_VRAM_WRITE (0x7E00+(64*vdp_patternSize)),a6
          move.w #((64*vdp_patternSize)/4)-1,d7
          moveq #0,d0
          @grpClearLoop:
            move.l d0,(a6)
            dbf d7,@grpClearLoop
          
          bset #vsyncActionFlags_bit_sendWindow,vsyncActionFlags.w
          bset #vsyncReadyFlags_bit_triggerVdpSend,vsyncReadyFlags.w
          BIOS_WAIT_FRAME
        POPREGS
        @noClear:
        
        ; make up work
        move.l #0x7E000001,(a5)
        rts
        
    CLOSE_FREESPACE

    ;===============================
    ; replace portrait 0 (logo)
    ; grp with translated version
    ;===============================
    
    SECTION_OVERWRITE {targetFileId}_loadSecondaryPortraitGrp_logo1,0xFFFFA146
      jmp {targetFileId}_loadSecondaryPortraitGrp_logo2
    ENDS
      
    OPEN_FREESPACE fs_{targetFileId}_fontBlock
      {targetFileId}_loadSecondaryPortraitGrp_logo2:
        ; i can't stand seeing the portrait graphics get garbled every time
        ; they're switched out, so clear the damn tilemap before sending
        ; the graphics to make this as clean as we can within the game's
        ; existing framework
;         cmp.w {targetFileId}_lastLoadedPortraitId,d0
;         beq.s @noClear
;         PUSHREGS d0
;           move.w d0,{targetFileId}_lastLoadedPortraitId
;           
;           ; blank tile containing background color
;           ;        pri    pal 2  flip   pat
;           move.l #(0x8000|0x4000|0x0000|0x0783)|((0x8000|0x4000|0x0000|0x0783)<<16),d0
;           lea 0xFFFFD23E.w,a1
;           moveq #7,d6
;           @clearLoopOuter:
;             moveq #3,d7
;             @clearLoopInner:
;               move.l d0,(a1)+
;               dbf d7,@clearLoopInner
;             adda.w #0x70,a1
;             dbf d6,@clearLoopOuter
;           
;           ; also clear the graphics area used for portrait sprite overlays,
;           ; so that any that happen to be on screen aren't visible during
;           ; the transition
;           START_VRAM_WRITE (0x7E00+(64*vdp_patternSize)),a6
;           move.w #((64*vdp_patternSize)/4)-1,d7
;           moveq #0,d0
;           @grpClearLoop:
;             move.l d0,(a6)
;             dbf d7,@grpClearLoop
;           
;           bset #vsyncActionFlags_bit_sendWindow,vsyncActionFlags.w
;           bset #vsyncReadyFlags_bit_triggerVdpSend,vsyncReadyFlags.w
;           BIOS_WAIT_FRAME
;         POPREGS
;         @noClear:
        
        move.w d0,{targetFileId}_upcomingPortraitId
        
        cmpi.w #0,d0
        beq.s @loadLogoGrp
        
        if CITYMAP_ON
          cmpi.w #cityMapPortraitId,d0
          beq.s @loadCityMapGrp
        endif
        
        @default:
          ; make up work
          lea {targetFileId}_loadSecondaryPortraitGrp_indexPtr,a0
          jmp 0xFFFFA14C
        
        if CITYMAP_ON
          @loadCityMapGrp:
            lea {targetFileId}_cityMapGrp,a0
            jmp 0xFFFFA17C
        endif
        
        @loadLogoGrp:
        lea {targetFileId}_logoPortraitGrp,a0
        jmp 0xFFFFA17C
        
      {targetFileId}_lastLoadedPortraitId:
        dc.w 0x1234
      {targetFileId}_upcomingPortraitId:
        dc.w 0x0000
        
      ; TODO: could compress this, but i'm pretty sure we have more space
      ; than we'll ever need and that would be pointless
      INCBIN_WITH_LABELS "out/grp/ingame_logo.bin",{targetFileId}_logoPortraitGrp
      if CITYMAP_ON
        INCBIN_WITH_LABELS "out/grp/citymap_bg.bin",{targetFileId}_cityMapGrp
      endif
    CLOSE_FREESPACE

    ;===============================
    ; replace portrait 0 (logo)
    ; map with translated version
    ;===============================
    
    SECTION_OVERWRITE {targetFileId}_loadSecondaryPortraitTilemap_logo1,0xFFFFA196
      jmp {targetFileId}_loadSecondaryPortraitTilemap_logo2
    ENDS
      
    OPEN_FREESPACE fs_{targetFileId}_fontBlock
      {targetFileId}_loadSecondaryPortraitTilemap_logo2:
        cmpi.w #0,d0
        beq.s @loadLogoGrp
        
        if CITYMAP_ON
          cmpi.w #cityMapPortraitId,d0
          beq.s @loadCityMapGrp
        endif
        
        @default:
          ; make up work
          lea {targetFileId}_loadSecondaryPortraitTilemap_indexPtr,a0
          jmp 0xFFFFA19C
        
        if CITYMAP_ON
          @loadCityMapGrp:
            lea {targetFileId}_cityMapTilemap,a0
            jmp 0xFFFFA1B6
        endif
        
        @loadLogoGrp:
        lea {targetFileId}_logoPortraitTilemap,a0
        jmp 0xFFFFA1B6
        
      ; TODO: could compress this, but i'm pretty sure we have more space
      ; than we'll ever need and that would be pointless
      INCBIN_WITH_LABELS "out/maps/ingame_logo.bin",{targetFileId}_logoPortraitTilemap
      INCBIN_WITH_LABELS "out/maps/citymap_bg.bin",{targetFileId}_cityMapTilemap
    CLOSE_FREESPACE

    ;===============================
    ; replace item icon grp
    ;===============================
    
    SECTION_OVERWRITE {targetFileId}_itemIconGrp1,0xFFFF92BE
      jmp {targetFileId}_itemIconGrp2
    ENDS
      
    OPEN_FREESPACE fs_{targetFileId}_fontBlock
      {targetFileId}_itemIconGrp2:
        ; copy new item grp over original
        lea {targetFileId}_itemIconGrp,a0
        lea 0x204000+(0x31*vdp_patternSize),a1
        
        move.w #(({targetFileId}_itemIconGrp_end-{targetFileId}_itemIconGrp)/4)-1,d0
        @loop:
          move.l (a0)+,(a1)+
          dbf d0,@loop
        
        ; make up work
        lea 0x204000,a0
        jmp 0xFFFF92C4
      
      ; TODO: could be compressed, could cut this into smaller segments to
      ; avoid wastefully storing graphics we aren't even editing, but almost
      ; certainly don't need to do either
      INCBIN_WITH_LABELS "out/rsrc/ingame_item_grp.bin",{targetFileId}_itemIconGrp
    CLOSE_FREESPACE

    ;===============================
    ; non-buggy faster movement
    ;===============================
    
;     OPEN_FREESPACE fs_BIOS_eof
;     OPEN_FREESPACE fs_{targetFileId}_fontBlock
;       {targetFileId}_cappedWalkSpeed:
;         dc.w $0000
;     CLOSE_FREESPACE
    
    MAKE_NEWMOVEALGO Up
    MAKE_NEWMOVEALGO Down
    MAKE_NEWMOVEALGO Left
    MAKE_NEWMOVEALGO Right
    
    ; HACK: pretty sure these are at the same offsets in every file,
    ; so skip the tedium of doing a bunch of searches
    
    DO_CAPPED_SPEED_OVERWRITE 0xFFFF4D1C,move.w,d1
    DO_CAPPED_SPEED_OVERWRITE 0xFFFF4D2A,add.w,d0
    DO_CAPPED_SPEED_OVERWRITE 0xFFFF4D40,move.w,d1
    DO_CAPPED_SPEED_OVERWRITE 0xFFFF4D52,sub.w,d0
    
    DO_CAPPED_SPEED_OVERWRITE 0xFFFF4DBE,move.w,d1
    DO_CAPPED_SPEED_OVERWRITE 0xFFFF4DD0,add.w,d0
    DO_CAPPED_SPEED_OVERWRITE 0xFFFF4DE6,move.w,d1
    DO_CAPPED_SPEED_OVERWRITE 0xFFFF4DF8,sub.w,d0
    
    DO_CAPPED_SPEED_OVERWRITE 0xFFFF4E58,move.w,d1
    DO_CAPPED_SPEED_OVERWRITE 0xFFFF4E6A,add.w,d0
    DO_CAPPED_SPEED_OVERWRITE 0xFFFF4E80,move.w,d1
    DO_CAPPED_SPEED_OVERWRITE 0xFFFF4E92,sub.w,d0
    
    DO_CAPPED_SPEED_OVERWRITE 0xFFFF4EEA,move.w,d1
    DO_CAPPED_SPEED_OVERWRITE 0xFFFF4EFC,add.w,d0
    DO_CAPPED_SPEED_OVERWRITE 0xFFFF4F12,move.w,d1
    DO_CAPPED_SPEED_OVERWRITE 0xFFFF4F26,sub.w,d0

    ;================================================
    ; quick fade transitions
    ;================================================
    
    if QUICK_FADES_ON
      SECTION_OVERWRITE {targetFileId}_quickFade1,0xFFFF42B0
        ; can go as low as 0 (1 frame per state), but this is probably
        ; the best compromise between speed and style
;         moveq #4,d5
        moveq #1,d5
      ENDS
      
      SECTION_OVERWRITE {targetFileId}_quickFade2,0xFFFF430A
;         moveq #4,d5
        moveq #1,d5
      ENDS
    endif

    ;================================================
    ; additional menu options
    ;================================================
    
    ;===============================
    ; add text speed option to
    ; options menu
    ;===============================
    
    ;=====
    ; number of options
    ;=====
    
    SECTION_OVERWRITE {targetFileId}_expandedOptionsMenu1,0xFFFF976A
;       move.w #0xB8,0xFFFFF58E.w
      ; this is the actual calculation for the number of selectable options.
      ; don't ask me!
;       move.w #(((3 - 1) << 4) + 0x98),0xFFFFF58E.w
      move.w #(((4 - 1) << 4) + 0x98),0xFFFFF58E.w
    ENDS
    
    ;=====
    ; print additional string
    ;=====
    
    SECTION_OVERWRITE {targetFileId}_printExtraOptionsMenuItem1,0xFFFF978C
      jmp {targetFileId}_printExtraOptionsMenuItem2
    ENDS
      
    OPEN_FREESPACE fs_{targetFileId}_fontBlock
      {targetFileId}_printExtraOptionsMenuItem2:
        ; make up work
        lea 0x00FFB985,a0
        jsr {targetFileId}_printSystemString_map
        
        ; print additional string
        moveq #4,d0
        moveq #12,d1
        lea {targetFileId}_textSpeedString,a0
        jsr {targetFileId}_printSystemString_map
        
        jmp 0xFFFF9794
      
      {targetFileId}_textSpeedString:
        incbin "out/script/new_options/new_options_textspeed_name.bin"
      EVEN
    CLOSE_FREESPACE
    
    ;=====
    ; use new table for options
    ;=====
    
    SECTION_OVERWRITE {targetFileId}_expandedOptionsMenu2,0xFFFF979A
      jmp {targetFileId}_useNewOptionsMenu
    ENDS
      
    OPEN_FREESPACE fs_{targetFileId}_fontBlock
      {targetFileId}_useNewOptionsMenu:
        lea {targetFileId}_newOptionsJumpTable(pc),a0
        asl.w #2,d0
        ; make up work
        jmp 0xFFFF97A0
      
      {targetFileId}_newOptionsJumpTable:
        ; existing options
        dc.l 0x00FF9800
        dc.l 0x00FF9916
        dc.l 0x00FF97B2
;         dc.l 0x00FF97B0
        dc.l {targetFileId}_doTextSpeedMenu
    CLOSE_FREESPACE
    
    ;=====
    ; text speed menu
    ;=====
      
    OPEN_FREESPACE fs_{targetFileId}_fontBlock
      {targetFileId}_doTextSpeedMenu:
        jsr map_clearPrintBuf
        
        move.w #4,d0
        move.w #0,d1
        lea {targetFileId}_textSpeedSettingString0(pc),a0
        jsr {targetFileId}_printSystemString_map
        
        move.w #4,d0
        move.w #4,d1
        lea {targetFileId}_textSpeedSettingString1(pc),a0
        jsr {targetFileId}_printSystemString_map
        
        move.w #4,d0
        move.w #8,d1
        lea {targetFileId}_textSpeedSettingString2(pc),a0
        jsr {targetFileId}_printSystemString_map
        
        move.w #4,d0
        move.w #12,d1
        lea {targetFileId}_textSpeedSettingString3(pc),a0
        jsr {targetFileId}_printSystemString_map
        
        move.w #0x0,0xFFFFF590.w
        move.w #0x58,0xFFFFF588.w
        move.w #0x98,0xFFFFF58A.w
        move.w #0x98,0xFFFFF58C.w
        ; number of options
        move.w #(((4 - 1) << 4) + 0x98),0xFFFFF58E.w
        
        jsr map_getUserMenuSelection
        bmi.s @done
          lea {targetFileId}_textSpeedMappingTable(pc),a0
          asl.w #1,d0
          move.w (a0,d0.w),textSpeed
        @done:
        jmp {targetFileId}_closeMsgWindow
      
      {targetFileId}_textSpeedMappingTable:
        dc.w 0,1,2,3
        
      {targetFileId}_textSpeedSettingString0:
        incbin "out/script/new_options/new_options_textspeed_slow.bin"
      {targetFileId}_textSpeedSettingString1:
        incbin "out/script/new_options/new_options_textspeed_normal.bin"
      {targetFileId}_textSpeedSettingString2:
        incbin "out/script/new_options/new_options_textspeed_fast.bin"
      {targetFileId}_textSpeedSettingString3:
        incbin "out/script/new_options/new_options_textspeed_instant.bin"
      EVEN
    CLOSE_FREESPACE
    
    ;===============================
    ; new walk speed setting
    ;===============================
    
    ;=====
    ; number of options
    ;=====
    
    SECTION_OVERWRITE {targetFileId}_expandedWalkMenu1,0xFFFF97DA
;       move.w #0xA8,0xFFFFF58E.w
      ; number of options
;       move.w #(((2 - 1) << 4) + 0x98),0xFFFFF58E.w
      move.w #(((3 - 1) << 4) + 0x98),0xFFFFF58E.w
    ENDS
    
    ;=====
    ; use new mapping table
    ;=====
    
    SECTION_OVERWRITE {targetFileId}_useExpandedWalkMenu1,0xFFFF97E6
      jmp {targetFileId}_useExpandedWalkMenu2
    ENDS
      
    OPEN_FREESPACE fs_{targetFileId}_fontBlock
      {targetFileId}_useExpandedWalkMenu2:
        lea {targetFileId}_newWalkMenuTable(pc),a0
        asl.w #1,d0
        
        ; make up work
        jmp 0xFFFF97EC
      
      {targetFileId}_newWalkMenuTable:
        ; slow
        dc.w 0x0001
        ; normal
        dc.w 0x0002
        ; fast
        dc.w 0x0003
    CLOSE_FREESPACE

    ;================================================
    ; run button
    ;================================================
    
    ;===============================
    ; 
    ;===============================
    
    SECTION_OVERWRITE {targetFileId}_runButton1,0xFFFF4A14
      jmp {targetFileId}_runButton2
    ENDS
      
    OPEN_FREESPACE fs_{targetFileId}_fontBlock
      {targetFileId}_runButton2:
        PUSHREGS d0
          btst #button_b_index,buttonsPressed.w
          beq.s @noRun
            move.w playerWalkSpeed.w,d0
            move.w d0,savedWalkSpeed
            ; increase speed level by 1
            addq.w #1,d0
            cmpi.w #3,d0
            bls.s @notHighestSpeed
;               moveq #2,d0
              moveq #3,d0
            @notHighestSpeed:
            
            move.w d0,playerWalkSpeed.w
          @noRun:
        POPREGS
        
        ; make up work
        asl.w #2,d1
        lea 0xFF518E,a0
        movea.l (a0,d1.w),a0
        jsr (a0)
        
        ; restore old move speed
        bsr.s {targetFileId}_restoreSavedPlayerWalkSpeed
        
        jmp 0xFFFF4A20
      
      {targetFileId}_restoreSavedPlayerWalkSpeed:
        move.w savedWalkSpeed,d0
        beq.s @done
          move.w savedWalkSpeed,playerWalkSpeed.w
          clr.w savedWalkSpeed
        @done:
        rts
    CLOSE_FREESPACE
    
    ;===============================
    ; ensure speed is restored
    ; whenever map is running
    ;===============================
    
    ; walk speed may not be restored normally if the player uses the run
    ; button and e.g. touches a map warp, so it's continually checked
    ; in the map main loop and restored as needed
    
    SECTION_OVERWRITE {targetFileId}_walkSpeedRestore1,0xFFFF49AC
      jmp {targetFileId}_walkSpeedRestore1
    ENDS
      
    OPEN_FREESPACE fs_{targetFileId}_fontBlock
      {targetFileId}_walkSpeedRestore1:
        bsr {targetFileId}_restoreSavedPlayerWalkSpeed
        ; make up work
        move.w 0xFFFFFBF0.w,d0
        andi.w #0xFFF,d0
        jmp 0xFFFF49B4
    CLOSE_FREESPACE

    ;================================================
    ; improved C button interactions
    ;================================================
    
    if INTERFACE_ENHANCEMENTS_ON
      ; the original game treats pressing the C button as equivalent to
      ; selecting the talk option from the menu.
      ; this is annoying for many reasons:
      ; - pressing C when there is no valid target pops up a "i tried,
      ;   but no one was there" message
      ; - it will only trigger "talk" interactions, not "look" interactions.
      ;   "look" interactions must be manually invoked from the menu.
      ;   this adds a pointless layer of indirection that makes it easy to
      ;   miss "look" interactions (which in 99% of cases are mutually
      ;   exclusive with "talk" interactions; very few things support both).
      ; - triggering a talk interaction clears the pending interaction id
      ;   variable, which prevents any further interactions from working
      ;   until the player moves.
      ;   this actively interferes with the player's ability to progress
      ;   in some situations (press C -> lip comments that this is the
      ;   area she needs to look at -> select "look" from menu -> interaction
      ;   id has been cleared, so lip just complains that nothing is there).
      
      ; to try to smooth this out, we change the C button logic as follows:
      ; - if a talk interaction exists, it's triggered
      ; - otherwise, if a look interaction exists, it's triggered
      ; - possibly: if both actions are available, pop up a menu allowing
      ;   a choice between them (same as main menu, but with only those two
      ;   icons shown)
      ; - if neither is possible, nothing happens (not even an error message,
      ;   because it's incredibly annoying)
      ; it would be nice to remove the ID clearing logic as well, but i
      ; suspect that code exists specifically to cover up some kind of bug,
      ; and i'm not sure i want to put that much work into trying to fix
      ; this up.
      ;
      ; it might also be nice to show an icon over lip's head when an
      ; interaction is available, but we'd need additional graphics for that
      ; (and i'll have to go find the sprite list prep routine).

      ;===============================
      ; extra init
      ;===============================
      
      ; game sometimes breaks code flow during a script to e.g.
      ; do the end-of-episode sequence, which can result in the flags
      ; indicating a script is running becoming stuck on "on".
      ; those therefore need to be cleared when starting a map.
      
      SECTION_OVERWRITE {targetFileId}_extraInit1,0xFFFF4184
        jmp {targetFileId}_extraInit2
      ENDS
      
      OPEN_FREESPACE fs_{targetFileId}_fontBlock
        {targetFileId}_extraInit2:
          clr.w runningContactScript
          clr.w runningTalkScript
          clr.w runningLookScript
          
          ; make up work
;           move.w #1,0xFFFFF800.w
          jsr 0xFFFF9216
          jsr 0xFFFF922E
          jmp 0xFFFF418C
      CLOSE_FREESPACE

      ;===============================
      ; 
      ;===============================
      
      OPEN_FREESPACE fs_{targetFileId}_fontBlock
        ; returns Z clear if talk interaction pending
        {targetFileId}_isTalkInteractionPending:
          ; not pending if interaction id == 0xFFFF
          move.w {targetFileId}_pendingInteractionId.w,d0
          cmpi.w #0xFFFF,d0
          beq.s @no
          
          ; do lookup
          subq.w #1,d0
          lea 0xFFFFF44A.w,a0
          move.b (a0,d0.w),d1
          cmpi.b #0x88,d1
          beq.s @no
          
          ; we add an additional check here that the handler must
          ; contain non-terminator data.
          ; otherwise, valid examine targets will be missed because
          ; an empty talk interaction takes priority.
          lea {targetFileId}_objInteractionHandlerDataBase,a0
          asl.w #2,d0
          movea.l (a0,d0.w),a0
          adda.w #0xC,a0
          jsr {targetFileId}_seekNext8000
          jsr {targetFileId}_seekNext8000
          bsr.s {targetFileId}_doesNonemptyInteractionHandlerExist
          
          @yes:
;           moveq #1,d0
;           rts
          @no:
;           clr.l d0
          rts
        
        ; returns Z clear if look interaction pending
        {targetFileId}_isLookInteractionPending:
          ; not pending if interaction id == 0xFFFF
          move.w {targetFileId}_pendingInteractionId.w,d0
          cmpi.w #0xFFFF,d0
          beq.s @no
          
          ; do lookup
          subq.w #1,d0
          lea {targetFileId}_objInteractionHandlerDataBase,a0
          asl.w #2,d0
          movea.l (a0,d0.w),a0
          adda.w #0xC,a0
          jsr {targetFileId}_seekNext8000
;           move.b (a0),d0
;           addq.w #2,a0
;           subi.b #0x80,d0
; ;           beq.s @no
          bsr.s {targetFileId}_doesNonemptyInteractionHandlerExist
          
          @yes:
;           moveq #1,d0
;           rts
          @no:
;           clr.l d0
          rts
        
        {targetFileId}_doesNonemptyInteractionHandlerExist:
          @retry:
          move.b (a0),d0
          addq.w #2,a0
          
          ; op 0x03 (change map) does not count as an interaction;
          ; this is triggered automatically when touching an exit object,
          ; and we don't want to show a marker for it
          cmpi.b #0x83,d0
          beq.s @no
          
          ; if a jump op, follow and continue until we reach something else
          ; TODO: does this actually work?
          ; or even happen?
          cmpi.b #0x91,d0
          bne @notJump
            ; call jump handler
            jsr 0xFFFF8964.w
            bra.s @retry
          @notJump:
          
          subi.b #0x80,d0
;           beq.s @no
          
          @yes:
          @no:
          rts
      CLOSE_FREESPACE

      ;===============================
      ; 
      ;===============================
      
      SECTION_OVERWRITE {targetFileId}_newOverworldCButton,{targetFileId}_handleOverworldCButtonPressSnippet
        jmp {targetFileId}_newOverworldCButton2
      ENDS
      
      OPEN_FREESPACE fs_{targetFileId}_fontBlock
        {targetFileId}_newOverworldCButton2:
          bsr.w {targetFileId}_isTalkInteractionPending
          beq.s @noTalk
            bsr.s {targetFileId}_openMsgWindowWithSound
;             jsr {targetFileId}_openMsgWindow
            
            jsr {targetFileId}_handlePendingTalkInteraction
            
            moveq #0,d0
            jsr {targetFileId}_loadLipPortrait
            jsr {targetFileId}_handleOverworldCButtonPressSnippet_endRoutine
;             jsr {targetFileId}_closeMsgWindow
            bra.s @done
          @noTalk:
          
          bsr.w {targetFileId}_isLookInteractionPending
          beq.s @noLook
            bsr.s {targetFileId}_openMsgWindowWithSound
;             jsr {targetFileId}_openMsgWindow
            
            jsr {targetFileId}_handlePendingLookInteraction
            
            moveq #0,d0
            jsr {targetFileId}_loadLipPortrait
            jsr {targetFileId}_handleOverworldCButtonPressSnippet_endRoutine
            ; unlike talk interaction, we need to do this, as the look handler
            ; doesn't do it
            jsr {targetFileId}_closeMsgWindow
;             bra.s @done
          @noLook:
          
          ; do nothing
          @done:
          jmp {targetFileId}_handleOverworldCButtonPressSnippet_end
        
        {targetFileId}_openMsgWindowWithSound:
          ; expert coding!!
          ; this is seriously what the game does!
          PUSHREGS d0-d7/a0-a6
            move.w #2,d0
            moveq #4,d7
            trap #3
          POPREGS
          jmp {targetFileId}_openMsgWindow
      CLOSE_FREESPACE

      ;===============================
      ; flag when running a contact
      ; script
      ;===============================
      
      ; TODO: probably redundant with checks below, remove?
      
      SECTION_OVERWRITE {targetFileId}_flagContactScript,0xFFFF8262
        jmp {targetFileId}_flagContactScript2
      ENDS
      
      OPEN_FREESPACE fs_{targetFileId}_fontBlock
        {targetFileId}_flagContactScript2:
          move.w #1,runningContactScript
          jsr {targetFileId}_handlePendingTalkInteraction
          clr.w runningContactScript
          
          ; make up work
          clr.w d0
          rts
        
;         runningContactScript:
;           dc.w 0x0000
;         runningTalkScript:
;           dc.w 0x0000
;         runningLookScript:
;           dc.w 0x0000
      CLOSE_FREESPACE

      ;===============================
      ; flag when running talkscript
      ;===============================
      
      SECTION_OVERWRITE {targetFileId}_flagTalkScript1,0xFFFF8340
        jmp {targetFileId}_flagTalkScript2
      ENDS
      
      OPEN_FREESPACE fs_{targetFileId}_fontBlock
        {targetFileId}_flagTalkScript2:
          ; flag script as running
          move.w #1,runningTalkScript
          
          ; make up work
          asl.w #2,d0
          movea.l (a0,d0.w),a0
          jsr 0xFFFF8346
          
          ; flag script as not running
          clr.w runningTalkScript
          rts
      CLOSE_FREESPACE

      ;===============================
      ; flag when running lookscript
      ;===============================
      
      SECTION_OVERWRITE {targetFileId}_flagLookScript1,0xFFFF82C0
        jmp {targetFileId}_flagLookScript2
      ENDS
      
      OPEN_FREESPACE fs_{targetFileId}_fontBlock
        {targetFileId}_flagLookScript2:
          ; flag script as running
          move.w #1,runningLookScript
          
          ; make up work
          asl.w #2,d0
          movea.l (a0,d0.w),a0
          jsr 0xFFFF82C2
          
          ; flag script as not running
          clr.w runningLookScript
          rts
      CLOSE_FREESPACE

      ;===============================
      ; notification icon when an
      ; interaction is available
      ;===============================
      
      SECTION_OVERWRITE {targetFileId}_overworldEventNotification,0xFFFFAED0
        jmp {targetFileId}_overworldEventNotification2
      ENDS
      
      OPEN_FREESPACE fs_{targetFileId}_fontBlock
        {targetFileId}_overworldEventNotification2:
          ; situations in which we do not display the notification icon:
          ; - dialogue box open
          btst #1,0xFFFFE5B0.w
          bne @done
          ; - running contact script (e.g. map warp)
          tst.w runningContactScript
          bne @done
          tst.w runningTalkScript
          bne @done
          tst.w runningLookScript
          bne @done
          ; map-specific blacklist.
          ; note that this won't prevent the player from interacting with
          ; these spots -- it just prevents the notification popup from
          ; showing up, making them far less likely to get noticed.
          ; P001 = episode 1 magic school
          if strcmp("{targetFileId}", "P001")
            move.w {targetFileId}_pendingInteractionId.w,d0
            ; script outside the school, probably related to
            ; the hooky event, that erroneously trips the
            ; icon flag if you go there after class starts
            cmpi.w #0x0057,d0
            beq @done
          ; P031 = episode 5 outside mansion
          elseif strcmp("{targetFileId}", "P031")
            move.w {targetFileId}_pendingInteractionId.w,d0
            ; hotspots scattered outside the mansion.
            ; no associated events, just empty text boxes.
            cmpi.w #0x0042,d0
            beq @done
            cmpi.w #0x0043,d0
            beq @done
          ; P050 = episode 9 school
          elseif strcmp("{targetFileId}", "P050")
            move.w {targetFileId}_pendingInteractionId.w,d0
            ; spot in entrance hall where you can "use" a spell, which is
            ; actually done automatically here as part of a talk script
            ; (unlike in other episodes).
            ; however, this hotspot is active before the event attached to
            ; it can actually occur, so we have to do additional checks to
            ; make sure the talk icon doesn't show up beforehand.
            cmpi.w #0x0050,d0
            bne.s @notP050_50
              ; only show icon if flag 0x69 is set, indicating the event
              ; that's supposed to happen here can actually occur
              btst.b #1,0xFFFFF54C+0xD.w
              beq @done
            @notP050_50:
          endif
          
;           bsr.w {targetFileId}_isTalkInteractionPending
;           bne.s @addSprite
;           bsr.w {targetFileId}_isLookInteractionPending
;           beq.s @done
;           @addSprite:
;             move.w {targetFileId}_overworldEventNotificationCounter,d0
;             addq.w #1,d0
;             andi.w #0x3F,d0
;             move.w d0,{targetFileId}_overworldEventNotificationCounter
;             
;             lea {targetFileId}_overworldEventNotificationSpriteA,a1
;             cmpi.w #0x30,d0
;             blo.s @notB
;               lea {targetFileId}_overworldEventNotificationSpriteB,a1
;             @notB:
;             
;             move.w playerXPos.w,d0
;             move.w playerYPos.w,d1
;             subi.w #36,d1
; ;             lea {targetFileId}_overworldEventNotificationSpriteA,a1
;             jsr map_addObjToSpriteTable.w
;           @done:
          
          clr.w {targetFileId}_pendingEventFlags
          bsr.w {targetFileId}_isTalkInteractionPending
          beq.s @noTalkPending
            bset #0,{targetFileId}_pendingEventFlags
          @noTalkPending:
          bsr.w {targetFileId}_isLookInteractionPending
          beq.s @noLookPending
            bset #1,{targetFileId}_pendingEventFlags
          @noLookPending:
          
          tst.w {targetFileId}_pendingEventFlags
          bne.s @eventIsPending
            ; no event pending, so reset relevant variables
            clr.w {targetFileId}_overworldEventNotificationCounter
            bra @done
          @eventIsPending:
          
          ; update animation timer
          move.w {targetFileId}_overworldEventNotificationCounter,d0
          addq.w #1,d0
          andi.w #0x3F,d0
          move.w d0,{targetFileId}_overworldEventNotificationCounter
          
          btst #0,{targetFileId}_pendingEventFlags
          beq.s @noTalkSprite
            move.w playerXPos.w,d0
            move.w playerYPos.w,d1
            addi.w #eventNotificationIcon_baseXOffset,d0
            addi.w #eventNotificationIcon_baseYOffset,d1
            lea {targetFileId}_overworldEventNotificationSprite_talk,a1
            
            btst #1,{targetFileId}_pendingEventFlags
            beq.s @noTalkSpriteExtraOffset
              subi.w #eventNotificationIcon_multiIconXOffset,d0
            @noTalkSpriteExtraOffset:
            
            lea {targetFileId}_sineTable,a0
            move.w {targetFileId}_overworldEventNotificationCounter,d2
            lsl.w #3,d2
            move.w (a0,d2.w),d2
            move.w #eventNotificationIcon_bounceFactor,d3
            muls.w d3,d2
            swap d2
            add.w d2,d1
            
            jsr map_addObjToSpriteTable.w
          @noTalkSprite:
          
          btst #1,{targetFileId}_pendingEventFlags
          beq.s @noLookSprite
            move.w playerXPos.w,d0
            move.w playerYPos.w,d1
            addi.w #eventNotificationIcon_baseXOffset,d0
            addi.w #eventNotificationIcon_baseYOffset,d1
            lea {targetFileId}_overworldEventNotificationSprite_look,a1
            
            btst #0,{targetFileId}_pendingEventFlags
            beq.s @noLookSpriteExtraOffset
              addi.w #eventNotificationIcon_multiIconXOffset,d0
            @noLookSpriteExtraOffset:
            
            lea {targetFileId}_sineTable,a0
            move.w {targetFileId}_overworldEventNotificationCounter,d2
            ; if both icons present (which is possible e.g. during the
            ; valentine's day event), they don't move in perfect sync
            addi.w #0x20,d2
            andi.w #0x3F,d2
            lsl.w #3,d2
            move.w (a0,d2.w),d2
            move.w #eventNotificationIcon_bounceFactor,d3
            muls.w d3,d2
            swap d2
            add.w d2,d1
            
            jsr map_addObjToSpriteTable.w
          @noLookSprite:
          
          @done:
          
          ; make up work
          movea.l 0xFFFFDD0A.w,a2
          move.b 0xFFFFDD33.w,d4
          jmp 0xFFFFAED8
        
;         {targetFileId}_overworldEventNotificationSpriteA:
;           dc.w 0x0000+0x80-4,0x0000+0x80,0x8000,(0x87E2|(2<<13))
;         {targetFileId}_overworldEventNotificationSpriteB:
;           dc.w 0x0000+0x80-4,0x0000+0x80,0x8000,(0x87E3|(2<<13))
        
        {targetFileId}_overworldEventNotificationSprite_talk:
          incbin "out/rsrc/newicon_talk.bin"
        {targetFileId}_overworldEventNotificationSprite_look:
          incbin "out/rsrc/newicon_look.bin"
        
        {targetFileId}_overworldEventNotificationCounter:
          dc.w 0
        {targetFileId}_pendingEventFlags:
          dc.w 0x00
          
        {targetFileId}_sineTable:
          MAKE_SINE_TABLE
      CLOSE_FREESPACE
      
    endif

    ;================================================
    ; new city map
    ;================================================
    
    if CITYMAP_ON
      
      ;===============================
      ; load sprite graphics
      ;===============================
      
      SECTION_OVERWRITE {targetFileId}_loadMapIcons1,0xFFFF9216
        jmp {targetFileId}_loadMapIcons2
      ENDS
      
      OPEN_FREESPACE fs_{targetFileId}_fontBlock
        {targetFileId}_loadMapIcons2:
          ; make up work
          lea 0x236850,a0
          jsr 0xFFFF921C
          
          ; load icons
          START_VRAM_WRITE (cityMap_iconsLoadIndex*vdp_patternSize),a6
          lea {targetFileId}_cityMapIconsGrp,a0
          move.w #(({targetFileId}_cityMapIconsGrp_end-{targetFileId}_cityMapIconsGrp)/4)-1,d0
          @loop:
            move.l (a0)+,(a6)
            dbf d0,@loop
          
          rts
        
        INCBIN_WITH_LABELS "out/rsrc/citymap_icons_grp.bin",{targetFileId}_cityMapIconsGrp
      CLOSE_FREESPACE
      
      ;===============================
      ; add map spell
      ;===============================
      
      SECTION_OVERWRITE {targetFileId}_addMapSpell1,0xFFFF9D5A
        jmp {targetFileId}_addMapSpell2
      ENDS
      
      OPEN_FREESPACE fs_{targetFileId}_fontBlock
        {targetFileId}_addMapSpell2:
          ; use new spell info pointer table
          lea {targetFileId}_newSpellInfoTable(pc),a1
          
          ; number of spell entries to check (-1)
;           moveq #8+1,d0
          moveq #(({targetFileId}_newSpellInfoTable_end-{targetFileId}_newSpellInfoTable)/4)-1,d0
          
          ; make up work
          lea 0xFFFFF592.w,a0
          jmp 0xFFFF9D64
          
        {targetFileId}_useNewSpellNameList2:
          lea {targetFileId}_newSpellInfoTable(pc),a0
          movea.l 0(a0,d0.w),a0
          jmp 0xFFFFA000
        
        {targetFileId}_newSpellInfoTable:
          ; original entries
          dc.l 0x00FFAE20
          dc.l 0x00FFAE2D
          dc.l 0x00FFAE38
          dc.l 0x00FFAE45
          dc.l 0x00FFAE50
          dc.l 0x00FFAE5D
          dc.l 0x00FFAE6A
          dc.l 0x00FFAE77
          dc.l 0x00FFAE84
          ; new spell
          dc.l {targetFileId}_mapSpellInfo
        {targetFileId}_newSpellInfoTable_end:
        
        {targetFileId}_mapSpellInfo:
          ; spell id
          dc.b 0x09
          ; dummy?
          dc.b 0x00
          ; magic level requirement to cast
          ; 0 = F, 1 = E, etc.
          dc.b 0x00
          ; mp cost? (is this even used?)
          dc.b 0x00
          ; name string
          incbin "out/script/new_citymap/new_citymap_spellname.bin"
          EVEN
      CLOSE_FREESPACE
      
      ;===============================
      ; use new info table when
      ; printing spell names
      ;===============================
      
      SECTION_OVERWRITE {targetFileId}_useNewSpellNameList1,0xFFFF9FF8
        jmp {targetFileId}_useNewSpellNameList2
      ENDS
      
      ;===============================
      ; use extended effect table
      ;===============================
      
      SECTION_OVERWRITE {targetFileId}_useNewSpellEffectTable1,0xFFFF9E34
        jmp {targetFileId}_useNewSpellEffectTable2
      ENDS
      
      OPEN_FREESPACE fs_{targetFileId}_fontBlock
        {targetFileId}_useNewSpellEffectTable2:
          lea {targetFileId}_newSpellEffectTable,a0
          movea.l 0(a0,d0.w),a0
          jsr (a0)
          jmp 0xFFFF9E3E
        
        {targetFileId}_newSpellEffectTable:
          ; original entries
          dc.l 0x00FF9EC8
          dc.l 0x00FF9ED0
          dc.l 0x00FF9ED8
          dc.l 0x00FF9F02
          dc.l 0x00FF9F1E
          dc.l 0x00FF9F26
          dc.l 0x00FF9F58
          dc.l 0x00FF9F60
          dc.l 0x00FF9F64
          ; new spell
          dc.l {targetFileId}_mapSpellEffectHandler
        
        {targetFileId}_mapSpellEffectHandler:
          ; put lip in default facing-forward pose
          jsr 0xFFFF9E3E
          
          ; call from here if entering directly (i.e. not by casting the spell)
          @externalEntry:
          
          jsr {targetFileId}_getLipCityMapLocation
          bpl.s @isOnMap
            ; not on map, so do default message
            moveq #0,d0
            moveq #0,d1
            lea {targetFileId}_mapOpenFailedString,a0
            jsr {targetFileId}_printDialogueString_map
            ; wait for button press
            jsr map_waitForButtonPress
            rts
          @isOnMap:
          
          ; do "thinking" pose
          bset #6,0xFFFFF60C.w
          
          move.w d0,{targetFileId}_cityMap_lipPosGridIndex
          ; reset relevant variables
          bsr {targetFileId}_cityMapGridIndexToGridXy
          move.w d0,{targetFileId}_cityMap_cursorGridX
          move.w d1,{targetFileId}_cityMap_cursorGridY
          move.w #0,{targetFileId}_cityMap_cursorAniTimer
          move.w #0,{targetFileId}_cityMap_cursorRepeatTimer
          move.w #0,{targetFileId}_cityMap_lipSpriteFlashTimer
          
          ; play sound effect
          PUSHREGS d0-d7/a0-a6
            move.w #2,d0
            moveq #4,d7
            trap #3
          POPREGS
          
          ; load city map portrait
          ; grp
          move.w #cityMapPortraitId,d0
          jsr 0xFFFFA142
          ; tilemap
          move.w #cityMapPortraitId,d0
          jsr 0xFFFFA192
          
          ; TEST
          lea {targetFileId}_mapOpenedString,a0
          move.w #0,d0
          move.w #0,d1
          jsr {targetFileId}_printSystemString_map
          
          ; wait for button press
;           jsr map_waitForButtonPress
          
          @mapWaitLoop:
;             move.w {targetFileId}_cityMap_lipPosGridIndex,d0
;             bsr {targetFileId}_cityMapGridIndexToScreenPos
;             lea {targetFileId}_cityMap_lipSprites,a1
;             jsr map_addObjToSpriteTable_alt
;             
;             ; TODO: don't know what either of these instructions is actually
;             ; doing, but calls to endFrameStd are always preceded by similar,
;             ; so it probably needs to happen.
;             bclr #1,0xFFFFE766.w
;             move.b #0,0xFFFFF603.w
;             jsr map_endFrameStd
            ; ugh, never mind: endFrameStd resets the sprite table, THEN
            ; does everything else that needs to happen.
            ; time to copy-paste the whole thing so we can insert our sprites
            ; first!!
            
            bsr {targetFileId}_endCityMapFrame
            
            ;=====
            ; check if player pressed button to close map
            ;=====
            
            move.b buttonsTriggered.w,d1
            andi.b #button_a|button_b|button_c|button_start,d1
;             btst #button_c_index,d1
;             bne @mapWaitLoopDone
;             btst #button_start_index,d1
            bne @mapWaitLoopDone
            
            ;=====
            ; update cursor movement
            ;=====
            
            ; if at any point all of u/d/l/r cease to be pressed,
            ; clear repeat timer
            move.b buttonsPressed.w,d1
            andi.b #button_up|button_down|button_left|button_right,d1
            bne.s @cursorResetCheckDone
              move.w #0,{targetFileId}_cityMap_cursorRepeatTimer
            @cursorResetCheckDone:
            
            move.b buttonsTriggered.w,d1
            ; zero if checking triggered buttons, nonzero if checking pressed
            moveq #0,d4
            
            move.w {targetFileId}_cityMap_cursorRepeatTimer,d2
            beq.s @cursorReptDone
              ; decrement repeat timer
              subq.w #1,d2
              move.w d2,{targetFileId}_cityMap_cursorRepeatTimer
              bne.s @cursorReptDone
              ; if it reaches zero, then for this frame, check buttons
              ; pressed rather than triggered
              move.b buttonsPressed.w,d1
              addq.w #1,d4
            @cursorReptDone:
            
            move.w {targetFileId}_cityMap_cursorGridX,d2
            move.w {targetFileId}_cityMap_cursorGridY,d3
            
            ; up/down check
            btst #button_up_index,d1
            beq.s @cursor_upNotPressed
              bsr {targetFileId}_cityMap_setTriggeredRepeat
              subq.w #1,d3
              bpl.s @cursorUDDone
              moveq #cityMapGridH-1,d3
              bra.s @cursorUDDone
            @cursor_upNotPressed:
            btst #button_down_index,d1
            beq.s @cursorUDDone
              bsr {targetFileId}_cityMap_setTriggeredRepeat
              addq.w #1,d3
              cmpi.w #cityMapGridH,d3
              blo.s @cursorUDDone
              moveq #0,d3
            @cursorUDDone:
            
            ; left/right check
            btst #button_left_index,d1
            beq.s @cursor_leftNotPressed
              bsr {targetFileId}_cityMap_setTriggeredRepeat
              subq.w #1,d2
              bpl.s @cursorLRDone
              moveq #cityMapGridW-1,d2
              bra.s @cursorLRDone
            @cursor_leftNotPressed:
            btst #button_right_index,d1
            beq.s @cursorLRDone
              bsr {targetFileId}_cityMap_setTriggeredRepeat
              addq.w #1,d2
              cmpi.w #cityMapGridW,d2
              blo.s @cursorLRDone
              moveq #0,d2
            @cursorLRDone:
            
            cmp.w {targetFileId}_cityMap_cursorGridX,d2
            bne.s @cursorLocationChanged
            cmp.w {targetFileId}_cityMap_cursorGridY,d3
            beq.s @cursorLocationNotChanged
            @cursorLocationChanged:
              move.w d2,{targetFileId}_cityMap_cursorGridX
              move.w d3,{targetFileId}_cityMap_cursorGridY
              
              ; follow game's stupendous procedure for playing a sound effect
              PUSHREGS d0-d7/a0-a6
;                 move.w #2,d0
                move.w #3,d0
                moveq #4,d7
                trap #3
              POPREGS
              
              ; write name string for new location, if one exists
              jsr map_clearPrintBuf
              
              move.w d2,d0
              move.w d3,d1
              bsr {targetFileId}_cityMapGridXyToGridIndex
              bsr {targetFileId}_getMapLocationName
              bmi.s @cursorUpdateDone
              
              moveq #0,d0
              moveq #0,d1
              jsr {targetFileId}_printSystemString_map
              
              bra.s @cursorUpdateDone
            @cursorLocationNotChanged:
              move.w d2,{targetFileId}_cityMap_cursorGridX
              move.w d3,{targetFileId}_cityMap_cursorGridY
            @cursorUpdateDone:
            
            bra @mapWaitLoop
          @mapWaitLoopDone:
          
          ; play sound effect
          PUSHREGS d0-d7/a0-a6
            move.w #2,d0
            moveq #4,d7
            trap #3
          POPREGS
          
          ;=====
          ; do a frame update to get rid of the map sprites before we
          ; close the map display
          ;=====
          
          ; ??? do we need to do this?
          bclr #1,0xFFFFE766.w
          move.b #0,0xFFFFF603.w
          jsr map_endFrameStd
          
          ;=====
          ; close map
          ;=====
          
          ; set portrait to logo
          ; grp
          moveq #0,d0
          jsr 0xFFFFA142
          ; tilemap
          moveq #0,d0
          jsr 0xFFFFA192
          
          ; thinking pose off
          bclr #6,0xFFFFF60C.w
          rts
        
        {targetFileId}_cityMap_setTriggeredRepeat:
          ; held button repeat time
          move.w #5,d0
          tst.w d4
          bne.s @done
            ; newly triggered button repeat time
            move.w #16,d0
          @done:
          move.w d0,{targetFileId}_cityMap_cursorRepeatTimer
          move.w #0,{targetFileId}_cityMap_cursorAniTimer
          rts
        
        ; d0 = grid index
        ; returns nonzero and a0 = target string if one exists
        {targetFileId}_getMapLocationName:
          lea {targetFileId}_mapLocationNameList,a0
          @loop:
            move.w (a0),d1
            cmpi.w #0xFFFF,d1
            beq.s @fail
            
            cmp.w d1,d0
            bne.s @continue
            ; matched
              movea.l 2(a0),a0
              moveq #0,d0
              rts
            @continue:
            adda.w #6,a0
            bra.s @loop
          @fail:
          moveq #-1,d0
          rts
        
        IMPORT_MAP_LOCATION_STRING 1
        IMPORT_MAP_LOCATION_STRING 2
        IMPORT_MAP_LOCATION_STRING 3
        IMPORT_MAP_LOCATION_STRING 4
        IMPORT_MAP_LOCATION_STRING 5
        IMPORT_MAP_LOCATION_STRING 6
        IMPORT_MAP_LOCATION_STRING 7
        IMPORT_MAP_LOCATION_STRING 8
        IMPORT_MAP_LOCATION_STRING 9
        IMPORT_MAP_LOCATION_STRING 10
        IMPORT_MAP_LOCATION_STRING 11
        IMPORT_MAP_LOCATION_STRING 12
        IMPORT_MAP_LOCATION_STRING 13
        IMPORT_MAP_LOCATION_STRING 14
        EVEN
        
        {targetFileId}_mapLocationNameList:
          ; domedonald's
          MAKE_MAP_LOCATION_NAME_LIST_ENTRY 2,3,1
          ; school
          MAKE_MAP_LOCATION_NAME_LIST_ENTRY 5,2,2
          ; teraoka bookstore
          MAKE_MAP_LOCATION_NAME_LIST_ENTRY 3,1,3
          ; college student's apartment
          MAKE_MAP_LOCATION_NAME_LIST_ENTRY 0,4,4
          ; isabella's condo
          MAKE_MAP_LOCATION_NAME_LIST_ENTRY 6,5,5
          ; bank
          MAKE_MAP_LOCATION_NAME_LIST_ENTRY 1,1,6
          ; kobe's house
          MAKE_MAP_LOCATION_NAME_LIST_ENTRY 6,2,7
          ; abandoned building
          MAKE_MAP_LOCATION_NAME_LIST_ENTRY 1,5,8
          ; abandoned mansion
          MAKE_MAP_LOCATION_NAME_LIST_ENTRY 6,1,9
          ; trio building
          MAKE_MAP_LOCATION_NAME_LIST_ENTRY 5,4,10
          ; northern shrine
          MAKE_MAP_LOCATION_NAME_LIST_ENTRY 5,0,11
          ; southern shrine
          MAKE_MAP_LOCATION_NAME_LIST_ENTRY 2,5,12
          ; park
          MAKE_MAP_LOCATION_NAME_LIST_ENTRY 5,3,13
          ; police box
          MAKE_MAP_LOCATION_NAME_LIST_ENTRY 4,6,14
          MAKE_MAP_LOCATION_NAME_LIST_END
          
        
        {targetFileId}_endCityMapFrame:
          ; ??? do we need to do this?
          bclr #1,0xFFFFE766.w
          move.b #0,0xFFFFF603.w
          
          ; reset sprite table
          MOVE.L   #0xFFDA8A,0xFFFFDD0A.w
          MOVE.B   #0x0,0xFFFFDD33.w
          
          ;=====
          ; lip icon
          ;=====
          
          ; update lip flash timer
          move.w {targetFileId}_cityMap_lipSpriteFlashTimer(pc),d0
          addq.w #1,d0
          andi.w #0x3F,d0
          move.w d0,{targetFileId}_cityMap_lipSpriteFlashTimer
          cmpi.w #0x30,d0
          bge.s @noLipCursor
            ; insert lip cursor sprites
            move.w {targetFileId}_cityMap_lipPosGridIndex,d0
            bsr {targetFileId}_cityMapGridIndexToScreenPos
            lea {targetFileId}_cityMap_lipSprites,a1
            jsr map_addObjToSpriteTable_alt
          @noLipCursor:
          
          ;=====
          ; selection cursor
          ;=====
          
          move.w {targetFileId}_cityMap_cursorGridX,d0
          move.w {targetFileId}_cityMap_cursorGridY,d1
          bsr {targetFileId}_cityMapGridXyToGridIndex
          bsr {targetFileId}_cityMapGridIndexToScreenPos
          
          move.w {targetFileId}_cityMap_cursorAniTimer(pc),d2
          addq.w #1,d2
;           andi.w #0x7F,d2
          cmpi.w #0x60,d2
          blo.s @noCursorAniTimerOverflow
            moveq #0,d2
          @noCursorAniTimerOverflow:
          move.w d2,{targetFileId}_cityMap_cursorAniTimer
          
;           lea {targetFileId}_cityMap_cursorSprites_state0,a1
;           cmpi.w #0x38,d2
;           blo.s @addCursor
;           lea {targetFileId}_cityMap_cursorSprites_state1,a1
;           cmpi.w #0x40,d2
;           blo.s @addCursor
;           lea {targetFileId}_cityMap_cursorSprites_state2,a1
;           cmpi.w #0x78,d2
;           blo.s @addCursor
;           lea {targetFileId}_cityMap_cursorSprites_state1,a1
          lea {targetFileId}_cityMap_cursorSprites_state0,a1
          cmpi.w #0x48,d2
          blo.s @addCursor
          lea {targetFileId}_cityMap_cursorSprites_state1,a1
          cmpi.w #0x50,d2
          blo.s @addCursor
          lea {targetFileId}_cityMap_cursorSprites_state2,a1
          cmpi.w #0x58,d2
          blo.s @addCursor
          lea {targetFileId}_cityMap_cursorSprites_state1,a1
          @addCursor:
          jsr map_addObjToSpriteTable_alt

          ;=====
          ; do normal update stuff
          ;=====
          
          jsr 0xFFAE90
          jsr 0xFF92DE
          CLR.W    0xFFFFE342.w
          MOVE.B   0xFFFFF603.w,D1
          ; overworld sprites, etc.?
          jsr 0xFF504C
          jsr 0xFF4B16
          MOVEA.L  0xFFFFDD0A.w,A0
          CLR.L    (A0)+
          CLR.L    (A0)+
          ORI.B    #0xA8,0xFFFFFC02.w
          BSET     #0x3,0xFFFFFC01.w
          MOVEQ    #0x5,D7
          TRAP     #0x0
          rts
        
        {targetFileId}_cityMap_lipSprites:
          incbin "out/rsrc/citymap_icons_lip_sprites.bin"
        
        {targetFileId}_cityMap_cursorSprites_state0:
          ; x
          dc.w -7+128
          ; y
          dc.w -7+120
          ; size + end flag
          dc.w 0x0000
          ; flags   pri    pal 2  flip   pat
          dc.w      0x8000|0x4000|0x0000|cityMap_cursorIcon_spritePatIndex
          ;======================================
          ; x
          dc.w -1+128
          ; y
          dc.w -7+120
          ; size + end flag
          dc.w 0x0000
          ; flags   pri    pal 2  hflip  pat
          dc.w      0x8000|0x4000|0x0800|cityMap_cursorIcon_spritePatIndex
          ;======================================
          ; x
          dc.w -7+128
          ; y
          dc.w -1+120
          ; size + end flag
          dc.w 0x0000
          ; flags   pri    pal 2  vflip  pat
          dc.w      0x8000|0x4000|0x1000|cityMap_cursorIcon_spritePatIndex
          ;======================================
          ; x
          dc.w -1+128
          ; y
          dc.w -1+120
          ; size + end flag
          dc.w 0x8000
          ; flags   pri    pal 2  hvflip pat
          dc.w      0x8000|0x4000|0x1800|cityMap_cursorIcon_spritePatIndex
        
        {targetFileId}_cityMap_cursorSprites_state1:
          ; x
          dc.w -6+128
          ; y
          dc.w -6+120
          ; size + end flag
          dc.w 0x0000
          ; flags   pri    pal 2  flip   pat
          dc.w      0x8000|0x4000|0x0000|cityMap_cursorIcon_spritePatIndex
          ;======================================
          ; x
          dc.w -2+128
          ; y
          dc.w -6+120
          ; size + end flag
          dc.w 0x0000
          ; flags   pri    pal 2  hflip  pat
          dc.w      0x8000|0x4000|0x0800|cityMap_cursorIcon_spritePatIndex
          ;======================================
          ; x
          dc.w -6+128
          ; y
          dc.w -2+120
          ; size + end flag
          dc.w 0x0000
          ; flags   pri    pal 2  vflip  pat
          dc.w      0x8000|0x4000|0x1000|cityMap_cursorIcon_spritePatIndex
          ;======================================
          ; x
          dc.w -2+128
          ; y
          dc.w -2+120
          ; size + end flag
          dc.w 0x8000
          ; flags   pri    pal 2  hvflip pat
          dc.w      0x8000|0x4000|0x1800|cityMap_cursorIcon_spritePatIndex
        
        {targetFileId}_cityMap_cursorSprites_state2:
          ; x
          dc.w -5+128
          ; y
          dc.w -5+120
          ; size + end flag
          dc.w 0x0000
          ; flags   pri    pal 2  flip   pat
          dc.w      0x8000|0x4000|0x0000|cityMap_cursorIcon_spritePatIndex
          ;======================================
          ; x
          dc.w -3+128
          ; y
          dc.w -5+120
          ; size + end flag
          dc.w 0x0000
          ; flags   pri    pal 2  hflip  pat
          dc.w      0x8000|0x4000|0x0800|cityMap_cursorIcon_spritePatIndex
          ;======================================
          ; x
          dc.w -5+128
          ; y
          dc.w -3+120
          ; size + end flag
          dc.w 0x0000
          ; flags   pri    pal 2  vflip  pat
          dc.w      0x8000|0x4000|0x1000|cityMap_cursorIcon_spritePatIndex
          ;======================================
          ; x
          dc.w -3+128
          ; y
          dc.w -3+120
          ; size + end flag
          dc.w 0x8000
          ; flags   pri    pal 2  hvflip pat
          dc.w      0x8000|0x4000|0x1800|cityMap_cursorIcon_spritePatIndex
          
        
        {targetFileId}_cityMap_lipPosGridIndex:
          dc.w 0x0000
        {targetFileId}_cityMap_lipSpriteFlashTimer:
          dc.w 0x0000
        {targetFileId}_cityMap_cursorGridX:
          dc.w 0x0000
        {targetFileId}_cityMap_cursorGridY:
          dc.w 0x0000
        {targetFileId}_cityMap_cursorAniTimer:
          dc.w 0x0000
        {targetFileId}_cityMap_cursorRepeatTimer:
          dc.w 0x0000
        EVEN
          
        ; d0 = raw grid index
        {targetFileId}_cityMapGridIndexToScreenPos:
          lsl.w #2,d0
          lea {targetFileId}_mapGridIndexToScreenXyTable,a0
          adda.w d0,a0
          move.w (a0)+,d0
          move.w (a0)+,d1
          rts
        
        {targetFileId}_mapGridIndexToScreenXyTable:
          DO_CITYMAP_GRID_GEN_LOOP_OUTER
          EVEN
        
        {targetFileId}_mapOpenedString:
          incbin "out/script/new_citymap/new_citymap_initialopen.bin"
        {targetFileId}_mapOpenFailedString:
          incbin "out/script/new_citymap/new_citymap_openfail.bin"
        EVEN
        
        ;===============================
        ; logic for deriving lip's
        ; current location
        ;===============================
        
        ; because this game's programming is hopelessly deplorable, it doesn't
        ; actually track anything like "player is on submap X of map Y."
        ; no, we must go through the following tortured procedure:
        ; 1. use the filename of the currently loaded map file to derive
        ;    the current map number
        ; 2. check the camera position(!!) to determine which logical "region"
        ;    of the map we're in, since the game internally just stores
        ;    everything on one giant contiguous map
        ; 3. use that to determine which square of the logically 7x7 city map
        ;    we're actually in (if any)
        ;
        ; the programmers created duplicate maps wherever they needed to
        ; implement special events for an episode, so we have to take into
        ; account all possible variations of each area and map them correctly.
        ; easy!!
        
        ; returns d0 = id of lip's current map position (left to right,
        ; top to bottom, so 0 = top-left square, 1 = next square to the right
        ; of that, etc.).
        ; if lip isn't on the city map, returns -1 (and negative flag set).
        {targetFileId}_getLipCityMapLocation:
          bsr {targetFileId}_getCurrentMapFileId
          
          ;=====
          ; search for map entry matching this id
          ;=====
          
          lea {targetFileId}_cityMapIndex,a0
          moveq #0,d2
          @mapSearchLoop:
            ; check for list terminator
            move.w (a0,d2.w),d1
            cmpi.w #0xFFFF,d1
            beq @fail
            
            cmp.w d0,d1
            beq.s @mapSearchLoop_done
            
            addq.w #4,d2
            bra.s @mapSearchLoop
          @mapSearchLoop_done:
          
          ; a0 = pointer to map structure data
          move.w 2(a0,d2.w),d1
          adda.w d1,a0
          
          ;=====
          ; use camera x/y to determine submap
          ;=====
          
          move.w camXPos.w,d2
          move.w camYPos.w,d3
          
          @submapSearchLoop:
            ; check for terminator
            ; (this shouldn't happen unless there's an error in our tables)
            move.w 0(a0),d4
            cmpi.w #0xFFFF,d4
            beq @fail
            
            ; our X must be >= minX
            cmp.w 2(a0),d2
            blo.s @submapSearchLoop_continue
            ; our X must be < maxX
            cmp.w 6(a0),d2
            bhs.s @submapSearchLoop_continue
            
            ; our Y must be >= minY
            cmp.w 4(a0),d3
            blo.s @submapSearchLoop_continue
            ; our Y must be < maxY
            cmp.w 8(a0),d3
;             bls.s @submapSearchLoop_continue
            blt.s @submapSearchLoop_done
            
            ; matched!
;             bra.s @submapSearchLoop_done
            
            @submapSearchLoop_continue:
            adda.w #10,a0
            bra.s @submapSearchLoop
          @submapSearchLoop_done:
          
          ; return result as d0
          move.w d4,d0
          @success:
          rts
          @fail:
          moveq #-1,d0
          rts
        
        ; d0 = index (word)
        ; returns d0 = x, d1 = y (both word-length)
        {targetFileId}_cityMapGridIndexToGridXy:
          ext.l d0
          move.w #cityMapGridW,d1
          divu.w d1,d0
          ; result = y
          move.w d0,d1
          ; remainder = x
          swap d0
          rts
          
        ; d0 = x
        ; d1 = y
        ; returns d0 = grid index
        {targetFileId}_cityMapGridXyToGridIndex:
          move.w #cityMapGridW,d2
          mulu.w d2,d1
          add.w d1,d0
          rts
        
        ;===============================
        ; get current map's id
        ;===============================
        
        {targetFileId}_getCurrentMapFileId:
          ; get low 2 bytes of map name string
          move.b (0xFFFFF806+2).w,d1
          move.b (0xFFFFF806+3).w,d0
          ; subtract ascii "00"
          subi.b #0x30,d0
          subi.b #0x30,d1
          ; multiply high byte by 10.
          ; maximum map num is less than 256, so this can be done using byte
          ; operations only.
          move.b d1,d2
          lsl.b #1,d1
          lsl.b #3,d2
          add.b d2,d1
          ; add tens value to ones value:
          ; d0 is now map id
          add.b d1,d0
          ; return as word.
          ; maximum map num is less than 128, so sign extension is fine.
          ext.w d0
          rts
        
        ;===============================
        ; map id -> submap structure table
        ;===============================
        
        ; the overall city overworld is comprised of a 7x7 grid of rooms.
        ; here is the basic division of the city into map files:
        
        ; AABBCCD
        ; AABBCCD
        ; EEFFGGD
        ; EEFFGGD
        ; HHIIJJK
        ; HHIIJJK
        ; LLLLJJK
        
        {targetFileId}_cityMapIndex:
          MAKE_CITYMAP_INDEX_ENTRY 2,{targetFileId}_cityMapStructure_A
            ; episode 3: after bank event
            MAKE_CITYMAP_INDEX_ENTRY 30,{targetFileId}_cityMapStructure_A
          MAKE_CITYMAP_INDEX_ENTRY 3,{targetFileId}_cityMapStructure_B
          MAKE_CITYMAP_INDEX_ENTRY 4,{targetFileId}_cityMapStructure_C
            ; episode 1: initial arrival in city
            MAKE_CITYMAP_INDEX_ENTRY 15,{targetFileId}_cityMapStructure_C
            ; episode 2: hooky event
            MAKE_CITYMAP_INDEX_ENTRY 22,{targetFileId}_cityMapStructure_C
          MAKE_CITYMAP_INDEX_ENTRY 5,{targetFileId}_cityMapStructure_E
          MAKE_CITYMAP_INDEX_ENTRY 6,{targetFileId}_cityMapStructure_F
            ; episode 1: initial arrival in city
            MAKE_CITYMAP_INDEX_ENTRY 16,{targetFileId}_cityMapStructure_F
            ; episode 2: after isabella encounter (dome in front of restaurant)
            MAKE_CITYMAP_INDEX_ENTRY 28,{targetFileId}_cityMapStructure_F
            ; episode 7: chako and delinquents
            MAKE_CITYMAP_INDEX_ENTRY 33,{targetFileId}_cityMapStructure_F
            ; episode 8: new year's
            MAKE_CITYMAP_INDEX_ENTRY 35,{targetFileId}_cityMapStructure_F
          MAKE_CITYMAP_INDEX_ENTRY 7,{targetFileId}_cityMapStructure_G
            ; episode 1: initial arrival in city
            MAKE_CITYMAP_INDEX_ENTRY 17,{targetFileId}_cityMapStructure_G
            ; episode 2: isabella encounter
            MAKE_CITYMAP_INDEX_ENTRY 27,{targetFileId}_cityMapStructure_G
            ; episode 7: dome in road
            MAKE_CITYMAP_INDEX_ENTRY 34,{targetFileId}_cityMapStructure_G
            ; episode 10: encounter with trio
            MAKE_CITYMAP_INDEX_ENTRY 36,{targetFileId}_cityMapStructure_G
            ; episode 4: pool lesson
            MAKE_CITYMAP_INDEX_ENTRY 81,{targetFileId}_cityMapStructure_G
            ; episode 6: sports day 1
            MAKE_CITYMAP_INDEX_ENTRY 82,{targetFileId}_cityMapStructure_G
            ; episode 6: sports day 2
            MAKE_CITYMAP_INDEX_ENTRY 86,{targetFileId}_cityMapStructure_G
            ; episode 6: intro
            MAKE_CITYMAP_INDEX_ENTRY 87,{targetFileId}_cityMapStructure_G
          MAKE_CITYMAP_INDEX_ENTRY 8,{targetFileId}_cityMapStructure_H
          MAKE_CITYMAP_INDEX_ENTRY 9,{targetFileId}_cityMapStructure_I
            ; episode 2: hooky event
            MAKE_CITYMAP_INDEX_ENTRY 24,{targetFileId}_cityMapStructure_I
          MAKE_CITYMAP_INDEX_ENTRY 10,{targetFileId}_cityMapStructure_J
            ; episode 10: trio on building
            MAKE_CITYMAP_INDEX_ENTRY 37,{targetFileId}_cityMapStructure_J
          MAKE_CITYMAP_INDEX_ENTRY 12,{targetFileId}_cityMapStructure_L
          MAKE_CITYMAP_INDEX_ENTRY 13,{targetFileId}_cityMapStructure_D
            ; episode 5: meetup at mansion
            MAKE_CITYMAP_INDEX_ENTRY 31,{targetFileId}_cityMapStructure_D
            ; episode 5: after leaving mansion
            ; (not that it matters since this screen is non-interactive)
            MAKE_CITYMAP_INDEX_ENTRY 32,{targetFileId}_cityMapStructure_D
          MAKE_CITYMAP_INDEX_ENTRY 14,{targetFileId}_cityMapStructure_K
          MAKE_CITYMAP_INDEX_END_ENTRY
          EVEN
        
        ; under "normal" conditions (no special events occurring), the
        ; following mapping is used:
        ; 
        ; A = P002
        ; B = P003
        ; C = P004
        ; D = P013
        ; E = P005
        ; F = P006
        ; G = P007
        ; H = P008
        ; I = P009
        ; J = P010
        ; K = P014
        ; L = P012
        
        ; AA
        ; AA
        {targetFileId}_cityMapStructure_A:
;           MAKE_CITYMAP_CAM_ENTRY 0,0,0x0,0x0,0x400,0x400
;           MAKE_CITYMAP_CAM_ENTRY 1,0,0x400,0x0,0x7FFF,0x400
;           MAKE_CITYMAP_CAM_ENTRY 0,1,0x0,0x400,0x400,0x7FFF
;           MAKE_CITYMAP_CAM_ENTRY 1,1,0x400,0x400,0x7FFF,0x7FFF
          MAKE_CITYMAP_CAM_ENTRIES_STD_SQUARE 0,0
          MAKE_CITYMAP_CAM_END_ENTRY
        
        ; BB
        ; BB
        {targetFileId}_cityMapStructure_B:
;           MAKE_CITYMAP_CAM_ENTRY 2,0,0x0,0x0,0x400,0x400
;           MAKE_CITYMAP_CAM_ENTRY 3,0,0x400,0x0,0x7FFF,0x400
;           MAKE_CITYMAP_CAM_ENTRY 2,1,0x0,0x400,0x400,0x7FFF
;           MAKE_CITYMAP_CAM_ENTRY 3,1,0x400,0x400,0x7FFF,0x7FFF
          MAKE_CITYMAP_CAM_ENTRIES_STD_SQUARE 2,0
          MAKE_CITYMAP_CAM_END_ENTRY
        
        ; CC
        ; CC
        {targetFileId}_cityMapStructure_C:
;           MAKE_CITYMAP_CAM_ENTRY 4,0,0x0,0x0,0x400,0x400
;           MAKE_CITYMAP_CAM_ENTRY 5,0,0x400,0x0,0x7FFF,0x400
;           MAKE_CITYMAP_CAM_ENTRY 4,1,0x0,0x400,0x400,0x7FFF
;           MAKE_CITYMAP_CAM_ENTRY 5,1,0x400,0x400,0x7FFF,0x7FFF
          MAKE_CITYMAP_CAM_ENTRIES_STD_SQUARE 4,0
          MAKE_CITYMAP_CAM_END_ENTRY
        
        {targetFileId}_cityMapStructure_E:
          MAKE_CITYMAP_CAM_ENTRIES_STD_SQUARE 0,2
          MAKE_CITYMAP_CAM_END_ENTRY
        
        {targetFileId}_cityMapStructure_F:
          MAKE_CITYMAP_CAM_ENTRIES_STD_SQUARE 2,2
          MAKE_CITYMAP_CAM_END_ENTRY
        
        {targetFileId}_cityMapStructure_G:
          MAKE_CITYMAP_CAM_ENTRIES_STD_SQUARE 4,2
          MAKE_CITYMAP_CAM_END_ENTRY
        
        {targetFileId}_cityMapStructure_H:
          MAKE_CITYMAP_CAM_ENTRIES_STD_SQUARE 0,4
          MAKE_CITYMAP_CAM_END_ENTRY
        
        {targetFileId}_cityMapStructure_I:
          MAKE_CITYMAP_CAM_ENTRIES_STD_SQUARE 2,4
          MAKE_CITYMAP_CAM_END_ENTRY
        
        ; D
        ; D
        ; D
        ; D
        {targetFileId}_cityMapStructure_D:
          MAKE_CITYMAP_CAM_ENTRY 6,0,0x0,0x0,0x7FFF,0x400
          MAKE_CITYMAP_CAM_ENTRY 6,1,0x0,0x400,0x7FFF,0x800
          MAKE_CITYMAP_CAM_ENTRY 6,2,0x0,0x800,0x7FFF,0xC00
          MAKE_CITYMAP_CAM_ENTRY 6,3,0x0,0xC00,0x7FFF,0x7FFF
          MAKE_CITYMAP_CAM_END_ENTRY
        
        ; JJ
        ; JJ
        ; JJ
        {targetFileId}_cityMapStructure_J:
          MAKE_CITYMAP_CAM_ENTRY 4,4,0x0,0x0,0x400,0x400
          MAKE_CITYMAP_CAM_ENTRY 5,4,0x400,0x0,0x7FFF,0x400
          MAKE_CITYMAP_CAM_ENTRY 4,5,0x0,0x400,0x400,0x800
          MAKE_CITYMAP_CAM_ENTRY 5,5,0x400,0x400,0x7FFF,0x800
          MAKE_CITYMAP_CAM_ENTRY 4,6,0x0,0x800,0x400,0xC00
          MAKE_CITYMAP_CAM_ENTRY 5,6,0x400,0x800,0x7FFF,0xC00
          MAKE_CITYMAP_CAM_END_ENTRY
        
        ; K
        ; K
        ; K
        {targetFileId}_cityMapStructure_K:
          MAKE_CITYMAP_CAM_ENTRY 6,4,0x0,0x0,0x7FFF,0x400
          MAKE_CITYMAP_CAM_ENTRY 6,5,0x0,0x400,0x7FFF,0x800
          MAKE_CITYMAP_CAM_ENTRY 6,6,0x0,0x800,0x7FFF,0xC00
          MAKE_CITYMAP_CAM_END_ENTRY
        
        ; LLLL
        {targetFileId}_cityMapStructure_L:
          MAKE_CITYMAP_CAM_ENTRY 0,6,0x0,0x0,0x400,0x7FFF
          MAKE_CITYMAP_CAM_ENTRY 1,6,0x400,0x0,0x800,0x7FFF
          MAKE_CITYMAP_CAM_ENTRY 2,6,0x800,0x0,0xC00,0x7FFF
          MAKE_CITYMAP_CAM_ENTRY 3,6,0xC00,0x0,0x7FFF,0x7FFF
          MAKE_CITYMAP_CAM_END_ENTRY
        
        EVEN
        
      CLOSE_FREESPACE
      
      ;===============================
      ; pressing start acts as
      ; shortcut for opening map
      ;===============================
      
      ; note that this works regardless of whether lip has her pendant
      ; and thus can cast spells; this is deliberate
      
      SECTION_OVERWRITE {targetFileId}_cityMapShortcut1,0xFFFF49B4
        jmp {targetFileId}_cityMapShortcut2
      ENDS
      
      OPEN_FREESPACE fs_{targetFileId}_fontBlock
        {targetFileId}_cityMapShortcut2:
          ; make up work
          move.w d0,0xFFFFE342.w
;           move.b 0xFFFFFBF1.w,d0
          move.b buttonsTriggered.w,d0
          
          btst #button_start_index,d0
          beq.s @startNotPressed
;             jsr {targetFileId}_openMsgWindowWithSound
            jsr {targetFileId}_openMsgWindow
            jsr {targetFileId}_mapSpellEffectHandler@externalEntry
            jsr {targetFileId}_closeMsgWindow
            jmp 0xFFFF4A00
          @startNotPressed:
          
          jmp 0xFFFF49BC
      CLOSE_FREESPACE
      
    endif
  
    ;=======================================
    ; properly display filenames
    ;=======================================
    
    SECTION_OVERWRITE {targetFileId}_filenameDisplay,0xFFFF9A5C,(0xFFFF9A9A-0xFFFF9A5C)
;       LEA      0xFFF60E,A0
;       MOVE.W   #0x7,D1
;       MOVE.W   #0x0,D2
;       MOVE.W   #0x8,D3
;       MOVEQ    #0x9,D7
;       TRAP     #0x0
;       LEA      (0x5B9A,PC) [0xFFF60E],A0
;       MOVE.W   (0x36,A0),D2
;       ADDQ.W   #1,D2
;       MOVE.W   0xDF30,D0
;       MOVE.W   0xDF32,D1
;       BSR      *+0x1CFE [0xFFB782]
;       LEA      0xFFB8B5,A0
;       MOVE.W   0xDF30,D0
;       MOVE.W   0xDF32,D1
;       BSR      *+0x1A86 [printSystemString [0xFFB51C]]
      
;       ; print string: "episode"
;       LEA 0x200FE8,A0
;       MOVE.W 0xFFDF30,D0
;       MOVE.W 0xFFDF32,D1
; ;       BSR LOAD_printSystemString_map
;       BSR LOAD_printSystemString_continue_map
;       ; check file?
;       LEA 0xFFF60E,A0
;       MOVE.W #0x7,D1
;       MOVE.W #0x0,D2
;       MOVE.W #0x8,D3
;       MOVEQ #0x9,D7
;       TRAP #0x0
;       ; print string w/ concatenation: number
;       LEA 0xFFF60E,A0
;       MOVE.W 0x36(A0),D2
;       ADDQ.W #1,D2
;       MOVE.W 0xFFDF30,D0
;       MOVE.W 0xFFDF32,D1
;       BSR 0x201834

      ; "episode"
      LEA      0xFFB8B5,A0
      MOVE.W   0xFFFFDF30.w,D0
      MOVE.W   0xFFFFDF32.w,D1
;       BSR      *+0x1A86 [printSystemString [0xFFB51C]]
      bsr {targetFileId}_printSystemString_continue_map
      ; print number with concatenation
      LEA      0xFFF60E,A0
      MOVE.W   #0x7,D1
      MOVE.W   #0x0,D2
      MOVE.W   #0x8,D3
      MOVEQ    #0x9,D7
      TRAP     #0x0
      LEA      0xFFFFF60E(PC),A0
      MOVE.W   0x36(A0),D2
      ADDQ.W   #1,D2
      MOVE.W   0xFFFFDF30.w,D0
      MOVE.W   0xFFFFDF32.w,D1
      BSR      0xFFFFB782
    ENDS
      
    ;===============================
    ; display default message for
    ; using look command when a
    ; target exists, but has no
    ; look handler
    ;===============================
    
    ; original game mysteriously just pops up an empty box rather than
    ; displaying an error message in this situation.
    ; i'd have said it was because there was no message for it...
    ; but if you use "look" when there's no target at all, you get the
    ; same error as for using "talk".
    ; i guess somebody didn't like that the message says there's
    ; "nobody there" even though there usually is if a talk handler
    ; exists. but in that case, why not stick in a different message
    ; for this situation?
    ; screw it, let's do that.
    
    SECTION_OVERWRITE {targetFileId}_fixLookInteraction1,0xFFFF82E8
      jmp {targetFileId}_fixLookInteraction2
    ENDS
    
    OPEN_FREESPACE fs_{targetFileId}_fontBlock
      {targetFileId}_fixLookInteraction2:
        bset #3,0xFFFFF60C.w
        clr.w d0
        clr.w d1
        lea {targetFileId}_noLookInteractionString,a0
        jsr {targetFileId}_printDialogueString_map
        ; wait for button press
        jsr map_waitForButtonPress
        bclr #3,0xFFFFF60C.w
        rts
        
      {targetFileId}_noLookInteractionString:
        incbin "out/script/new_interface/new_interface_lookfail.bin"
      EVEN
    CLOSE_FREESPACE
    
    ; and while i'm in a perfectionist mood, apply this to using "look"
    ; when no target is available at all.
    ; it's silly for the error to say that "no one's around" instead of
    ; "nothing's there".
    ; ...which i guess means i might as well have just redirected the
    ; above code to this branch, but too late, i already did this.
    SECTION_OVERWRITE {targetFileId}_fixEmptyLookInteraction1,0xFFFF8308
      lea {targetFileId}_noLookInteractionString,a0
    ENDS
      
    ;===============================
    ; don't clear pending
    ; interaction id after a
    ; successful interaction
    ;===============================
    
    ; as expected, this doesn't work because the game won't clear
    ; the relevant variables manually in cases where an event shouldn't
    ; be repeated (e.g. at the start of the game, when the girl who tells
    ; lip class is starting leaves)
    
;     SECTION_OVERWRITE {targetFileId}_noPendingInteractionIdClear,0xFFFF836C
;       bra.s 0xFFFF8380
;     ENDS
      
    ;=======================================================
    ; cleaner dialogue close animation
    ;=======================================================
    
    ; original game has a very glitchy transition from dialogue window
    ; to hud because they occupy the same vram space and the game can't
    ; load in the new graphics and tilemap in a single frame.
    ; to smooth this out, we overwrite the tilemap with a fixed blank tile,
    ; load in the new graphics, and only then send the updated tilemap.
    ; costs one extra frame, but i'd say it's well worth it to not show a
    ; garbled mess every single time a piece of dialogue ends.
      
    ;===============================
    ; 
    ;===============================
    
    SECTION_OVERWRITE {targetFileId}_closeMsgWinExtra1,0xFFFFA55E
      jmp {targetFileId}_closeMsgWinExtra2
    ENDS
    
    OPEN_FREESPACE fs_{targetFileId}_fontBlock
      {targetFileId}_closeMsgWinExtra2:
        ; make up work
        bclr #1,0xFFFFE5B0.w
        ; skip extra cleanup if message window not actually open
        beq.s @done
          ; top-left corner of message box interior (window border is not
          ; overwritten, so we can leave it)
          lea 0xFFFFD194+(0x80*1)+0x02.w,a1
          moveq #0x9-2,d7
          @loopOuter:
            moveq #0x13-2,d6
            movea.l a1,a2
            @loopInner:
              ; priority, palette 2, tile 0x7FF
;               move.w #(0x8000|0x4000|0x07FF),(a2)+
              ; priority, palette 2, tile 0x784 (blank white tile)
              move.w #(0x8000|0x4000|0x0784),(a2)+
              dbf d6,@loopInner
            adda.w #0x80,a1
            dbf d7,@loopOuter
          
          ; send blanked tilemap to screen before proceeding
          bset #vsyncActionFlags_bit_sendWindow,vsyncActionFlags.w
          bset #vsyncReadyFlags_bit_triggerVdpSend,vsyncReadyFlags.w
          BIOS_WAIT_FRAME
          
        @done:
        jmp 0xFFFFA564
        
      
    CLOSE_FREESPACE
      
    ;===============================
    ; also de-glitch dialogue
    ; window open
    ;===============================
    
    ; this doesn't look as bad because the graphics are overwritten with
    ; blank white tiles, but the result still takes more than a frame and
    ; is visibly "choppy".
    ; we take an extra frame to send the empty window (that the game already
    ; writes to memory but never sends) to vram.
    
    SECTION_OVERWRITE {targetFileId}_openMsgWinExtra1,0xFFFFA650
      jmp {targetFileId}_openMsgWinExtra2
    ENDS
    
    OPEN_FREESPACE fs_{targetFileId}_fontBlock
      {targetFileId}_openMsgWinExtra2:
        ; send blanked tilemap to screen before proceeding
        bset #vsyncActionFlags_bit_sendWindow,vsyncActionFlags.w
        bset #vsyncReadyFlags_bit_triggerVdpSend,vsyncReadyFlags.w
        BIOS_WAIT_FRAME
        
        ; make up work
        move.l #0x11111111,0xFFFFDF3A.w
        jmp 0xFFFFA658
    CLOSE_FREESPACE
      
    ;===============================
    ; wait for button press after
    ; all spell messages
    ;===============================
    
    ; sigh
    
    ; 20 hp recovery
    SECTION_OVERWRITE {targetFileId}_spellWaitFix1_1,0xFFFF9EFC
      jmp {targetFileId}_spellWaitFixGeneric
    ENDS
    
    ; full hp recovery
    SECTION_OVERWRITE {targetFileId}_spellWaitFix2_1,0xFFFF9F18
      jmp {targetFileId}_spellWaitFixGeneric
    ENDS
    
    ; emotion reset
    SECTION_OVERWRITE {targetFileId}_spellWaitFix3_1,0xFFFF9F52
      jmp {targetFileId}_spellWaitFixGeneric
    ENDS
    
    OPEN_FREESPACE fs_{targetFileId}_fontBlock
      {targetFileId}_spellWaitFixGeneric:
        jsr {targetFileId}_printDialogueString_map
        jmp map_waitForButtonPress
    CLOSE_FREESPACE
    
file_arrayIterator=file_arrayIterator+1
  endw
