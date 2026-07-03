
;===============================================================================
; debug
;===============================================================================

; skip opening logo and title screen
; also required for pretty much all the "boot to X" options to work.
DEBUG_BOOT_TO_MENU equ 0

; gameplay speedups
DEBUG_FAST_WALK equ 0
; skip the LSD* scenes between certain episodes
DEBUG_SKIP_MINISCENES equ 0

; episode to launch when a new game is started.
; 0 to disable; 1 = episode 1, 2 = episode 2, etc.
; NOTE: requires DEBUG_BOOT_TO_MENU to also be enabled.
; NOTE: also, this really doesn't work at all. the flags apparently
; aren't set up properly and the game constantly tries to put you
; back in the episode 1 events.
; good enough for checking the episode title cards, at least...
; though you might as well just edit the number directly in memory.
DEBUG_STARTING_EPISODE_NUM equ 0
; lip's evaluation points when new game is started (0 = disabled)
DEBUG_STARTING_EVAL_POINTS equ 0

DEBUG_STARTING_MAGIC_LEVEL equ 0
DEBUG_STARTING_HP equ 0
DEBUG_STARTING_MP equ 0


; cutscene test (V000-V008)
DEBUG_BOOT_TO_SCENE equ 0
; - 0 = lip in throne room
; - 1 = gym uniform eyecatch
; - 2 = isabella intro
; - 3 = isabella at pool
; - 4 = standard eyecatch
; - 5 = human world ending
; - 6 = magic world ending
; - 7 = game end credits
; - 8 = episode ending
DEBUG_SCENE_NUM equ 0

DEBUG_BOOT_TO_BATTLE equ 0
; determines battle file (SMP0-3)
DEBUG_BATTLE_NUM equ 0
; determines sub-battle of main battle:
; - SMP0:
;   - 0 = isabella
;   - 1 = flasher
; - SMP1:
;   - 6 = trio vs lip
;   - 7 = trio vs lip+isabella
;   - 8 = trio vs lip 2?
;   - 9 = trio vs lip 3??
;   - 10 = trio vs lip+isabella 2?
; - SMP2:
;   - 3 = vs isabella (casual)
;   - 4? = vs isabella (dress)
;   - 5 = vs lavar
; - SMP3 = n/a
DEBUG_BATTLE_SUBNUM equ 0

DEBUG_NEW_GAME_DEV_ROOM equ 0

DEBUG_BOOT_TO_TALK equ 0
DEBUG_TALK_NUM equ 1

DEBUG_SHOW_MAP_NUM equ 0

;===============================================================================
; other build flags
;===============================================================================

INTERFACE_ENHANCEMENTS_ON equ 1
CITYMAP_ON equ 1
QUICK_FADES_ON equ 1

  if CITYMAP_ON
; NOTE: not sign-extended
cityMapPortraitId equ 0xFFFF
  endif

;===============================================================================
; global includes
;===============================================================================

  include "asm/system/md.inc"
  include "asm/system/mcd.inc"

;===============================================================================
; global variables
;===============================================================================

global_objBase = 0
global_org = 0

global_sectionIsOpen = 0
global_freespaceIsOpen = 0
global_currentFileName equs " "
global_currentSectionName equs " "
global_currentSectionSize = -1
global_currentSectionOrga = -1
global_currentFreespaceName equs " "

global_currentFreespace_usingAltBase = 0
global_currentFreespace_oldBase = 0

*global_oldFileName equs " "
global_oldOpenFileRefName equs " "
global_oldSectionName equs " "
global_oldSectionOrga = -1
global_oldPc = 0
global_sectionSaved = 0

global_currentOpenFileRefName equs " "

global_regListStackSize = 0

;===============================================================================
; macro hell
;===============================================================================

  include "asm/generic/macros.inc"

;===============================================================================
; include auto-generated files
;===============================================================================

  include "asm/gen/cutscenes.inc"
  include "asm/gen/eptitle.inc"
  include "asm/gen/printing.inc"
  include "asm/gen/printing2.inc"
  include "asm/gen/printing3.inc"
  include "asm/gen/mapprog.inc"
  include "asm/gen/talk.inc"

;===============================================================================
; game-specific globals
;===============================================================================

;=======================================
; constants
;=======================================

button_start equ 0x80
button_c equ 0x40
button_a equ 0x20
button_b equ 0x10
button_right equ 0x08
button_left equ 0x04
button_down equ 0x02
button_up equ 0x01

button_start_index equ 7
; OOPS: i labeled A and C backwards here because i apparently can't keep
; track of my own controller's button assignments. 6 is A, 5 is C.
; the hack is already done and i have no desire to risk breaking something
; by trying to reverse this now, so i'm just going to live with it.
button_c_index equ 6
button_a_index equ 5
button_b_index equ 4
button_right_index equ 3
button_left_index equ 2
button_down_index equ 1
button_up_index equ 0

fontBlockSize equ 0xE850
; TEST: just for shoving the new stuff into a less-commonly-used area of the
; font for testing the game without the translation and with minimal corrupt
; graphics
; reservedFontBlockArea equ 0xE750
reservedFontBlockArea equ 0

  if (DEBUG_STARTING_HP != 0)
lip_startingHp equ DEBUG_STARTING_HP
  else
lip_startingHp equ 0x32
  endif
  
  if (DEBUG_STARTING_MP != 0)
lip_startingMp equ DEBUG_STARTING_MP
  else
lip_startingMp equ 0xA
  endif
  
; default walk speed = slow
;defaultWalkSpeed equ 1
; default walk speed = normal
defaultWalkSpeed equ 2
; default text speed = normal
defaultTextSpeed equ 1

;=======================================
; variables
;=======================================

playerWalkSpeed equ 0xFFFFE45C
camXPos equ 0xFFFFE45E
camYPos equ 0xFFFFE460
; NOTE: camera-relative
playerXPos equ 0xFFFFE76A
playerYPos equ 0xFFFFE774
pendingInteractionId equ 0xFFFFE7C6

