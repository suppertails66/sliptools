

;===============================================================================
; battles
;===============================================================================
  
addBattleSpellIncludes macro
  SETVAR addBattleSpellIncludes_iterator,0
  
  while (addBattleSpellIncludes_iterator<17)
    NUM2STR addBattleSpellIncludes_iterator
    {targetFileId}_spellAbbrev_{retStr}:
      incbin "out/script/battle_new_spellabbrev/battle_spellabbrev_{retStr}.bin"
    
    INCVAR addBattleSpellIncludes_iterator
  endw
  endm

; battle_patchLipSpellCast macro base
;   SECTION_OVERWRITE {targetFileId}_battle_patchLipSpellCast_\@,\base\
;     jsr {targetFileId}_doPatchedLipSpellCast
; ;     bra.s \base\+0x44
;   ENDS
;   endm

battle_patchSpellCast macro base
  SECTION_OVERWRITE {targetFileId}_battle_patchSpellCast_\@,\base\
    jsr {targetFileId}_doPatchedSpellCast
  ENDS
  endm
  
battle_patchLipSpellCast_type2 macro base
  SECTION_OVERWRITE {targetFileId}_battle_patchLipSpellCast_type2_\@,\base\
    jsr {targetFileId}_doPatchedSpellCast_lipType2
  ENDS
  endm

battle_patchSpellCast_sloppyCodeWorkaround macro base
  SECTION_OVERWRITE {targetFileId}_battle_patchSpellCast_sloppyCodeWorkaround_\@,\base\
    jsr {targetFileId}_doPatchedSpellCast_sloppyCodeWorkaround
  ENDS
  endm

battle_patchSpellCast_sepNameParticle macro base
  SECTION_OVERWRITE {targetFileId}_battle_patchSpellCast_sepNameParticle_\@,\base\
    jsr {targetFileId}_doPatchedSpellCast_sepNameParticle
  ENDS
  endm

battle_patchSpellCast_nameSkip macro base
  SECTION_OVERWRITE {targetFileId}_battle_patchSpellCast_nameSkip_\@,\base\
    jsr {targetFileId}_doPatchedSpellCast_nameSkip
  ENDS
  endm

battle_makeDamageConvCode macro textPtr1,textPtr2,amtPtr
  PUSHREGS d0-d7/a0-a6
    ; print "took" message
    lea \textPtr1\,a0
    jsr {targetFileId}_printSystemString_type3_continue_entry
  POPREGS
  
  ; move to next line
  clr.w {targetFileId}_uniPrint_pixelX
  addi.w #16,{targetFileId}_uniPrint_pixelY
  
  ; print hundreds digit if nonzero
  tst.w d6
  beq.s @noHundreds
  @hundreds:
    ; look up corresponding string for digit
    lsl.w #2,d6
    movea.l (a1,d6.w),a0
    PUSHREGS d0-d7/a0-a6
      jsr {targetFileId}_printSystemString_type3_continue_entry
    POPREGS
    bra.s @tens
  @noHundreds:
  tst.w d5
  beq.s @noTens
  @tens:
    ; look up corresponding string for digit
    lsl.w #2,d5
    movea.l (a1,d5.w),a0
    PUSHREGS d0-d7/a0-a6
      jsr {targetFileId}_printSystemString_type3_continue_entry
    POPREGS
  @noTens:
  lsl.w #2,d7
  movea.l (a1,d7.w),a0
  jsr {targetFileId}_printSystemString_type3_continue_entry
  
  ; advance to next line and print "damage!" string
;   moveq #0,d0
;   addq.w #4,d3
;   move.w d3,d1
  lea \textPtr2\,a0
  PUSHREGS d0-d7/a0-a6
;     jsr {targetFileId}_printSystemString_type3_entry
    jsr {targetFileId}_printSystemString_type3_continue_entry
  POPREGS
  
  ; clear damage amount
  move.w #0,\amtPtr\
  rts
  endm
  
  GET_ARRAY_SIZE battleFilesArray
arraySize = retInt
file_arrayIterator = 0
  while (file_arrayIterator<arraySize)
    GET_ARRAY_ELEM_STRING battleFilesArray,\#file_arrayIterator