; NOTE: not initialized by game; is expected to be zero-initialized by
; bios boot process
lipEvalPoints equ 0xFFFFF80E
isabellaEvalPoints equ 0xFFFFF810
episodeNum equ 0xFFFFF81E
magicLevel equ 0xFFFFF830
; just including this for documentation purposes (found it by accident while
; making the game compatible with the us bios's booter).
; if nonzero, talk mode and battles are skipped.
; this is not initialized by the game, so it inherits whatever value the
; standard bios boot procedure gives it...which, if the game is ported to the
; us booter unchanged, is nonzero.
debug_noTalkOrBattleFlag equ 0xFFFFF846

paletteTablePointer equ 0xFFFFFB98
paletteTableSize equ 0xFFFFFBA8

vdpShad_modeReg1 equ 0xFFFFFBB7

planeASrc equ 0xFFFFFB80
planeBSrc equ 0xFFFFFB84
; plane A size in words
planeASize equ 0xFFFFFB9C
; plane B size in words
planeBSize equ 0xFFFFFB9E
planeADst equ 0xFFFFFBAA
planeBDst equ 0xFFFFFBAC

buttonsPressed equ 0xFFFFFBF0
buttonsTriggered equ 0xFFFFFBF1

vsyncReadyFlags equ 0xFFFFFC01
vsyncReadyFlags_bit_triggerVdpSend equ 3
; bit 3 = send sprite table
vsyncActionFlags equ 0xFFFFFC02
vsyncActionFlags_bit_sendPlaneA equ 0
vsyncActionFlags_bit_sendPlaneB equ 1
vsyncActionFlags_bit_sendWindow equ 2
vsyncActionFlags_bit_sendSpriteTable equ 3
vsyncActionFlags_bit_sendPalettes equ 4

;===============================================================================
; game-specific macros
;===============================================================================

;=======================================
; bios functions
;=======================================

; d0 = target vram addr
BIOS_SET_VRAM_WRITE_ADDR macro
  moveq #2,d7
  trap #0
  endm

BIOS_WAIT_FRAME macro
  moveq #5,d7
  trap #0
  endm

BIOS_WAIT_FOR_SCPU macro
  moveq #0xB,d7
  trap #0
  endm

;=======================================
; map names
;=======================================

GET_MAP_NUMSTR macro mapNum
; GET_ARRAY_SIZE mapNumsArray
;   ASSERT (mapNum<retInt)
  GET_ARRAY_ELEM_STRING mapNumsArray,mapNum
  endm

GET_MAP_DATAFILE_NAME macro mapNum
tempint1 = mapNum
;   PRINTVAR tempint1
  GET_ARRAY_ELEM_STRING mapNumsArray,\#tempint1
tempstr1 equs "M{retString}"
retString equs "{tempstr1}"
  endm

GET_MAP_PROGFILE_NAME macro mapNum
tempint1 = mapNum
  GET_ARRAY_ELEM_STRING mapNumsArray,\#tempint1
tempstr1 equs "P{retString}"
retString equs "{tempstr1}"
  endm

;===============================================================================
; file-related defines (needed for file registry)
;===============================================================================

;===============================================================================
; file registry
;===============================================================================
  
  REGISTER_FILE SYSAREA,gen?ssysarea?pbin,0x0
  ; WARNING: load address differs if us bios is used.
  ; use relative addressing only.
;   REGISTER_FILE SYSAREA_mcpu,files_pseudo?ssysarea_mcpu,0xFFFF0000
  REGISTER_FILE SYSAREA_mcpu,files_pseudo?ssysarea_mcpu,0xFFFF0156
  REGISTER_FILE SYSAREA_scpu,files_pseudo?ssysarea_scpu,0x6000
  REGISTER_FILE SYSAREA_sysid,files_pseudo?ssysarea_sysid,0x0
  REGISTER_FILE SYSAREA_discid,files_pseudo?ssysarea_discid,0x0
  
  include "asm/inc/filesys/file_registry.inc"
  
  include "asm/inc/filesys/array_mapnums.inc"
  
  include "asm/inc/filesys/filearray_battle.inc"
  include "asm/inc/filesys/filearray_cutscene.inc"
  include "asm/inc/filesys/filearray_eptitle.inc"
  include "asm/inc/filesys/filearray_printing.inc"
  include "asm/inc/filesys/filearray_mapdata.inc"
  include "asm/inc/filesys/filearray_mapprog.inc"
  include "asm/inc/filesys/filearray_need_text_patch.inc"
  include "asm/inc/filesys/filearray_serialize.inc"
  include "asm/inc/filesys/filearray_talk.inc"
  
  ;================================
  ; 
  ;================================
  
  OPEN_FILE SYSAREA_scpu
  ; loaded TOC data goes through 0x7DF8.
  ; leave room for one more file in case it's needed, and free the
  ; remaining space up until the variable area.
  MAKE_FREESPACE fs_SYSAREA_scpu_eof,0x7E04,(0x7E4A-0x7E04)
  
  ;================================
  ; generate pseudo-files for map fonts.
  ; maps store their font in the M*** files that are loaded to PRAM,
  ; but copy it (alongside various other resources) to word ram for access;
  ; thus, the "load" address within the file differs from the memory
  ; location where the file will actually be used.
  ; 
  ; to deal with this, we output content destined for the font
  ; block to pseudo-files (with origin set to the final load address) on
  ; the first pass, then overwrite the physical font with an INCBIN
  ; of the pseudo-file on subsequent passes.
  ;================================
  
  ; WARNING: it appears that these are NOT guaranteed to be loaded
  ; at absolutely all times, though at a glance, it looks like they're
  ; only unloaded when the game needs to temporarily run some other module
  ; and then restore the map (e.g. for cutscenes?).
  ; so, don't put e.g. modifications to vsync handler here.
  
  GET_ARRAY_SIZE mapNumsArray
arraySize = retInt
file_arrayIterator = 0
  while (file_arrayIterator<arraySize)
;     GET_ARRAY_ELEM_STRING mapNumsArray,\#file_arrayIterator
    GET_MAP_PROGFILE_NAME \#file_arrayIterator
targetMapProgName equs "{retString}"
    GET_MAP_DATAFILE_NAME \#file_arrayIterator
targetMapDataName equs "{retString}"
; targetFileId equs "{retString}"
; targetFileRefStr equs "F_{targetFileId}"
targetFontBlockName equs "{targetMapProgName}_fontBlock"

    REGISTER_FILE {targetFontBlockName},files_pseudo?s{targetFontBlockName},0x228000+reservedFontBlockArea
    OPEN_FILE {targetFontBlockName}
    
    ; ensure a file exists for use in future passes
    if (PASS==1)
      SECTION_OUTPUT {targetFontBlockName}_fontPseudoInitDummy,0x228000+reservedFontBlockArea
  ;       nop
;         rept fontBlockSize
;           dc.b 0
;         endr
        ; must contain some sort of content for the file to actually be created
        dc.b 0,0
      ENDS
    endif
    
    MAKE_FREESPACE fs_{targetFontBlockName},0x228000+reservedFontBlockArea,fontBlockSize-reservedFontBlockArea
    
;     OPEN_FREESPACE fs_{targetFontBlockName}
;       nop
;     CLOSE_FREESPACE
      
;     OPEN_FILE {targetFileRefStr}
    
file_arrayIterator=file_arrayIterator+1
  endw
  
  ;================================
  ; create font block freespace for everything containing a font
  ;================================
  
  GET_ARRAY_SIZE printingFilesArray
arraySize = retInt
file_arrayIterator = 0
  while (file_arrayIterator<arraySize)
    GET_ARRAY_ELEM_STRING printingFilesArray,\#file_arrayIterator
targetFileId equs "{retString}"
targetFileRefStr equs "F_{targetFileId}"
    
    OPEN_FILE {targetFileRefStr}
    if def({targetFileId}_fontBlock)
      MAKE_FREESPACE fs_{targetFileId}_fontBlock,{targetFileId}_fontBlock+reservedFontBlockArea,fontBlockSize-reservedFontBlockArea
    endif
    
file_arrayIterator=file_arrayIterator+1
  endw
  
  OPEN_FILE F_OP01
  MAKE_FREESPACE fs_OP01_eof,0x236500,(0x240000-0x236500)
  
  OPEN_FILE F_OP02
  ; we have at least this much EOF space available
;   MAKE_FREESPACE fs_OP02_eof,0x23D73E,0x28C2
  ; and probably more like this
  MAKE_FREESPACE fs_OP02_eof,0x23AB00,0x5500

  OPEN_FILE F_V000
  MAKE_FREESPACE fs_V000_eof,0x0023E4CE,(0x00240000-0x0023E4CE)
  OPEN_FILE F_V001
  MAKE_FREESPACE fs_V001_eof,0x00224316,(0x00240000-0x00224316)
  OPEN_FILE F_V002
  MAKE_FREESPACE fs_V002_eof,0x0023C01C,(0x00240000-0x0023C01C)
  OPEN_FILE F_V003
  MAKE_FREESPACE fs_V003_eof,0x00229DFA,(0x00240000-0x00229DFA)
  OPEN_FILE F_V004
  MAKE_FREESPACE fs_V004_eof,0x002248D6,(0x00240000-0x002248D6)
  OPEN_FILE F_V005
  MAKE_FREESPACE fs_V005_eof,0x0023C098,(0x00240000-0x0023C098)
  OPEN_FILE F_V006
  MAKE_FREESPACE fs_V006_eof,0x0022BC68,(0x00240000-0x0022BC68)
  OPEN_FILE F_V007
  MAKE_FREESPACE fs_V007_eof,0x00229800,(0x00238000-0x00229800)
  MAKE_FREESPACE fs_V007_eof2,0x0023CB00,(0x00240000-0x0023CB00)
  OPEN_FILE F_V008
  MAKE_FREESPACE fs_V008_eof,0x0023BF80,(0x00240000-0x0023BF80)
;   MAKE_FREESPACE fs_DEE2_eof,0x0023A01C,(0x00240000-0x0023A01C)
;   MAKE_FREESPACE fs_DEE3_eof,0x002219C0,(0x00240000-0x002219C0)
  ; due to the odd loading sequence for these V002 subprograms,
  ; DEE2 cannot be larger than 0x3C000 bytes (the position of the
  ; loader code in V002), and DEE3 cannot be larger than
  ; 0x23A01C bytes (the position of the loader code in DEE2)
  OPEN_FILE F_DEE2
  MAKE_FREESPACE fs_DEE2_eof,0x0023A01C,(0x0023C000-0x0023A01C)
  OPEN_FILE F_DEE3
  MAKE_FREESPACE fs_DEE3_eof,0x002219C0,(0x0023A01C-0x002219C0)

;===============================================================================
; include auto-generated files which depend on the file registry
;===============================================================================

  include "asm/gen/eof_freespace.inc"

;===============================================================================
; subsystem includes
;===============================================================================
  
  include "asm/inc/subtitle/subtitle.inc"

;===============================================================================
; code defines
;===============================================================================

; minimum length of a kerning run
kerning_runLenBase equ 3

bytesPerFontChar equ 12
fontCharHeight equ 12
fontCharPrePadLines equ 0
fontCharPostPadLines equ 0

char_extendedCodesEnd equ 0x20
char_dteStart equ 0x80

char_op_redirect_FFXXXX equ 0x02
char_op_redirect_20XXXX equ 0x03
char_op_redirect_21XXXX equ 0x04
char_op_redirect_22XXXX equ 0x05
char_op_redirect_23XXXX equ 0x06
char_op_wait equ 0x0B
char_op_br4px equ 0x0C
char_op_br equ 0x0D

;===============================================================================
  OPEN_FILE SYSAREA
;===============================================================================
  
  SECTION_OUTPUT sysareaBlob1,0x0
    EVEN
    sysarea_start:
      sysarea_sysid_start:
        INCBIN_IF_PASSGE 3,"out/files_pseudo/sysarea_sysid"
      
      sysarea_discid_start:
        INCBIN_IF_PASSGE 3,"out/files_pseudo/sysarea_discid"
      
      ; include appropriate IP for target region
      if TARGET_US_BIOS != 0
        INCBIN_IF_PASSGE 3,"rsrc_raw/ip/us.bin"
      else
        INCBIN_IF_PASSGE 3,"rsrc_raw/ip/jp.bin"
      endif
      
      sysarea_mcpu_start:
        INCBIN_IF_PASSGE 3,"out/files_pseudo/sysarea_mcpu"
      CNOP 0,0x1000
      sysarea_mcpu_end:
      
      sysarea_scpu_start:
        INCBIN_IF_PASSGE 3,"out/files_pseudo/sysarea_scpu"
      CNOP 0,0x8000
      sysarea_scpu_end:
    sysarea_end:
    
    if PASS>=3
      ASSERT sysarea_mcpu_end<=0x1000
      ASSERT sysarea_end<=0x8000
    endif
  ENDS

;===============================================================================
  OPEN_FILE SYSAREA_sysid
;===============================================================================
  
    ;=======================================
    ; new ip loader
    ;=======================================
    
    ; main cpu program expanded to 2 sectors to accommodate US IP;
    ; this means we must adjust the header to account for a larger mcpu program
    ; and smaller scpu program (that's located at a different address)
    
    SECTION_OVERWRITE SYSAREA_sysid_loader_1,0x30
;       if TARGET_US_BIOS != 0
        ; these values don't really make any sense according to the actual format
        ; specifications, but sega helpfully sent out a tech bulletin explaining
        ; that you have to do things this way to get your program to boot on the
        ; us bios. thanks, i guess.
        
        ; ip address
        dc.l 0x800
        ; ip load size
  ;      dc.l 0x600
        dc.l 0x800
        ; ip entry address
        dc.l 0x0
        ; ip work ram size
        dc.l 0x0
;       else
;         ; ip address
;         dc.l 0x200
;         ; ip load size
;   ;      dc.l 0x600
;         dc.l 0x600+0x800
;         ; ip entry address
;         dc.l 0x0
;         ; ip work ram size
;         dc.l 0x0
;       endif
      
      ; sp address
;      dc.l 0x800
      dc.l 0x1000
      ; sp load size
;      dc.l 0x7800
      dc.l 0x7800-0x800
      ; sp entry address
      dc.l 0x0
      ; sp work ram size
      dc.l 0x0
    ENDS
  
    ;=======================================
    ; volume name (mostly in case emulators
    ; want to use this for some reason)
    ;=======================================
    
    SECTION_OVERWRITE SYSAREA_sysid_volumeName_1,0x10
      dc.b "SILKY LIP  "
    ENDS

;===============================================================================
  OPEN_FILE SYSAREA_discid
;===============================================================================
  
    ;=======================================
    ; hardware designation (for us bios)
    ;=======================================
    
    if TARGET_US_BIOS != 0
      ; "SEGA GENESIS"
      SECTION_OVERWRITE SYSAREA_discid_hardwareDesig_1,0x00
;        dc.b 0x53,0x45,0x47,0x41,0x20,0x47,0x45,0x4E
;        dc.b 0x45,0x53,0x49,0x53,0x20,0x20,0x20,0x20
        dc.b "SEGA GENESIS    "
      ENDS
    endif
  
    ;=======================================
    ; regional compatibility (for us bios)
    ;=======================================
    
    if TARGET_US_BIOS != 0
      ; "U"
      SECTION_OVERWRITE SYSAREA_discid_regionalCompat_1,0xF0
        dc.b "U"
      ENDS
    endif
  
    ;=======================================
    ; add overseas name, mostly to make
    ; emulators that want to show the game
    ; title in their title bar happy
    ;=======================================
    
    SECTION_OVERWRITE SYSAREA_discid_overseasName_1,0x50
      dc.b "Magical Girl Silky Lip                          "
    ENDS

;===============================================================================
  OPEN_FILE SYSAREA_mcpu
;===============================================================================

  ; us ip is 0x42E bytes larger
;   if TARGET_US_BIOS != 0
;     MAKE_FREESPACE fs_sysarea_mcpu,0xFFFF0A2E,0x400
;   else
;     MAKE_FREESPACE fs_sysarea_mcpu,0xFFFF0600,0x400
;   endif
  MAKE_FREESPACE fs_sysarea_mcpu,0xFFFF0600,0x100
  
    ; original logic for loading BIOS doesn't work with US security program:
    ; BIOS needs to be loaded to 0xFF0600, but the expanded security program
    ; causes the code that copies it to that location to be shifted past
    ; that address.
    ; thus, the load loop overwrites itself.
    ; we resolve this by copying the loader to word memory and running it
    ; from there.
    
    if TARGET_US_BIOS != 0
      ; will be placed at 0xFF062C
      SECTION_OVERWRITE sysarea_mcpu_newLoad,0xFFFF01FE
        ; copy loader to word memory
        bra.w sysarea_mcpu_doNewLoad
      ENDS
      
      OPEN_FREESPACE fs_sysarea_mcpu
        sysarea_mcpu_doNewLoad:
          lea 0x200000,a4
          ; no, we also need execScpuCmd, so copying only the one routine
          ; doesn't work. just copy the whole damn boot kernel over.
          lea 0xFFFF0156(pc),a3
          move.w #(((0x600-0x156)/2)-1),d4
          
          @loop:
            move.w (a3)+,(a4)+
            dbf d4,@loop
          
          ; worse yet, future parts of the game depend on sections of the memory
          ; being zero-initialized (e.g. lip's initial evaluation points).
          ; this is the case under the japanese booter, but the us booter's
          ; more complex animation uses some of this memory and leaves it with
          ; nonzero values. so we have to manually zero everything here to avoid
          ; the game going crazy later on.
          ; (strangely enough, if we don't do this, the game works fine...except
          ; lip's score is a crazy out-of-range value and some sort of debug
          ; feature that skips all talk mode conversations and battles is
          ; activated.)
          lea 0xFF8000,a0
          moveq #0,d0
          move.w #((0xFFFC00-0xFF8000)/4)-1,d1
          @clearLoop:
            move.l d0,(a0)+
            dbf d1,@clearLoop
          
          ; make up work
          lea 0xFF0600,A0
          moveq #0x2,D0
          move.w #0x1,D1
          move.w #0x0,D2
          move.w #(maxSizeOfBios/16),d3
          ; jump to new resume point in word ram
          jmp 0x200000+(0x212-0x156)
          
      CLOSE_FREESPACE
    else
      SECTION_OVERWRITE sysarea_mcpu_newLoad,0xFFFF020E
        move.w #(maxSizeOfBios/16),d3
      ENDS
    endif

;===============================================================================
; TEST: probably-unused developer room in map 21
;===============================================================================
  
  if DEBUG_NEW_GAME_DEV_ROOM
    ; boot to this map on new game
    OPEN_FILE F_TI01
    SECTION_OVERWRITE debugRoomTest,0x0020014C
      ; "P001"
  ;     move.w #0x5030,d3
  ;     move.w #0x3031,d4
      ; "P021"
      move.w #0x5030,d3
      move.w #0x3231,d4
    ENDS
  endif

;===============================================================================
  OPEN_FILE F_BIOS
;===============================================================================

  MAKE_FREESPACE fs_BIOS_eof,0xFFFF38AE,0x752

;=====
; existing routines
;=====

;=====
; constants
;=====

; maximum size of bios.
; hardcoded constant determines how much of the file is actually loaded
; to memory.
; load addr is 0xFF0600 and memory appears to be reserved for it through
; 0xFF4000, so absolute max possible should be 0x3A00 (unless the last
; 0x400 bytes are actually used for something).
maxSizeOfBios equ 0x3600
  
    ;=======================================
    ; DEBUG: skip opening logos
    ;=======================================
  
    if DEBUG_BOOT_TO_MENU
      SECTION_OVERWRITE bios_skipStartupLogos,0xFFFF0786,0x2E
        ; load file
        moveq #8,d7
        ; dst in pram
        move.w #0x0001,d1
        move.w #0x0000,d2
        ; "TITL"
;         move.w #0x5449,d3
;         move.w #0x544C,d4
        ; "LOAD"
        move.w #0x4C4F,d3
        move.w #0x4144,d4
        ; execute load to pram 0x10000
        trap #0
        
        ; wait for completion
        BIOS_WAIT_FOR_SCPU
        
        ; copy and execute
        moveq #0xA,d7
        ; dst
        lea 0x200000,a0
        ; src addr upper
        move.w #0x0001,d1
        ; src addr lower
        move.w #0x0000,d2
        ; (max) size in 16-byte units
;         move.w #0x500,d3
        move.w #0x4000,d3
        trap #0
      ENDS
    endif
  
    ;=======================================
    ; allow larger size for TITL
    ;=======================================
    
    ; originally game only actually loads first 0x5000 bytes of TITL (even
    ; though TITL is actually larger than that).
    ; we need to put new code in at the end, so we have to make sure that
    ; gets loaded as well.
    
    SECTION_OVERWRITE BIOS_maxTITLSize,0xFFFF07AE
      ; max size of TITL in 16-byte units
;       move.w #0x500,d3
;       move.w #0x600,d3
      ; max unused area goes to 0xFF9452
      move.w #0x545,d3
    ENDS

;===============================================================================
  OPEN_FILE F_LOAD
;===============================================================================

  MAKE_FREESPACE fs_LOAD_eof,0x0022373E,0x1DC8C2
  
    ;=======================================
    ; DEBUG: skip opening logos
    ;=======================================
  
    if DEBUG_BOOT_TO_MENU
      SECTION_OVERWRITE load_logoSkip1,0x200000
        jmp load_skipLogo
      ENDS
      
      OPEN_FREESPACE fs_LOAD_eof
        load_skipLogo:
          ; do needed init from TITL that was skipped.
          ; failing to do this will lead to crashing/inability to move/etc.
          ; when a game is started.
          
          LEA      0xFFFFFB00.w,A7
          LEA      load_extraInitData(pc),A0
          LEA      0xFFFFFBB4,A1
          @loop1:
            MOVE.W   (A0)+,D0
            MOVE.W   D0,(A1)+
            ADDQ.W   #1,D0
            BNE.S    @loop1
          MOVE.L   #0xFF9452,0xFFFFFB80.w
          MOVE.L   #0xFFB452,0xFFFFFB84.w
          MOVE.L   #0xFFD180,0xFFFFFB88.w
          MOVE.L   #0xFFDA8A,0xFFFFFB8C.w
          MOVE.L   #0xFFDA80,0xFFFFFB90.w
          MOVE.L   #0xFFDA86,0xFFFFFB94.w
          MOVE.L   #0xFFD000,0xFFFFFB98.w
          MOVE.W   #0x800,0xFFFFFB9C.w
          MOVE.W   #0x800,0xFFFFFB9E.w
          MOVE.W   #0x280,0xFFFFFBA0.w
          MOVE.W   #0x140,0xFFFFFBA2.w
          MOVE.W   #0x2,0xFFFFFBA4.w
          MOVE.W   #0x2,0xFFFFFBA6.w
          MOVE.W   #0x40,0xFFFFFBA8.w
          MOVE.W   #0xC000,0xFFFFFBAA.w
          MOVE.W   #0xC000,0xFFFFFBAC.w
          MOVE.W   #0xD900,0xFFFFFBAE.w
          MOVE.W   #0xD000,0xFFFFFBB0.w
          MOVE.W   #0x9000,0xFFFFFBB2.w
          CLR.W    0xFFFFFBEC.w
          CLR.W    0xFFFFFBEE.w
          BSET     #0x0,0xFFFFFC03.w
          MOVEQ    #0x5,D7
          TRAP     #0x0
          
          LEA      0xFF9452,A0
          MOVE.W   #0x1FFF,D0
          @loop2:
            CLR.W    (A0)+
            DBF      D0,@loop2
          
          LEA      0xFFB452,A0
          MOVE.W   #0x1FFF,D0
          @loop3:
            CLR.W    (A0)+
            DBF      D0,@loop3
          ORI.B    #0x3,0xFFFFFC02.w
          BSET     #0x3,0xFFFFFC01.w
          MOVEQ    #0x5,D7
          TRAP     #0x0
          
          if (DEBUG_STARTING_EVAL_POINTS != 0)
            move.w #DEBUG_STARTING_EVAL_POINTS,lipEvalPoints.w
          endif
          
;           MOVE.W   #0xFFFF,episodeNum.w
          if (DEBUG_STARTING_EPISODE_NUM != 0)
            MOVE.W   #(DEBUG_STARTING_EPISODE_NUM-2),episodeNum.w
          else
            MOVE.W   #0xFFFF,episodeNum.w
          endif
          ; ?
          MOVE.W   #0x0,0xFFFFF800.w
          ; lip's outfit (as shown on overworld)
          MOVE.W   #0x2,0xFFFFF844.w
          ; lip portrait (palette not included?)
          MOVE.W   #0x1,0xFFFFE564.w
          ; ?
          MOVE.W   #0x1,0xFFFFF826.w
          ; ?
          MOVE.W   #0x1,0xFFFFF820.w
          ; ? sets something to 500
          MOVE.W   #0x1F4,0xFFFFF822.w
          ; starting hp (current/max?)
          MOVE.W   #lip_startingHp,0xFFFFF832.w
          MOVE.W   #lip_startingHp,0xFFFFF834.w
          ; starting mp? (current/max?)
          MOVE.W   #lip_startingMp,0xFFFFF836.w
          MOVE.W   #lip_startingMp,0xFFFFF838.w
          ; default emotion points
          MOVE.W   #0x23,0xFFFFF82E.w
          MOVE.W   #0x23,0xFFFFF82A.w
          MOVE.W   #0x23,0xFFFFF82C.w
          ; ?
          MOVE.W   #0xA,0xFFFFF812.w
          MOVE.W   #0xA,0xFFFFF814.w
          MOVE.W   #0x26,0xFFFFF816.w
          MOVE.W   #0x1C,0xFFFFF818.w
          MOVE.W   #0xA,0xFFFFF81A.w
          MOVE.W   #0x1B,0xFFFFF81C.w
          ; magic level
;           MOVE.B   #0x0,0xFFFFF830.w
          MOVE.B   #DEBUG_STARTING_MAGIC_LEVEL,0xFFFFF830.w
          MOVE.W   #0x1,0xFFFFF586.w
          MOVE.W   #0x0,0xFFFFF576.w
          ; default walk speed
;           MOVE.W   #0x1,0xFFFFE45C.w
          MOVE.W   #defaultWalkSpeed,playerWalkSpeed.w
          
          ; NEW
          MOVE.W   #defaultTextSpeed,textSpeed
          
          MOVE.W   #0x4,0xFFFFF828.w
          CLR.B    0xFFFFF603.w
          MOVE.B   #0x2,0xFFFFF604.w
          LEA      0xFFFFE7A6.w,A0
          MOVE.W   #0x0,(A0)+
          MOVE.W   #0x0,(A0)+
          MOVE.W   #0x0,(A0)+
          MOVE.W   #0x0,(A0)+
          MOVE.W   #0x0,(A0)+
          LEA      0xFFFFE7B0.w,A0
          MOVE.W   #0xC,(A0)+
          MOVE.W   #0xC,(A0)+
          MOVE.W   #0xC,(A0)+
          MOVE.W   #0xC,(A0)+
          MOVE.W   #0xC,(A0)+
          LEA      0xFFFFF5FC.w,A0
          MOVE.B   #0x5,(A0)+
          MOVE.B   #0x5,(A0)+
          MOVE.B   #0x5,(A0)+
          MOVE.B   #0x5,(A0)+
          MOVE.B   #0x5,(A0)+
          
          ; make up work (probably not necessary)
          lea 0xFFFB00,a7
          ; resume normal logic
          jmp 0x200006
        
        ; vdp register init list
        load_extraInitData:
        dc.w 0x8004
        dc.w 0x8124
        dc.w 0x8230
        dc.w 0x8334
        dc.w 0x8406
        dc.w 0x8568
        dc.w 0x8600
        dc.w 0x8700
        dc.w 0x8800
        dc.w 0x8900
        dc.w 0x8A00
        dc.w 0x8B00
        dc.w 0x8C81
        dc.w 0x8D24
        dc.w 0x8E00
        dc.w 0x8F02
        dc.w 0x9001
        dc.w 0x9100
        dc.w 0x9200
        dc.w 0xFFFF
          
      CLOSE_FREESPACE
    endif
  
    ;=======================================
    ; DEBUG: boot to scene
    ;=======================================
  
    if DEBUG_BOOT_TO_SCENE
      SECTION_OVERWRITE load_sceneDebug1,0x20000A
        jmp load_doScene
      ENDS
      
      OPEN_FREESPACE fs_BIOS_eof
        load_doScene:
          ; d3/d4 = target name
          moveq #DEBUG_SCENE_NUM,d0
          lsl.w #2,d0
          lea load_sceneIds,a0
          move.w 0(a0,d0.w),d3
          move.w 2(a0,d0.w),d4
          ; dst = pram 0x18000
          move.w #0x0001,d1
          move.w #0x8000,d2
          ; cmd id
          moveq #8,d7
          trap #0
          
          ; wait for completion
          BIOS_WAIT_FOR_SCPU
          
          ; dst + execution target
          lea 0x200000,a0
          ; pram src
          move.w #0x0001,d1
          move.w #0x8000,d2
          ; max size in 16-byte units
          move.w #0x4000,d3
          ; cmd id
          moveq #0xA,d7
          trap #0
          
        load_sceneIds:
          dc.b "V000"
          dc.b "V001"
          dc.b "V002"
          dc.b "V003"
          dc.b "V004"
          dc.b "V005"
          dc.b "V006"
          dc.b "V007"
          dc.b "V008"
      CLOSE_FREESPACE
    elseif DEBUG_BOOT_TO_BATTLE
      SECTION_OVERWRITE load_battleDebug1,0x20000A
        jmp load_doBattle
      ENDS
      
      OPEN_FREESPACE fs_BIOS_eof
        load_doBattle:
          ; d3/d4 = target name
          moveq #DEBUG_BATTLE_NUM,d0
          lsl.w #2,d0
          lea load_battleIds,a0
          move.w 0(a0,d0.w),d3
          move.w 2(a0,d0.w),d4
          ; dst = pram 0x18000
          move.w #0x0001,d1
          move.w #0x8000,d2
          ; cmd id
          moveq #8,d7
          trap #0
          
          BIOS_WAIT_FOR_SCPU
          
          move.w #DEBUG_BATTLE_SUBNUM,0xFFFFF828.w
          
          ; dst + execution target
          lea 0x200000,a0
          ; pram src
          move.w #0x0001,d1
          move.w #0x8000,d2
          ; max size in 16-byte units
          move.w #0x4000,d3
          ; cmd id
          moveq #0xA,d7
          trap #0
          
        load_battleIds:
          dc.b "SMP0"
          dc.b "SMP1"
          dc.b "SMP2"
          dc.b "SMP3"
      CLOSE_FREESPACE
    elseif DEBUG_BOOT_TO_TALK
      SECTION_OVERWRITE load_talkDebug1,0x20000A
        jmp load_doTalk
      ENDS
      
      OPEN_FREESPACE fs_BIOS_eof
debug_digitHundreds = (((DEBUG_TALK_NUM / 100) % 10) + 0x30)
debug_digitTens = (((DEBUG_TALK_NUM / 10) % 10) + 0x30)
debug_digitOnes = ((DEBUG_TALK_NUM % 10) + 0x30)
        load_doTalk:
          ; d3/d4 = target name
          move.w #0x5400|debug_digitHundreds,d3
          move.w #(debug_digitTens<<8)|debug_digitOnes,d4
          ; dst = pram 0x18000
          move.w #0x0001,d1
          move.w #0x8000,d2
          ; cmd id
          moveq #8,d7
          trap #0
          
          BIOS_WAIT_FOR_SCPU
          
          ; dst + execution target
          lea 0x200000,a0
          ; pram src
          move.w #0x0001,d1
          move.w #0x8000,d2
          ; max size in 16-byte units
          move.w #0x4000,d3
          ; cmd id
          moveq #0xA,d7
          trap #0
      CLOSE_FREESPACE
    endif
  
    ;=======================================
    ; properly display filenames
    ;=======================================
    
    SECTION_OVERWRITE load_filenameDisplay,0x200394,(0x002003DC-0x00200392)
      ; original code
;       LEA 0xFFF60E,A0
;       MOVE.W #0x7,D1
;       MOVE.W #0x0,D2
;       MOVE.W #0x8,D3
;       MOVEQ #0x9,D7
;       TRAP #0x0
;       LEA 0xFFF60E,A0
;       MOVE.W (0x36,A0),D2
;       ADDQ.W #1,D2
;       MOVE.W 0xFFDF30,D0
;       MOVE.W 0xFFDF32,D1
;       BSR 0x201834
;       ; print string w/ concatenation
;       LEA 0x200FE8,A0
;       MOVE.W 0xFFDF30,D0
;       MOVE.W 0xFFDF32,D1
;       BSR LOAD_printSystemString_map
      
      ; print string: "episode"
      LEA 0x200FE8,A0
      MOVE.W 0xFFDF30,D0
      MOVE.W 0xFFDF32,D1
;       BSR LOAD_printSystemString_map
      BSR LOAD_printSystemString_continue_map
      ; check file?
      LEA 0xFFF60E,A0
      MOVE.W #0x7,D1
      MOVE.W #0x0,D2
      MOVE.W #0x8,D3
      MOVEQ #0x9,D7
      TRAP #0x0
      ; print string w/ concatenation: number
      LEA 0xFFF60E,A0
      MOVE.W 0x36(A0),D2
      ADDQ.W #1,D2
      MOVE.W 0xFFDF30,D0
      MOVE.W 0xFFDF32,D1
      BSR 0x201834
    ENDS
  
    ;=======================================
    ; new hud
    ;=======================================
    
    OPEN_FREESPACE fs_LOAD_eof
      LOAD_newHudGrp:
        incbin "out/grp/load_hud.bin"
      LOAD_newHudGrp_end:
    CLOSE_FREESPACE
    
    SECTION_OVERWRITE LOAD_useNewHudGrp1,0x00200154
      lea LOAD_newHudGrp,a0
    ENDS
    
    SECTION_OVERWRITE LOAD_useNewHudGrp2,0x00200160
      move.w #((LOAD_newHudGrp_end-LOAD_newHudGrp)/4)-1,d0
    ENDS
    
    SECTION_OVERWRITE LOAD_newHudMap1,0x21F0DC,0x500
      incbin "out/maps/load_hud.bin"
    ENDS
  
    ;=======================================
    ; HACK: anti-blastem measures
    ;=======================================
    
    OPEN_FREESPACE fs_LOAD_eof
      rept 0x4000
        dc.b 0
      endr
    CLOSE_FREESPACE

;===============================================================================
; TITL
;===============================================================================
  
  OPEN_FILE F_TITL

;   MAKE_FREESPACE fs_TITL,0xFFFF9452,(0xFFFFA000-0xFFFF9452)
  ; locations past 0xFFFF9452 are overwritten with e.g. tilemaps.
  ; but 0x9000-0x9452 isn't even loaded from the file in the original game,
  ; so it should be fine to overwrite.
;   MAKE_FREESPACE fs_TITL,0xFFFF9000,(0xFFFF9452-0xFFFF9000)
  MAKE_FREESPACE fs_TITL,0xFFFF9000,(0xFFFF9450-0xFFFF9000)
  
  ;=======================================
  ; use new default settings
  ;=======================================
    
  SECTION_OVERWRITE TITL_extraDefaultSettings1,0xFFFF416C
    jsr TITL_extraDefaultSettings2
  ENDS
  
  OPEN_FREESPACE fs_TITL
    TITL_extraDefaultSettings2:
      ; make up work
      move.w #defaultWalkSpeed,playerWalkSpeed.w
      ; new settings
      move.w #defaultTextSpeed,textSpeed
      rts
  CLOSE_FREESPACE

;===============================================================================
; 
;===============================================================================

  if DEBUG_SKIP_MINISCENES
    OPEN_FILE F_LSD1
    SECTION_OVERWRITE lsd1_skip,0x0020010C
      bra 0x00200168
    ENDS
    
    OPEN_FILE F_LSD2
    SECTION_OVERWRITE lsd2_skip,0x00200108
      bra 0x00200164
    ENDS
    
    OPEN_FILE F_LSD3
    SECTION_OVERWRITE lsd3_skip,0x0020010C
      bra 0x00200168
    ENDS
    
    OPEN_FILE F_LSD4
    SECTION_OVERWRITE lsd4_skip,0x0020010C
      bra 0x00200168
    ENDS
    
    OPEN_FILE F_LSD5
    SECTION_OVERWRITE lsd5_skip,0x0020010C
      bra 0x00200168
    ENDS
  endif

;===============================================================================
; string overwrites
;===============================================================================

MAKE_STRING_JUMP_3B macro dst
  ; complex one-liner to get correct redirect op for dst as a fix-up,
  ; so dst doesn't have to be defined at the point where this is invoked
  dc.b (char_op_redirect_FFXXXX*(oneifnz((dst >= 0xFFFF0000) && (dst <= 0xFFFFFFFF))))+((char_op_redirect_20XXXX+((dst-0x200000)/0x10000))*(oneifnz((dst >= 0x200000) && (dst <= 0x23FFFF))))
  dc.w (dst&0xFFFF)
  endm
  
  GET_ARRAY_SIZE needTextPatchFilesArray
arraySize = retInt
file_arrayIterator = 0
  while (file_arrayIterator<arraySize)
    GET_ARRAY_ELEM_STRING needTextPatchFilesArray,\#file_arrayIterator
targetFileId equs "{retString}"
targetFileRefStr equs "F_{targetFileId}"

    PRINT "Including string overwrites: {targetFileId}"
    
    include "out/script/asm/strings/{targetFileId}.inc"
    
    DOES_FREESPACE_EXIST fs_{targetFileId}_fontBlock
    if (retInt != 0)
      OPEN_FREESPACE fs_{targetFileId}_fontBlock
;         {targetFileId}_strInc_alignInstr:
        EVEN
      CLOSE_FREESPACE
    endif
    
file_arrayIterator=file_arrayIterator+1
  endw

;===============================================================================
; printing
;===============================================================================
  
  include "asm/modules/printing.asm"

;===============================================================================
; map programs
;===============================================================================

  include "asm/modules/mapprog.asm"

;===============================================================================
; episode title cards
;===============================================================================
  
  GET_ARRAY_SIZE eptitleFilesArray
  SETVAR arraySize,retInt
  SETVAR file_arrayIterator,0
  SETVAR eptitle_epNum,1
  while (file_arrayIterator<arraySize)
    GET_ARRAY_ELEM_STRING eptitleFilesArray,\#file_arrayIterator
targetFileId equs "{retString}"
targetFileRefStr equs "F_{targetFileId}"
    NUM2STR eptitle_epNum
eptitle_epNum_str equs "{retStr}"

    PRINT "Assembling episode title file: {targetFileId}"

    OPEN_FILE {targetFileRefStr}
    
    ;===============================
    ; graphics
    ;===============================
    
    OPEN_FREESPACE fs_{targetFileId}_eof
      INCBIN_WITH_LABELS "out/grp/eptitle_{eptitle_epNum_str}.bin",{targetFileId}_epTitleGrp
    CLOSE_FREESPACE
    
    SECTION_OVERWRITE {targetFileId}_loadEpTitleTilemap_inject1,{targetFileId}_loadEpTitleTilemap_origSrcAddr,0x800
      INCBIN_WITH_LABELS "out/maps/eptitle_{eptitle_epNum_str}.bin",{targetFileId}_epTitleTilemap
    ENDS
    
    SECTION_OVERWRITE {targetFileId}_loadEpTitleGrp_inject1,{targetFileId}_loadEpTitleGrp_overwriteTarget
      lea {targetFileId}_epTitleGrp,a0
      move.l #0x40000000,(a5)
      move.w #(({targetFileId}_epTitleGrp_end-{targetFileId}_epTitleGrp)/4)-1,d0
    ENDS
    
    INCVAR file_arrayIterator
    INCVAR eptitle_epNum
  endw

;===============================================================================
; talk mode
;===============================================================================
  
  GET_ARRAY_SIZE talkFilesArray
arraySize = retInt
file_arrayIterator = 0
  while (file_arrayIterator<arraySize)
    GET_ARRAY_ELEM_STRING talkFilesArray,\#file_arrayIterator
;     PRINT "{retString}"
targetFileId equs "{retString}"
targetFileRefStr equs "F_{targetFileId}"

    PRINT "Assembling talk file: {targetFileId}"

    OPEN_FILE {targetFileRefStr}

    ;===============================
    ; skippable pcm clips
    ;===============================
    
    SECTION_OVERWRITE {targetFileId}_pcmSkip,{targetFileId}_updatePcmPlaybackPos_injectionPoint
      jmp {targetFileId}_updatePcmPlaybackPos_buttonCheck
    ENDS
    
    OPEN_FREESPACE fs_{targetFileId}_eof
      {targetFileId}_updatePcmPlaybackPos_buttonCheck:
        ; make up work: store updated playback pos
        move.l d0,{targetFileId}_pcmPlaybackPos
        
        ; check triggered buttons
        move.b buttonsTriggered.w,d1
        andi.b #(button_c),d1
        beq.s @done
          move.w #1,{targetFileId}_lastPcmClipWasCancelled
          jmp {targetFileId}_updatePcmPlaybackPos_returnPoint_stop
        @done:
        ; default behavior: report as not done
        moveq #1,d0
        rts
      
      {targetFileId}_lastPcmClipWasCancelled:
        dc.w 0x0000
        
      {targetFileId}_checkForSkippedPcmClip:
        ; check if last pcm clip was cancelled.
        ; if so, skip wait for button press here.
        tst.w {targetFileId}_lastPcmClipWasCancelled
        bne.s @ended
        
        ; make up work
        btst #button_c_index,buttonsTriggered.w
        beq.s @continue
        @ended:
          clr.w {targetFileId}_lastPcmClipWasCancelled
          jmp {targetFileId}_pcmClipEndWaitLoop_endPoint
        @continue:
        jmp {targetFileId}_pcmClipEndWaitLoop
    CLOSE_FREESPACE
    
    ;=====
    ; ensure that there is no pause if the final pcm clip is skipped
    ;=====
    
    SECTION_OVERWRITE {targetFileId}_pcmEndSkip,{targetFileId}_pcmClipEndWaitLoop_injectionPoint
      jmp {targetFileId}_checkForSkippedPcmClip
    ENDS

    ;===============================
    ; translated interface grp
    ;===============================
    
    SECTION_OVERWRITE {targetFileId}_hudGrp1,{targetFileId}_loadInterfaceGrp_srcAddr+(41*vdp_patternSize),(12*vdp_patternSize)
      INCBIN_WITH_LABELS "out/rsrc/talk_hud_1_grp.bin",{targetFileId}_newHudGrp_1
    ENDS
    
    SECTION_OVERWRITE {targetFileId}_hudGrp2,{targetFileId}_loadInterfaceGrp_srcAddr+(103*vdp_patternSize),(8*vdp_patternSize)
      INCBIN_WITH_LABELS "out/rsrc/talk_hud_2_grp.bin",{targetFileId}_newHudGrp_2
    ENDS
    
file_arrayIterator=file_arrayIterator+1
  endw

;===============================================================================
; CLAS
;===============================================================================

  OPEN_FILE F_CLAS
  
  ;===============================
  ; new hud logo
  ;===============================
  
  SECTION_OVERWRITE CLAS_useNewHudGrp1,0x204B12+(60*vdp_patternSize),0x780
    INCBIN_WITH_LABELS "out/rsrc/room_logo_grp.bin",CLAS_newLogoGrp
  ENDS
  
  ;===============================
  ; C instead of Start to end
  ; scene
  ;===============================
  
  ; original game requires you to hit start at the end of the dialogue to
  ; advance to the next scene. no other button will work, only start.
  ; i guarantee you that absolutely anyone who ever played this game hit
  ; the C button several times, wondered if the game had crashed somehow,
  ; then tried every button and eventually discovered that start is the
  ; one that works.
  ; why? seriously, why?? what were they thinking???
  
  SECTION_OVERWRITE CLAS_endWithC,0x002005F8
;     btst #button_start_index,buttonsPressed
    btst #button_c_index,buttonsTriggered
  ENDS

;===============================================================================
; ROOM
;===============================================================================

  OPEN_FILE F_ROOM
  
  ;===============================
  ; new hud logo
  ;===============================
    
  SECTION_OVERWRITE ROOM_useNewHudGrp1,0x205680+(60*vdp_patternSize),0x780
    INCBIN_WITH_LABELS "out/rsrc/room_logo_grp.bin",ROOM_newLogoGrp
  ENDS
  
  ;===============================
  ; correctly continue old
  ; string when printing numbers
  ;===============================
  
  ; original game expects to get back 4px-granularity x/y positions
  ; in d0/d1, then tries to write those to the saved print
  ; position in memory and print more text.
  ; our print routine doesn't work like that, so we eliminate these
  ; writes to the print position to avoid issues.
  
  ; 2 digits
  OVERWRITE_NOP3 0x00202020
  OVERWRITE_NOP3 0x00202026
  
  ; 3 digits
  OVERWRITE_NOP3 0x00202034
  OVERWRITE_NOP3 0x0020203A
  
  ; 4 digits
  OVERWRITE_NOP3 0x00202048
  OVERWRITE_NOP3 0x0020204E
  
  ; 5 digits
  OVERWRITE_NOP3 0x0020205C
  OVERWRITE_NOP3 0x00202062
  
  ;===============================
  ; continue print instead of
  ; doing new one where needed
  ;===============================
  
  ; lip magic level
  SECTION_OVERWRITE ROOM_continuePrint_magicLevel1,0x00200DBE
;     bsr ROOM_printDialogueString_talk
    bsr ROOM_printDialogueString_continue_talk
  ENDS
  
  ; isabella magic level
  SECTION_OVERWRITE ROOM_continuePrint_magicLevel2,0x00200FB0
;     bsr ROOM_printDialogueString_talk
    bsr ROOM_printDialogueString_continue_talk
  ENDS

;===============================================================================
; battles
;===============================================================================
  
  include "asm/modules/battle.asm"

;===============================================================================
; serialization code
;===============================================================================
  
  GET_ARRAY_SIZE serializeFilesArray
  SETVAR arraySize,retInt
  SETVAR file_arrayIterator,0
  while (file_arrayIterator<arraySize)
    GET_ARRAY_ELEM_STRING serializeFilesArray,\#file_arrayIterator
targetFileId equs "{retString}"
targetFileRefStr equs "F_{targetFileId}"

;     PRINT "Assembling serialization file: {targetFileId}"

    OPEN_FILE {targetFileRefStr}
    
    if strcmp("{targetFileId}","LOAD")
      SETSTR targetFreespaceName,"fs_LOAD_eof"
      SETVAR targetInjectPoint,0x00200CAA
    else
      SETSTR targetFreespaceName,"fs_{targetFileId}_fontBlock"
      SETVAR targetInjectPoint,0xFFFF4794
    endif
    
    ;===============================
    ; extra load code
    ;===============================
    
    SECTION_OVERWRITE {targetFileId}_extraLoadCode1,targetInjectPoint
      jmp {targetFileId}_extraLoadCode2
    ENDS
    
    OPEN_FREESPACE {targetFreespaceName}
      {targetFileId}_extraLoadCode2:
        ; make up work
        move.w (a0)+,0xFFFFE566.w
        
        ;=====
        ; deserialize additional fields that are piggybacked on lip/isabella
        ; evaluation points in the translation only
        ;=====
        
        ; mask off extra bits (this field is capped at 999)
        move.w lipEvalPoints.w,d0
        move.w d0,d1
        andi.w #0x03FF,d1
        move.w d1,lipEvalPoints.w
        lsr.w #8,d0
        lsr.w #2,d0
        
        ; walk speed
        move.w d0,d1
        andi.w #0x03,d1
        ; special case: walk speed of 0 should not occur if this is
        ; an actual file that we saved (valid values are 1-3).
        ; if we see it, we assume this file is being imported from the
        ; original, untranslated game and give all fields their
        ; default values.
        bne.s @notDefaultInit
          bsr.s {targetFileId}_maskIsabellaEvalPoints
          move.w #defaultWalkSpeed,playerWalkSpeed.w
          move.w #defaultTextSpeed,textSpeed
          rts
        @notDefaultInit:
        
        move.w d1,playerWalkSpeed.w
        lsr.w #2,d0
        
        ; text speed
        move.w d0,d1
        andi.w #0x03,d1
        move.w d1,textSpeed
        
        bsr.s {targetFileId}_maskIsabellaEvalPoints
        rts
      
      {targetFileId}_maskIsabellaEvalPoints:
        move.w isabellaEvalPoints.w,d0
        move.w d0,d1
        andi.w #0x03FF,d1
        move.w d1,isabellaEvalPoints.w
        rts
      
    CLOSE_FREESPACE
    
    ;===============================
    ; extra save code
    ;===============================
    
    if strcmp("{targetFileId}","LOAD")
      
    else
      
      SECTION_OVERWRITE {targetFileId}_extraSaveCode1,0xFFFF46B0
        jsr {targetFileId}_extraSaveCode2
        nop
      ENDS
      
      OPEN_FREESPACE {targetFreespaceName}
        {targetFileId}_extraSaveCode2:
          move.w lipEvalPoints.w,d0
          PUSHREGS d1
            move.w playerWalkSpeed.w,d1
            andi.w #0x0003,d1
            lsl.w #8,d1
            lsl.w #2,d1
            or.w d1,d0
            
            move.w textSpeed,d1
            andi.w #0x0003,d1
            lsl.w #8,d1
            lsl.w #4,d1
            or.w d1,d0
          POPREGS
          
          ; make up work
;           move.w lipEvalPoints.w,(a0)+
          move.w d0,(a0)+
          move.w isabellaEvalPoints.w,(a0)+
          rts
      CLOSE_FREESPACE
      
    endif
    
    INCVAR file_arrayIterator
  endw

;===============================================================================
; map data fixes
;===============================================================================
  
  ;===============================
  ; E066
  ;===============================
  
  ; in episode 7, right before/after Shake leaves for the magic realm,
  ; examining the dresser in lip's room will corrupt the palette.
  ; i don't know exactly what the issue is, but replacing the relevant
  ; script data with its counterpart from a non-bugged map seems to
  ; fix it.
  
  OPEN_FILE F_E066
  
  SECTION_OVERWRITE E066_dresserPaletteFix1,0x200C7E
;     dc.w 0x0000,0x0002,0x0000
    dc.w 0x000D,0x0000,0x0000
  ENDS

;===============================================================================
; cutscene subtitle engine
;===============================================================================

  include "asm/scene/includes.asm"
  include "asm/scene/subtitle.asm"





; !!! THIS SECTION MUST COME LAST !!!
;===============================================================================
; !!! THIS SECTION MUST COME LAST !!!
  OPEN_FILE SYSAREA_scpu
; !!! THIS SECTION MUST COME LAST !!!
;===============================================================================
; !!! THIS SECTION MUST COME LAST !!!







  ; overwrite map font blocks with final contents
  if (PASS>=2)
    GET_ARRAY_SIZE mapNumsArray
arraySize = retInt
file_arrayIterator = 0
    while (file_arrayIterator<arraySize)
  ;     GET_ARRAY_ELEM_STRING mapNumsArray,\#file_arrayIterator
      GET_MAP_PROGFILE_NAME \#file_arrayIterator
targetMapProgName equs "{retString}"
      GET_MAP_DATAFILE_NAME \#file_arrayIterator
targetMapDataName equs "{retString}"
targetFontBlockName equs "{targetMapProgName}_fontBlock"
      
      OPEN_FILE F_{targetMapDataName}
      SECTION_OVERWRITE {targetMapDataName}_fontOverwrite,{targetMapProgName}_fontBlockSrcAddr+reservedFontBlockArea,fontBlockSize-reservedFontBlockArea
        INCBIN_IF_PASSGE 2,"out/files_pseudo/{targetFontBlockName}"
      ENDS
      
file_arrayIterator=file_arrayIterator+1
    endw
  endif