targetFileId equs "{retString}"
targetFileRefStr equs "F_{targetFileId}"
      
    PRINT "Assembling battle file: {targetFileId}"
    
    OPEN_FILE {targetFileRefStr}

    ;=======================================================
    ; SMP0-SMP2 are for standard battles, while SMP3 is dante's cutscene
    ; battle against the trio.
    ; as the latter lacks (or at least doesn't use) a large portion of
    ; the code we have to patch, we skip handling it here.
    ;=======================================================
    
    if (strcmp("{targetFileId}", "SMP0") || strcmp("{targetFileId}", "SMP1") || strcmp("{targetFileId}", "SMP2"))
    
    ;===============================
    ; reduced-width spell names
    ; for menus
    ;===============================
    
    if (strcmp("{targetFileId}", "SMP0"))
      SECTION_OVERWRITE {targetFileId}_battleSpellMenuTables,0x0020AD2E
    elseif (strcmp("{targetFileId}", "SMP1"))
      SECTION_OVERWRITE {targetFileId}_battleSpellMenuTables,0x0020EB68
    elseif (strcmp("{targetFileId}", "SMP2"))
      SECTION_OVERWRITE {targetFileId}_battleSpellMenuTables,0x0020C51A
    endif
      
      ; gravity alt
      dc.l {targetFileId}_spellAbbrev_0
      ; gravity wave
      dc.l {targetFileId}_spellAbbrev_1
      ; light ray
      dc.l {targetFileId}_spellAbbrev_11
      ; light arrow something destruction, i dunno, i haven't translated this
      ; one yet
      dc.l {targetFileId}_spellAbbrev_12
      ; gravity alt dupe
      dc.l {targetFileId}_spellAbbrev_0
      ; light ray dupe
      dc.l {targetFileId}_spellAbbrev_11
      ; magic defense
      dc.l {targetFileId}_spellAbbrev_13
      ; stamina rest
      dc.l {targetFileId}_spellAbbrev_14
      ; full rest
      dc.l {targetFileId}_spellAbbrev_15
    ENDS
    
    OPEN_FREESPACE fs_{targetFileId}_fontBlock
      ; has to be in a macro due to embedded while loop
      addBattleSpellIncludes
      EVEN
    CLOSE_FREESPACE
    
    ;===============================
    ; new spell cast messages
    ;===============================
    
    ; these need V-O order inverted, which requires not only shuffling
    ; the order of the strings but also adding an additional print
    ; for the punctuation.
    ; developers also went out of their way to have no structure for this
    ; and copy-pasted code repeatedly, resulting in various minor variations
    ; that have to be accounted for.
    
    OPEN_FREESPACE fs_{targetFileId}_fontBlock
;       {targetFileId}_doPatchedLipSpellCast:
;         ; "lip attacks"
; ;         if strcmp("{targetFileId}", "SMP0")
; ;           lea SMP0_strData_35,a0
; ;         elseif strcmp("{targetFileId}", "SMP1")
; ;           lea SMP1_strData_24,a0
; ;         else
; ;           lea SMP2_strData_36,a0
; ;         endif
;         movea.l (a7),a0
;         ; the string address is at exactly the return address of the call,
;         ; so no need to modify this
; ;         lea 0x00201A44-0x00201A44(a0),a0
;         movea.l 0x00201A44-0x00201A44(a0),a0
;         moveq #0,d0
;         moveq #0,d1
;         jsr {targetFileId}_printSystemString_type3_entry
;       
;         ; clear second line
;         lea {targetFileId}_lineClearString(pc),a0
;         moveq #0,d0
;         moveq #4,d1
;         jsr {targetFileId}_printSystemString_type3_entry
;         
;         ; "lip wa"
;         movea.l (a7),a0
; ;         lea 0x00201A56-0x00201A44(a0),a0
;         movea.l 0x00201A56-0x00201A44(a0),a0
;         moveq #0,d0
;         moveq #4,d1
;         jsr {targetFileId}_printSystemString_type3_entry
;         
;         ; "cast"
;         movea.l (a7),a0
;         movea.l 0x00201A7A-0x00201A44(a0),a0
; ;         moveq #0,d0
; ;         moveq #8,d1
;         jsr {targetFileId}_printSystemString_type3_continue_entry
;         
;         ; clear third line
;         lea {targetFileId}_lineClearString(pc),a0
;         moveq #0,d0
;         moveq #8,d1
;         jsr {targetFileId}_printSystemString_type3_entry
;         
;         ; spell name
;         movea.l (a7),a0
;         movea.l 0x00201A68-0x00201A44(a0),a0
;         moveq #0,d0
;         moveq #8,d1
;         jsr {targetFileId}_printSystemString_type3_entry
;         
;         ; "!"
;         lea {targetFileId}_exclamationString(pc),a0
; ;         moveq #0,d0
; ;         moveq #8,d1
;         jsr {targetFileId}_printSystemString_type3_continue_entry
;         
;         ; break call and jump to the end of the print snippet
;         movea.l (a7)+,a0
;         lea 0x00201A82-0x00201A44(a0),a0
;         jmp (a0)
        
      ; jesus christ, what a miserably misprogrammed game.
      ; rather than having completely separate logic for printing every
      ; single character's magic attacks, let's do something vaguely
      ; reasonable, like writing one routine and then providing it with
      ; different parameters depending on who's casting what!
      ; what a concept!
      
      {targetFileId}_uniSpellCastMsg:
        ; clear second line
        lea {targetFileId}_lineClearString(pc),a0
        moveq #0,d0
        move.w {targetFileId}_uniSpellCastMsg_baseLineNum,d1
        jsr {targetFileId}_printSystemString_type3_entry
        
        movea.l {targetFileId}_uniSpellCastMsg_charNamePtr,a0
        moveq #0,d0
        move.w {targetFileId}_uniSpellCastMsg_baseLineNum,d1
        jsr {targetFileId}_printSystemString_type3_entry
        
        ; "cast"
        movea.l {targetFileId}_uniSpellCastMsg_castStrPtr,a0
        jsr {targetFileId}_printSystemString_type3_continue_entry
        
        ; clear third line
        lea {targetFileId}_lineClearString(pc),a0
        moveq #0,d0
        move.w {targetFileId}_uniSpellCastMsg_baseLineNum,d1
        addq.w #4,d1
        jsr {targetFileId}_printSystemString_type3_entry
        
        ; spell name
        movea.l {targetFileId}_uniSpellCastMsg_spellNamePtr,a0
        moveq #0,d0
        move.w {targetFileId}_uniSpellCastMsg_baseLineNum,d1
        addq.w #4,d1
        jsr {targetFileId}_printSystemString_type3_entry
        
        ; "!"
        lea {targetFileId}_exclamationString(pc),a0
        jmp {targetFileId}_printSystemString_type3_continue_entry
        
      
      {targetFileId}_exclamationString:
        incbin "out/script/battle_new_misc/battle_exclamation_0.bin"
      {targetFileId}_lineClearString:
        incbin "out/script/battle_new_misc/battle_clearline_0.bin"
      {targetFileId}_castNoNameString:
        incbin "out/script/battle_new_misc/battle_castNoChar_0.bin"
      {targetFileId}_nullString:
        dc.b 0
      EVEN
      
      {targetFileId}_uniSpellCastMsg_charNamePtr:
        dc.l 0x00000000
      {targetFileId}_uniSpellCastMsg_spellNamePtr:
        dc.l 0x00000000
      {targetFileId}_uniSpellCastMsg_castStrPtr:
        dc.l 0x00000000
      {targetFileId}_uniSpellCastMsg_baseLineNum:
        dc.w 0x0000
      EVEN
      
      ;=====
      ; most common type:
      ; - base line = 4
      ; - prints one string for character name (name+particle combined),
      ;   then two strings for attack and "cast a spell" message
      ;=====
      
      {targetFileId}_doPatchedSpellCast:
        movea.l (a7),a0
        move.l 0x00201A56-0x00201A52(a0),d0
        move.l d0,{targetFileId}_uniSpellCastMsg_charNamePtr
        move.l 0x00201A68-0x00201A52(a0),d0
        move.l d0,{targetFileId}_uniSpellCastMsg_spellNamePtr
        move.l 0x00201A7A-0x00201A52(a0),d0
        move.l d0,{targetFileId}_uniSpellCastMsg_castStrPtr
        
        move.w #4,{targetFileId}_uniSpellCastMsg_baseLineNum
        
        bsr {targetFileId}_uniSpellCastMsg
        
        ; break call and jump to the end of the print snippet
        movea.l (a7)+,a0
        lea 0x00201A82-0x00201A52(a0),a0
        jmp (a0)
      
      ;=====
      ; separates character name from "wa" particle
      ;=====
      
      {targetFileId}_doPatchedSpellCast_sepNameParticle:
        movea.l (a7),a0
        move.l 0x00201982-0x0020197E(a0),d0
        move.l d0,{targetFileId}_uniSpellCastMsg_charNamePtr
        move.l 0x002019A6-0x0020197E(a0),d0
        move.l d0,{targetFileId}_uniSpellCastMsg_spellNamePtr
        move.l 0x002019B8-0x0020197E(a0),d0
        move.l d0,{targetFileId}_uniSpellCastMsg_castStrPtr
        
        move.w #4,{targetFileId}_uniSpellCastMsg_baseLineNum
        
        bsr {targetFileId}_uniSpellCastMsg
        
        ; break call and jump to the end of the print snippet
        movea.l (a7)+,a0
        lea 0x002019C0-0x0020197E(a0),a0
        jmp (a0)
      
      ;=====
      ; doesn't print character name
      ;=====
      
      {targetFileId}_doPatchedSpellCast_nameSkip:
        movea.l (a7),a0
        move.l #{targetFileId}_nullString,{targetFileId}_uniSpellCastMsg_charNamePtr
        move.l 0x002040EA-0x002040E6(a0),d0
        move.l d0,{targetFileId}_uniSpellCastMsg_spellNamePtr
        move.l #{targetFileId}_castNoNameString,{targetFileId}_uniSpellCastMsg_castStrPtr
        
        move.w #4,{targetFileId}_uniSpellCastMsg_baseLineNum
        
        bsr {targetFileId}_uniSpellCastMsg
        
        ; break call and jump to the end of the print snippet
        movea.l (a7)+,a0
        lea 0x00204104-0x002040E6(a0),a0
        jmp (a0)
      
      ;=====
      ; variant used once in SMP1 which doesn't overwrite the "lip wa"
      ; part of the last message (probably by mistake).
      ; but since that's exactly what appears in the new message, this
      ; doesn't cause an issue in the original game.
      ; we, of course, don't have that luxury.
      ; also uses moveq instead of move.w for whatever reason.
      ;=====
        
      {targetFileId}_doPatchedSpellCast_lipType2:
        ; have to hardcode this
        if (strcmp("{targetFileId}", "SMP1"))
          move.l #0x20ECCB,{targetFileId}_uniSpellCastMsg_charNamePtr
        else
          move.l #0x20C6F9,{targetFileId}_uniSpellCastMsg_charNamePtr
        endif
        
        movea.l (a7),a0
;         move.l 0x00201A56-0x00201A52(a0),d0
;         move.l d0,{targetFileId}_uniSpellCastMsg_charNamePtr
        move.l 0x00202E46-0x00202E46(a0),d0
        move.l d0,{targetFileId}_uniSpellCastMsg_spellNamePtr
        move.l 0x00202E54-0x00202E46(a0),d0
        move.l d0,{targetFileId}_uniSpellCastMsg_castStrPtr
        
        move.w #4,{targetFileId}_uniSpellCastMsg_baseLineNum
        
        bsr {targetFileId}_uniSpellCastMsg
        
        ; break call and jump to the end of the print snippet
        movea.l (a7)+,a0
        lea 0x00202E5C-0x00202E46(a0),a0
        jmp (a0)
      
      ;=====
      ; variant used once in SMP1 where the programmer didn't delete
      ; part of the copy-pasted code correctly, so the offsets are
      ; different
      ;=====
      
      {targetFileId}_doPatchedSpellCast_sloppyCodeWorkaround:
        movea.l (a7),a0
        move.l 0x002017D6-0x002017D2(a0),d0
        move.l d0,{targetFileId}_uniSpellCastMsg_charNamePtr
        move.l 0x002017F6-0x002017D2(a0),d0
        move.l d0,{targetFileId}_uniSpellCastMsg_spellNamePtr
        move.l 0x00201808-0x002017D2(a0),d0
        move.l d0,{targetFileId}_uniSpellCastMsg_castStrPtr
        
        move.w #4,{targetFileId}_uniSpellCastMsg_baseLineNum
        
        bsr {targetFileId}_uniSpellCastMsg
        
        ; break call and jump to the end of the print snippet
        movea.l (a7)+,a0
        lea 0x00201810-0x002017D2(a0),a0
        jmp (a0)
        
    CLOSE_FREESPACE
    
    if strcmp("{targetFileId}", "SMP0")
    
      ; lip
      battle_patchSpellCast 0x0020132C+14
      battle_patchSpellCast 0x002014CE+14
      battle_patchSpellCast 0x00201A4C
      battle_patchSpellCast 0x00201C52+14
      battle_patchSpellCast 0x00201E66+14
      battle_patchSpellCast 0x0020207C+14
      battle_patchSpellCast 0x00202B72+14
      battle_patchSpellCast 0x00202D54+14
      ; isabella
      battle_patchSpellCast 0x0020311E
      battle_patchSpellCast 0x00203602
      battle_patchSpellCast 0x002037EA
      battle_patchSpellCast 0x002038E8
      
      ; shorter "o tonaeta" variants
      battle_patchSpellCast 0x00201768
      battle_patchSpellCast 0x00203C98
      battle_patchSpellCast 0x00203D92
      
    elseif strcmp("{targetFileId}", "SMP1")
    
      battle_patchSpellCast 0x002015EC
      battle_patchSpellCast 0x00202A08+14
      ; probably a programmer screwup that works by accident,
      ; if it's used at all
      battle_patchLipSpellCast_type2 0x00202E40
      ; sloppy copy-paste job caused offsets to change here.
      ; more manual corrections!
      battle_patchSpellCast_sloppyCodeWorkaround 0x002017CC
      battle_patchSpellCast_sepNameParticle 0x00201978
      battle_patchSpellCast 0x00201C5C
      battle_patchSpellCast_sepNameParticle 0x002023C0
      battle_patchSpellCast_sepNameParticle 0x002025B6
      battle_patchSpellCast 0x002032C0
      battle_patchSpellCast 0x00203422
      ; and now we're skipping the character name
      battle_patchSpellCast_nameSkip 0x002040E0
      battle_patchSpellCast_nameSkip 0x00204220
      ; isabella
      battle_patchSpellCast 0x002045C0
      battle_patchSpellCast 0x00204728
      ; aname
      battle_patchSpellCast_sepNameParticle 0x00204CC8
      battle_patchSpellCast_sepNameParticle 0x00205000
      ; isabella AGAIN
      battle_patchSpellCast 0x0020527A
      battle_patchSpellCast 0x002056E8
      ; somebody
      battle_patchSpellCast_sepNameParticle 0x0020588E
      battle_patchSpellCast_sepNameParticle 0x00205A58
      
      ; shorter "o tonaeta" variants
      battle_patchSpellCast_sepNameParticle 0x00201AF2
      battle_patchSpellCast_sepNameParticle 0x0020223C
      battle_patchSpellCast 0x0020273E
      battle_patchSpellCast 0x002076F6
      battle_patchSpellCast 0x002077F6
      
    elseif strcmp("{targetFileId}", "SMP2")
    
      battle_patchSpellCast 0x002015F4
      battle_patchSpellCast 0x00201788
      battle_patchSpellCast 0x002018E2
      battle_patchSpellCast 0x00201A4A
      battle_patchSpellCast 0x002022C4
      battle_patchLipSpellCast_type2 0x00202468
      battle_patchLipSpellCast_type2 0x00202680
      battle_patchSpellCast 0x002027C8
      battle_patchSpellCast 0x00203398
      battle_patchSpellCast 0x002034D2
      battle_patchSpellCast 0x00203632
      battle_patchSpellCast 0x00203792
      battle_patchSpellCast 0x002038FA
      battle_patchSpellCast 0x00203A62
      battle_patchSpellCast 0x00203B46
      
      ; shorter "o tonaeta" variants
      battle_patchSpellCast 0x00201CAA
      battle_patchSpellCast 0x00201E58
      battle_patchSpellCast_sepNameParticle 0x00201FD2
      battle_patchSpellCast 0x002054E2
      battle_patchSpellCast 0x002055EA
    endif
    
    ;===============================
    ; new damage messages
    ;===============================
    
    ; original game manages to not even format message consistently
    ; across different battle programs!
    
    ; entering this code:
    ; - a1 = digit->string table pointer
    ; - d0 = base x
    ; - d1 = base y
    ; - d2 = backup x
    ; - d3 = backup y
    ; - d5 = tens digit
    ; - d6 = hundreds digit
    ; - d7 = ones digit
    
    if strcmp("{targetFileId}", "SMP0")
      SECTION_OVERWRITE {targetFileId}_printDamageMsg_new1,0x00204D4A
        battle_makeDamageConvCode 0x20B0E4,0x20B0EF,0x20B548
      ENDS
      
      ; remove "wa" particle prints so string position remains the same
      OVERWRITE_NOP2 0x00204E10
      OVERWRITE_NOP2 0x00204F0C
      OVERWRITE_NOP2 0x00205054
    elseif strcmp("{targetFileId}", "SMP1")
      SECTION_OVERWRITE {targetFileId}_printDamageMsg_new1,0x00209B8E
        battle_makeDamageConvCode 0x20EE24,0x20EE2F,0x20F324
      ENDS
      
      OVERWRITE_NOP2 0x00209C72
      OVERWRITE_NOP2 0x00209D9E
      OVERWRITE_NOP2 0x00209E9A
      OVERWRITE_NOP2 0x00209F90
      OVERWRITE_NOP2 0x0020A086
    elseif strcmp("{targetFileId}", "SMP2")
      SECTION_OVERWRITE {targetFileId}_printDamageMsg_new1,0x0020653C
        battle_makeDamageConvCode 0x20C7E8,0x20C7F3,0x20CB24
      ENDS
      
      OVERWRITE_NOP2 0x00206620
      OVERWRITE_NOP2 0x00206718
      OVERWRITE_NOP2 0x00206850
    endif
    
    ;===============================
    ; adjust "defeated" messages
    ;===============================
    
    if strcmp("{targetFileId}", "SMP0")
      SECTION_OVERWRITE {targetFileId}_defeated1,0x00204EB6
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
      SECTION_OVERWRITE {targetFileId}_defeated2,0x00204FAE
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
      SECTION_OVERWRITE {targetFileId}_defeated3,0x00205108
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
    elseif strcmp("{targetFileId}", "SMP1")
      SECTION_OVERWRITE {targetFileId}_defeated1,0x00209D42
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      SECTION_OVERWRITE {targetFileId}_defeated2,0x00209E40
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      SECTION_OVERWRITE {targetFileId}_defeated3,0x00209F4E
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      SECTION_OVERWRITE {targetFileId}_defeated4,0x0020A044
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      SECTION_OVERWRITE {targetFileId}_defeated5,0x0020A13A
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
    elseif strcmp("{targetFileId}", "SMP2")
      SECTION_OVERWRITE {targetFileId}_defeated1,0x002066C2
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
      SECTION_OVERWRITE {targetFileId}_defeated2,0x002067BA
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
      SECTION_OVERWRITE {targetFileId}_defeated3,0x00206904
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
    endif
    
    ;===============================
    ; recovery messages
    ;===============================
    
    if strcmp("{targetFileId}", "SMP0")
      ; isabella
      SECTION_OVERWRITE {targetFileId}_recover1,0x002018B8,(0x00201900-0x002018B8)
        ; "isabella"
        moveq #0,d0
        moveq #0,d1
        lea 0x20AECF,a0
        bsr {targetFileId}_printSystemString_battle_type3
        
        ; " recovered"
        lea 0x20AFCB,a0
        bsr {targetFileId}_printSystemString_continue_battle_type3
        
        ; "by 20"
        moveq #0,d0
        moveq #4,d1
        lea 0x20B48B,a0
        bsr {targetFileId}_printSystemString_battle_type3
        
        ; " points"
        lea 0x20AFC2,a0
        bsr {targetFileId}_printSystemString_continue_battle_type3
        
        bra.s 0x00201900
      ENDS
      
      ; lip mp full
      SECTION_OVERWRITE {targetFileId}_recover2,0x002032A6,(0x002032DC-0x002032A6)
        ; "lip"
        moveq #0,d0
        moveq #0,d1
        lea 0x20AF80,a0
        bsr {targetFileId}_printSystemString_battle_type3
        
        ; "'s MP recovered"
        lea 0x20AFE3,a0
        bsr {targetFileId}_printSystemString_continue_battle_type3
        
        ; "fully"
        moveq #0,d0
        moveq #4,d1
        lea 0x20AFD4,a0
        bsr {targetFileId}_printSystemString_battle_type3
        
        bra.s 0x002032DC
      ENDS
      
      ; lip hp 20
      SECTION_OVERWRITE {targetFileId}_recover3,0x00203D06,(0x00203D4E-0x00203D06)
        ; "lip"
        moveq #0,d0
        moveq #0,d1
        lea 0x20AF80,a0
        bsr {targetFileId}_printSystemString_battle_type3
        
        ; "'s HP recovered"
        lea 0x20AFEA,a0
        bsr {targetFileId}_printSystemString_continue_battle_type3
        
        ; "by 20"
        moveq #0,d0
        moveq #4,d1
        lea 0x20B48B,a0
        bsr {targetFileId}_printSystemString_battle_type3
        
        ; " points"
        ; (this is actually "recovered completely" in the original game,
        ; probably a bug)
        lea 0x20AFC2,a0
        bsr {targetFileId}_printSystemString_continue_battle_type3
        
        bra.s 0x00203D4E
      ENDS
      
      ; lip hp full
      SECTION_OVERWRITE {targetFileId}_recover4,0x00203E00,(0x00203E36-0x00203E00)
        ; "lip"
        moveq #0,d0
        moveq #0,d1
        lea 0x20AF80,a0
        bsr {targetFileId}_printSystemString_battle_type3
        
        ; "'s HP recovered"
        lea 0x20AFEA,a0
        bsr {targetFileId}_printSystemString_continue_battle_type3
        
        ; "completely"
        moveq #0,d0
        moveq #4,d1
        lea 0x20AFD4,a0
        bsr {targetFileId}_printSystemString_battle_type3
        
        bra.s 0x00203E36
      ENDS
    elseif strcmp("{targetFileId}", "SMP1")
      
      ; lip mp full
      SECTION_OVERWRITE {targetFileId}_recover1,0x00205EA0,(0x00205ED2-0x00205EA0)
        ; "lip"
        moveq #0,d0
        moveq #0,d1
        lea 0x20ECCB,a0
        bsr {targetFileId}_printSystemString_battle_type3_alt
        
        ; "'s MP recovered"
        lea 0x20ED10,a0
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
        
        ; "fully"
        moveq #0,d0
        moveq #4,d1
        lea 0x20ED01,a0
        bsr {targetFileId}_printSystemString_battle_type3_alt
        
        bra.s 0x00205ED6
      ENDS
      
      ; lip hp full
      SECTION_OVERWRITE {targetFileId}_recover2,0x00207868,(0x0020789E-0x00207868)
        ; "lip"
        moveq #0,d0
        moveq #0,d1
        lea 0x20ECCB,a0
        bsr {targetFileId}_printSystemString_battle_type3_alt
        
        ; "'s HP recovered"
        lea 0x20ED17,a0
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
        
        ; "completely"
        moveq #0,d0
        moveq #4,d1
        lea 0x20ED01,a0
        bsr {targetFileId}_printSystemString_battle_type3_alt
        
        bra.s 0x0020789E
      ENDS
      
      ; jinroku hp 20
      SECTION_OVERWRITE {targetFileId}_recover3,0x0020234A,(0x002023A4-0x0020234A)
        ; "jinroku"
        moveq #0,d0
        moveq #0,d1
        lea 0x20EBE6,a0
        bsr {targetFileId}_printSystemString_battle_type3_alt
        
        bsr.s {targetFileId}_recovery_sub
        
        bra.s 0x002023A4
        
        {targetFileId}_recovery_sub:
        ; " recovered"
        lea 0x20ECF8,a0
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
        
        ; "by 20"
        moveq #0,d0
        moveq #4,d1
        lea 0x20F23E,a0
        bsr {targetFileId}_printSystemString_battle_type3_alt
        
        ; " points"
        lea 0x20ECEF,a0
        bra {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      
      ; hp 20
      SECTION_OVERWRITE {targetFileId}_recover4,0x00202506,(0x00202560-0x00202506)
        ; ""
        moveq #0,d0
        moveq #0,d1
        lea 0x20EBDC,a0
        bsr {targetFileId}_printSystemString_battle_type3_alt
        
        jsr {targetFileId}_recovery_sub
        
        bra.s 0x00202560
      ENDS
      
      ; hp 20
      SECTION_OVERWRITE {targetFileId}_recover5,0x002026C8,(0x00202722-0x002026C8)
        ; ""
        moveq #0,d0
        moveq #0,d1
        lea 0x20EBE1,a0
        bsr {targetFileId}_printSystemString_battle_type3_alt
        
        jsr {targetFileId}_recovery_sub
        
        bra.s 0x00202722
      ENDS
      
      ; isabella hp 20
      SECTION_OVERWRITE {targetFileId}_recover6,0x00202892,(0x002028DA-0x00202892)
        ; ""
        moveq #0,d0
        moveq #0,d1
        lea 0x20EC4C,a0
        bsr {targetFileId}_printSystemString_battle_type3_alt
        
        jsr {targetFileId}_recovery_sub
        
        bra.s 0x002028DA
      ENDS
      
      ; lip hp 20
      SECTION_OVERWRITE {targetFileId}_recover7,0x00207768,(0x002077AC-0x00207768)
        ; "lip"
        moveq #0,d0
        moveq #0,d1
        lea 0x20ECCB,a0
        bsr {targetFileId}_printSystemString_battle_type3_alt
        
        jsr {targetFileId}_recovery_sub
        
        bra.s 0x002077AC
      ENDS
    elseif strcmp("{targetFileId}", "SMP2")
      
      ; lip mp full
      SECTION_OVERWRITE {targetFileId}_recover1,0x00204A44,(0x00204A7A-0x00204A44)
        ; "lip"
        moveq #0,d0
        moveq #0,d1
        lea 0x20C6F9,a0
        bsr {targetFileId}_printSystemString_battle_type3
        
        ; "'s MP recovered"
        lea 0x20C73E,a0
        bsr {targetFileId}_printSystemString_continue_battle_type3
        
        ; "fully"
        moveq #0,d0
        moveq #4,d1
        lea 0x20C72F,a0
        bsr {targetFileId}_printSystemString_battle_type3
        
        bra.s 0x00204A7A
      ENDS
      
      ; lip hp full
      SECTION_OVERWRITE {targetFileId}_recover2,0x0020565C,(0x00205692-0x0020565C)
        ; "lip"
        moveq #0,d0
        moveq #0,d1
        lea 0x20C6F9,a0
        bsr {targetFileId}_printSystemString_battle_type3
        
        ; "'s HP recovered"
        lea 0x20C745,a0
        bsr {targetFileId}_printSystemString_continue_battle_type3
        
        ; "completely"
        moveq #0,d0
        moveq #4,d1
        lea 0x20C72F,a0
        bsr {targetFileId}_printSystemString_battle_type3
        
        bra.s 0x00205692
      ENDS
      
      ; hp 20
      SECTION_OVERWRITE {targetFileId}_recover3,0x00201E02,(0x00201E4A-0x00201E02)
        ; ""
        moveq #0,d0
        moveq #0,d1
        lea 0x20C619,a0
        bsr {targetFileId}_printSystemString_battle_type3
        
        bsr.s {targetFileId}_recovery_sub
        
        bra.s 0x00201E4A
        
        {targetFileId}_recovery_sub:
        ; " recovered"
        lea 0x20C726,a0
        bsr {targetFileId}_printSystemString_continue_battle_type3
        
        ; "by 20"
        moveq #0,d0
        moveq #4,d1
        lea 0x20CA49,a0
        bsr {targetFileId}_printSystemString_battle_type3
        
        ; " points"
        lea 0x20C71D,a0
        bra {targetFileId}_printSystemString_continue_battle_type3
      ENDS
      
      ; hp 20
      SECTION_OVERWRITE {targetFileId}_recover4,0x00201F66,(0x00201FAE-0x00201F66)
        ; ""
        moveq #0,d0
        moveq #0,d1
        lea 0x20C635,a0
        bsr {targetFileId}_printSystemString_battle_type3
        
        jsr {targetFileId}_recovery_sub
        
        bra.s 0x00201FAE
      ENDS
      
      ; hp 20
      SECTION_OVERWRITE {targetFileId}_recover5,0x0020213C,(0x00202184-0x0020213C)
        ; ""
        moveq #0,d0
        moveq #0,d1
        lea 0x20C619,a0
        bsr {targetFileId}_printSystemString_battle_type3
        
        jsr {targetFileId}_recovery_sub
        
        bra.s 0x00202184
      ENDS
      
      ; lip hp 20
      SECTION_OVERWRITE {targetFileId}_recover6,0x00205554,(0x00205598-0x00205554)
        ; "lip"
        moveq #0,d0
        moveq #0,d1
        lea 0x20C6F9,a0
        bsr {targetFileId}_printSystemString_battle_type3
        
        jsr {targetFileId}_recovery_sub
        
        bra.s 0x00205598
      ENDS
    endif
    
    ;===============================
    ; "took no damage"
    ;===============================
    
    if strcmp("{targetFileId}", "SMP0")
      SECTION_OVERWRITE {targetFileId}_noDamage1,0x00202F8E
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
      SECTION_OVERWRITE {targetFileId}_noDamage2,0x002037BA
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
      SECTION_OVERWRITE {targetFileId}_noDamage3,0x00204E5E
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
      SECTION_OVERWRITE {targetFileId}_noDamage4,0x00204F5A
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
      SECTION_OVERWRITE {targetFileId}_noDamage5,0x002050B4
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
      
;       SECTION_OVERWRITE {targetFileId}_noDamage1_2,0x00202F8E+14
;         bsr {targetFileId}_printSystemString_continue_battle_type3
;       ENDS
;       SECTION_OVERWRITE {targetFileId}_noDamage2_2,0x002037BA+14
;         bsr {targetFileId}_printSystemString_continue_battle_type3
;       ENDS
;       SECTION_OVERWRITE {targetFileId}_noDamage3_2,0x00204E5E+14
;         bsr {targetFileId}_printSystemString_continue_battle_type3
;       ENDS
;       SECTION_OVERWRITE {targetFileId}_noDamage4_2,0x00204F5A+14
;         bsr {targetFileId}_printSystemString_continue_battle_type3
;       ENDS
;       SECTION_OVERWRITE {targetFileId}_noDamage5_2,0x002050B4+14
;         bsr {targetFileId}_printSystemString_continue_battle_type3
;       ENDS
    elseif strcmp("{targetFileId}", "SMP1")
      SECTION_OVERWRITE {targetFileId}_noDamage1,0x00209CC0
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      SECTION_OVERWRITE {targetFileId}_noDamage2,0x00209DEC
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      SECTION_OVERWRITE {targetFileId}_noDamage3,0x00209EFA
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      SECTION_OVERWRITE {targetFileId}_noDamage4,0x00209FF0
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      SECTION_OVERWRITE {targetFileId}_noDamage5,0x0020A0E6
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      
;       SECTION_OVERWRITE {targetFileId}_noDamage1_2,0x00209CC0+14
;         bsr {targetFileId}_printSystemString_continue_battle_type3_alt
;       ENDS
;       SECTION_OVERWRITE {targetFileId}_noDamage2_2,0x00209DEC+14
;         bsr {targetFileId}_printSystemString_continue_battle_type3_alt
;       ENDS
      SECTION_OVERWRITE {targetFileId}_noDamage3_2,0x00209EFA-18
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      SECTION_OVERWRITE {targetFileId}_noDamage4_2,0x00209FF0-18
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      SECTION_OVERWRITE {targetFileId}_noDamage5_2,0x0020A0E6-18
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      
      ; pretty sure this one is broken and they only get away with it because
      ; lip ALWAYS takes damage in these battles, but whatever
      SECTION_OVERWRITE {targetFileId}_noDamage6,0x00207B92
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
    elseif strcmp("{targetFileId}", "SMP2")
      SECTION_OVERWRITE {targetFileId}_noDamage1,0x0020666E
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
      SECTION_OVERWRITE {targetFileId}_noDamage2,0x00206766
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
      SECTION_OVERWRITE {targetFileId}_noDamage3,0x002068B0
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
      
;       SECTION_OVERWRITE {targetFileId}_noDamage1_2,0x0020665C-18
;         bsr {targetFileId}_printSystemString_continue_battle_type3
;       ENDS
;       SECTION_OVERWRITE {targetFileId}_noDamage2_2,0x00206754-18
;         bsr {targetFileId}_printSystemString_continue_battle_type3
;       ENDS
      ; no "wa"
      SECTION_OVERWRITE {targetFileId}_noDamage3_2,0x0020689E
;         bsr {targetFileId}_printSystemString_continue_battle_type3
        nop
        nop
      ENDS
    endif
    
    ;===============================
    ; "couldn't escape"
    ;===============================
    
    if strcmp("{targetFileId}", "SMP0")
      SECTION_OVERWRITE {targetFileId}_noEscape1,0x00204078
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
    elseif strcmp("{targetFileId}", "SMP1")
      SECTION_OVERWRITE {targetFileId}_noEscape1,0x00207D8E
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
    elseif strcmp("{targetFileId}", "SMP2")
      SECTION_OVERWRITE {targetFileId}_noEscape1,0x002058EE
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
    endif
    
    ;===============================
    ; "became paralyzed"
    ;===============================
    
    if strcmp("{targetFileId}", "SMP0")
      
    elseif strcmp("{targetFileId}", "SMP1")
      SECTION_OVERWRITE {targetFileId}_becameParalyzed1,0x002037AC
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      SECTION_OVERWRITE {targetFileId}_becameParalyzed2,0x00203854
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      SECTION_OVERWRITE {targetFileId}_becameParalyzed3,0x002038FC
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      SECTION_OVERWRITE {targetFileId}_becameParalyzed4,0x00204B24
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      SECTION_OVERWRITE {targetFileId}_becameParalyzed5,0x00204BE6
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      SECTION_OVERWRITE {targetFileId}_becameParalyzed6,0x00204CA8
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
    elseif strcmp("{targetFileId}", "SMP2")
      
    endif
    
    ;===============================
    ; "can't move"
    ;===============================
    
    if strcmp("{targetFileId}", "SMP0")
      
    elseif strcmp("{targetFileId}", "SMP1")
      SECTION_OVERWRITE {targetFileId}_cantMove1,0x002074A6
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      SECTION_OVERWRITE {targetFileId}_cantMove2,0x0020753A
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      SECTION_OVERWRITE {targetFileId}_cantMove3,0x002075E2
        bsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      
      ; don't insert "wa"
      SECTION_OVERWRITE {targetFileId}_cantMove1_2,0x002074A6-18
        nop
        nop
      ENDS
      SECTION_OVERWRITE {targetFileId}_cantMove2_2,0x0020753A-18
        nop
        nop
      ENDS
      SECTION_OVERWRITE {targetFileId}_cantMove3_2,0x002075E2-18
        nop
        nop
      ENDS
    elseif strcmp("{targetFileId}", "SMP2")
      
    endif
    
    ;=======================================================
    endif ; the remaining sections apply to SMP3 as well
    ;=======================================================
    
    ;===============================
    ; battle intros
    ;===============================
    
    if strcmp("{targetFileId}", "SMP0")
      SECTION_OVERWRITE {targetFileId}_intro1,0x002001C6
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
      SECTION_OVERWRITE {targetFileId}_intro2,0x002001E8
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
      SECTION_OVERWRITE {targetFileId}_intro3,0x00200210
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
    elseif strcmp("{targetFileId}", "SMP1")
      SECTION_OVERWRITE {targetFileId}_intro1,0x002088AE
        jsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      SECTION_OVERWRITE {targetFileId}_intro2,0x002088C2
        jsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      ; positioning of " VS "
      SECTION_OVERWRITE {targetFileId}_intro3,0x002088C8
        move.w #0+12,d0
        move.w #4,d1
      ENDS
      SECTION_OVERWRITE {targetFileId}_intro4,0x002088EA
        jsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      
      SECTION_OVERWRITE {targetFileId}_intro5,0x00208916
        jsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
      SECTION_OVERWRITE {targetFileId}_intro6,0x0020892A
        jsr {targetFileId}_printSystemString_continue_battle_type3_alt
      ENDS
    elseif strcmp("{targetFileId}", "SMP2")
      SECTION_OVERWRITE {targetFileId}_intro1,0x002001DE
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
      SECTION_OVERWRITE {targetFileId}_intro2,0x00200200
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
      SECTION_OVERWRITE {targetFileId}_intro3,0x00200216
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
    elseif strcmp("{targetFileId}", "SMP3")
      SECTION_OVERWRITE {targetFileId}_intro1,0x00200178
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
      SECTION_OVERWRITE {targetFileId}_intro2,0x0020018A
        bsr {targetFileId}_printSystemString_continue_battle_type3
      ENDS
    endif
    
    ;===============================
    ; use new spell buttons
    ;===============================
    
    if (strcmp("{targetFileId}", "SMP0"))
SMP0_battleButtonInjectPoint equ 0x0020472E
SMP0_decmpBuf equ 0x220322
    elseif (strcmp("{targetFileId}", "SMP1"))
SMP1_battleButtonInjectPoint equ 0x00208220
SMP1_decmpBuf equ 0x22993C
    elseif (strcmp("{targetFileId}", "SMP2"))
SMP2_battleButtonInjectPoint equ 0x00205E8A
SMP2_decmpBuf equ 0x223CA0
    elseif (strcmp("{targetFileId}", "SMP3"))
SMP3_battleButtonInjectPoint equ 0x00201A32
SMP3_decmpBuf equ 0x22FDE4
    endif
    
    SECTION_OVERWRITE {targetFileId}_injectBattleButtons1,{targetFileId}_battleButtonInjectPoint
      jsr {targetFileId}_injectBattleButtons2
    ENDS
    
    OPEN_FREESPACE fs_{targetFileId}_fontBlock
      {targetFileId}_injectBattleButtons2:
        lea {targetFileId}_battleButtonsGrp,a0
        lea {targetFileId}_decmpBuf+(0xA3*vdp_patternSize),a1
        move.w #(({targetFileId}_battleButtonsGrp_end-{targetFileId}_battleButtonsGrp)/4)-1,d0
        @loop:
          move.l (a0)+,(a1)+
          dbf d0,@loop
        
        ; make up work
        lea {targetFileId}_decmpBuf,a1
        rts
      
      INCBIN_WITH_LABELS "out/rsrc/battle_buttons_grp.bin",{targetFileId}_battleButtonsGrp
    CLOSE_FREESPACE
    
file_arrayIterator=file_arrayIterator+1
  endw
