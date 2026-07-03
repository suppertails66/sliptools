;=======================================
; simple assert check that stops
; assembly if a statement doesn't
; evaluate to true
;=======================================

ASSERT macro condition, infoString
  if !(condition)
    INFORM 3,"Assertion failed: \condition"
    if narg>=2
      INFORM 0,"Assertion failed: \condition"
      INFORM 0,"Additional information:"
      INFORM 0,infoString
    endif
  endif
  endm

;=======================================
; printing
;=======================================

PRINT macro output
  INFORM 0,\output
  endm

PRINTVAR macro varName
tempint1 = varName
tempstr1 equs "varName"
  INFORM 0,"{tempstr1} is \$tempint1"
  endm

;=======================================
; alignment
;=======================================

* ALIGN_WORD macro
*   while !(*%2)
*     dc.b 0x00
*   endw
*   endm
* 
* ALIGN_LONG macro
*   while !(*%4)
*     dc.b 0x00
*   endw
*   endm

;=======================================
; register list management
;=======================================

; generates a movem.l save statement for the given param list,
; and pushes that param list onto a stack.
; when POPREGS is next used, it will pull that param list off the stack
; and use it to generate a corresponding reload statement.
PUSHREGS macro paramList
  ; it's way too easy to accidentally put a comma instead of a slash in the
  ; argument list, which won't cause an error in and of itself in this macro;
  ; making sure it doesn't happen
  ASSERT narg=1
  
regListStackEntry_\#global_regListStackSize equs "\paramList"
global_regListStackSize = global_regListStackSize+1
  movem.l \paramList,-(a7)
  endm

POPREGS macro
  ; can't pop empty stack
  ASSERT global_regListStackSize!=0
  
global_regListStackSize = global_regListStackSize-1
  movem.l (a7)+,{regListStackEntry_\#global_regListStackSize}
  endm

;=======================================
; comparison macros
;=======================================

; FIXME: i, uh, kinda forgot the 68k has dedicated conditions for most of these...
    
* blt_b macro left,right,branch
*   cmp.b left,right
*   bcs branch
*   endm
*     
* blti_b macro immed,right,branch
*   cmpi.b immed,right
*   bcs branch
*   endm
*     
* blt_w macro left,right,branch
*   cmp.w left,right
*   bcs branch
*   endm
*     
* blti_w macro immed,right,branch
*   cmpi.w immed,right
*   bcs branch
*   endm
*     
* blt_l macro left,right,branch
*   cmp.l left,right
*   bcs branch
*   endm
*     
* blti_l macro immed,right,branch
*   cmpi.l immed,right
*   bcs branch
*   endm

m_blt macro left,right,branch
  cmp.\0 right,left
  bcs.s branch
  endm
    
m_blti macro value,immed,branch
  cmpi.\0 immed,value
  bcs.s branch
  endm

m_blt_far macro left,right,branch
  cmp.\0 right,left
  bcs branch
  endm
    
m_blti_far macro value,immed,branch
  cmpi.\0 immed,value
  bcs branch
  endm


    
* bge_b macro left,right,branch
*   cmp.b left,right
*   bcc branch
*   endm
*     
* bgei_b macro immed,right,branch
*   cmpi.b immed,right
*   bcc branch
*   endm
*     
* bge_w macro left,right,branch
*   cmp.w left,right
*   bcc branch
*   endm
*     
* bgei_w macro immed,right,branch
*   cmpi.w immed,right
*   bcc branch
*   endm
*     
* bge_l macro left,right,branch
*   cmp.l left,right
*   bcc branch
*   endm
*     
* bgei_l macro immed,right,branch
*   cmpi.l immed,right
*   bcc branch
*   endm
    
m_bge macro left,right,branch
  cmp.\0 right,left
  bcc.s branch
  endm
    
m_bgei macro value,immed,branch
  cmpi.\0 immed,value
  bcc.s branch
  endm
    
m_bge_far macro left,right,branch
  cmp.\0 right,left
  bcc branch
  endm
    
m_bgei_far macro value,immed,branch
  cmpi.\0 immed,value
  bcc branch
  endm


    
* bgt_b macro left,right,branch
*   cmp.b left,right
*   beq @bgtbnext\@
*     bcc branch
*   @bgtbnext\@:
*   endm
*     
* bgti_b macro immed,right,branch
*   cmpi.b immed,right
*   beq @bgtibnext\@
*     bcc branch
*   @bgtibnext\@:
*   endm
*     
* bgt_w macro left,right,branch
*   cmp.w left,right
*   beq @bgtwnext\@
*     bcc branch
*   @bgtwnext\@:
*   endm
*     
* bgti_w macro immed,right,branch
*   cmpi.w immed,right
*   beq @bgtiwnext\@
*     bcc branch
*   @bgtiwnext\@:
*   endm
*     
* bgt_l macro left,right,branch
*   cmp.l left,right
*   beq @bgtlnext\@
*     bcc branch
*   @bgtlnext\@:
*   endm
*     
* bgti_l macro immed,right,branch
*   cmpi.l immed,right
*   beq @bgtilnext\@
*     bcc branch
*   @bgtilnext\@:
*   endm
    
m_bgt macro left,right,branch
  cmp.\0 right,left
  beq.s @bgtnext\@
    bcc.s branch
  @bgtnext\@:
  endm
    
m_bgti macro value,immed,branch
  cmpi.\0 immed,value
  beq.s @bgtinext\@
    bcc.s branch
  @bgtinext\@:
  endm
    
m_bgt_far macro left,right,branch
  cmp.\0 right,left
  beq.s @bgt_farnext\@
    bcc branch
  @bgt_farnext\@:
  endm
    
m_bgti_far macro value,immed,branch
  cmpi.\0 immed,value
  beq.s @bgti_farnext\@
    bcc branch
  @bgti_farnext\@:
  endm


    
* ble_b macro left,right,branch
*   cmp.b left,right
*   beq branch
*   bcs branch
*   endm
*     
* blei_b macro immed,right,branch
*   cmpi.b immed,right
*   beq branch
*   bcs branch
*   endm
*     
* ble_w macro left,right,branch
*   cmp.w left,right
*   beq branch
*   bcs branch
*   endm
*     
* blei_w macro immed,right,branch
*   cmpi.w immed,right
*   beq branch
*   bcs branch
*   endm
*     
* ble_l macro left,right,branch
*   cmp.l left,right
*   beq branch
*   bcs branch
*   endm
*     
* blei_l macro immed,right,branch
*   cmpi.l immed,right
*   beq branch
*   bcs branch
*   endm
    
m_ble macro left,right,branch
  cmp.\0 right,left
  ; hahaha, did i seriously write this?
  ; guess i must have never used it
;   bne.s @blenext\@
;     bcs.s branch
;   @blenext\@:
  beq.s branch
  bcs.s branch
  endm
    
m_blei macro value,immed,branch
  cmpi.\0 immed,value
;   bne.s @bleinext\@
;     bcs.s branch
;   @bleinext\@:
  beq.s branch
  bcs.s branch
  endm

m_ble_far macro left,right,branch
  cmp.\0 right,left
;   bne.s @ble_farnext\@
;     bcs branch
;   @ble_farnext\@:
  beq branch
  bcs branch
  endm
    
m_blei_far macro value,immed,branch
  cmpi.\0 immed,value
;   bne.s @blei_farnext\@
;     bcs branch
;   @blei_farnext\@:
  beq branch
  bcs branch
  endm

;=======================================
; vram
;=======================================

GET_VRAM_WRITE_CMD macro addr
retInt = 0x40000000|((addr&0xC000)>>14)|((addr&0x3FFF)<<16)
  endm

START_VRAM_WRITE macro addr,vdpDataPortReg
  GET_VRAM_WRITE_CMD addr
  move.l #retInt,vdp_ctrlPort_offset(vdpDataPortReg)
  endm

;=======================================
; incbin a file if on the Nth pass or
; greater; otherwise, insert a
; placeholder
;=======================================

INCBIN_IF_PASSGE macro passNum,filename
  if PASS>=\passNum
    incbin \filename
  else
    dc.b "temporary"
  endif
  endm

;=======================================
; pretend to create a new file to
; put code in
;=======================================

* CREATEFILE macro fileName,base
* global_objBase = \base
* global_currentFileName equs "\fileName"
*   endm

;=======================================
; free space management
;=======================================

MAKE_FREESPACE macro name,orga,size
freespace_\name_file equs "{global_currentFileName}"
freespace_\name_fileRef equs "{global_currentOpenFileRefName}"
freespace_\name_base = global_objBase
freespace_\name_pos = \orga
freespace_\name_remaining = \size
  endm

OPEN_FREESPACE macro name
  if global_freespaceIsOpen
    inform 3,"Tried to open freespace without closing the current one ({global_currentFreespaceName})"
  endif
  
  ASSERT_SECTION_CLOSED
  
* global_oldFileName equs global_currentFileName
global_oldOpenFileRefName equs "{global_currentOpenFileRefName}"
global_oldSectionName equs "{global_currentSectionName}"
global_currentFreespaceName equs "\name"
  
  OPEN_FILE {freespace_\name_fileRef}

  if global_currentFreespace_usingAltBase
global_objBase = global_currentFreespace_currentAltBase
freespace_\name_pos = global_currentFreespace_currentAltBase+(freespace_\name_pos-global_currentFreespace_oldBase)
  endif
  
  SECTION_OVERWRITE_SIZED \name\\@, freespace_\name_pos, freespace_\name_remaining
global_freespaceIsOpen = 1
  endm

; open a freespace, but use an alternate base differing from the default.
; this allows material to be placed inside a freespace, but be addressed
; using a different memory space.
OPEN_FREESPACE_WITH_ALT_BASE macro name,altBase
global_currentFreespace_usingAltBase = 1
global_currentFreespace_currentAltBase = altBase
global_currentFreespace_oldBase = freespace_\name_base
global_currentFreespace_oldPos = freespace_\name_pos
*freespace_\name_base = altBase
  
  OPEN_FREESPACE name
  endm

CLOSE_FREESPACE macro
  if !global_freespaceIsOpen
    inform 3,"Tried to close freespace with none open"
  endif
  
  ASSERT_SECTION_OPEN

*   if global_sectionIsOpen
*     RESTORE_CURRENT_SECTION
*   endif

; size of added content
tempint1 = *-freespace_{global_currentFreespaceName}_pos
  
freespace_{global_currentFreespaceName}_pos = freespace_{global_currentFreespaceName}_pos+tempint1
freespace_{global_currentFreespaceName}_remaining = freespace_{global_currentFreespaceName}_remaining-tempint1
  
  ENDS

  ; restore old base if alt used
  if global_currentFreespace_usingAltBase
*freespace_{global_currentFreespaceName}_base = global_currentFreespace_oldBase
global_objBase = global_currentFreespace_oldBase
freespace_{global_currentFreespaceName}_pos = global_currentFreespace_oldPos+tempint1
global_currentFreespace_usingAltBase = 0
  endif
  
  OPEN_FILE {global_oldOpenFileRefName}
global_freespaceIsOpen = 0
  endm

DOES_FREESPACE_EXIST macro name
retInt = def(freespace_\name_file)
  endm

;=======================================
; section management
;=======================================

ASSERT_SECTION_CLOSED macro
  if global_sectionIsOpen
    inform 3,"Tried to open a new section without closing the current one  ({global_currentSectionName})"
  endif
  endm

ASSERT_SECTION_OPEN macro
  if !global_sectionIsOpen
    inform 3,"Tried to close a section with none open"
  endif
  endm
  
TRY_OPEN_SECTION macro
  ASSERT_SECTION_CLOSED
global_sectionIsOpen = 1
  endm

TRY_CLOSE_SECTION macro
  ASSERT_SECTION_OPEN
global_sectionIsOpen = 0
  endm

* SAVE_CURRENT_SECTION macro
*   TRY_CLOSE_SECTION
* global_oldPc = *
* *global_oldFileName equs "\global_currentFileName\"
* global_oldOpenFileRefName equs "{global_currentFileRefName}"
* global_oldSectionName equs "{global_currentSectionName}"
* global_oldSectionOrga equs "{global_currentSectionOrga}"
* global_sectionSaved = 1
* section_{global_currentSectionName}_remaining = *-{global_currentSectionOrga}
*   ENDS {global_currentSectionName},{global_currentSectionOrga}
*   endm

* RESTORE_CURRENT_SECTION
*   if !global_sectionSaved
*     inform 3,"Tried to restore section with none saved"
*   endif
*   
*   SECTION_OVERWRITE_SIZED 
*   
*   endm

;=========
; create a named section that goes at
; a given ORGA (i.e. an address in the
; memory system of the currently
; "backgrounded" file), overwriting
; the existing contents
;=========

SECTION_OVERWRITE macro name,orga,optionalSize
  if narg>=3
    SECTION_OVERWRITE_SIZED name,orga,optionalSize
  else
global_currentSectionName equs "\name"
global_currentSectionOrga = \orga
global_currentSectionSize = -1
section_\name_remaining = -1
  TRY_OPEN_SECTION
  OBJ \orga
tempint1 = (orga-global_objBase)
  SECTION_\name\??_OVERWRITE_{global_currentFileName}??\$tempint1:
  endif
  endm

* SECTION_OVERWRITE_STRING macro name,orga,optionalSize
* global_currentSectionName equs \name
* global_currentSectionOrga = \orga
* global_currentSectionSize = -1
* section_{global_currentSectionName}_remaining = -1
*   TRY_OPEN_SECTION
*   OBJ \orga
* tempint1 = (orga-global_objBase)
*   SECTION_{global_currentSectionName}??_OVERWRITE_{global_currentFileName}??\$tempint1:
*   endm

SECTION_OVERWRITE_SIZED macro name,orga,size
global_currentSectionName equs "\name"
global_currentSectionOrga = \orga
global_currentSectionSize = \size
section_\name_remaining = \size
  TRY_OPEN_SECTION
  OBJ \orga
tempint1 = \orga-global_objBase
tempint2 = size
  SECTION_\name\??_OVERWRITE_{global_currentFileName}??\$tempint1\_SIZE_\$tempint2:
  endm

;=========
; create a named section that goes at
; a given ORGA and is output as its
; own file
;=========

SECTION_OUTPUT macro name,orga
global_currentSectionName equs "\name"
global_currentSectionOrga = \orga
global_currentSectionSize = -1
section_\name_remaining = -1
  TRY_OPEN_SECTION
  OBJ \orga
tempint1 = (orga-global_objBase)
  SECTION_\name\??_OUTPUT_{global_currentFileName}??\$tempint1\:
  endm

;=========
; create a section that is ignored
; at build time (produces no output)
;=========

SECTION_IGNORE macro name,orga
global_currentSectionName equs "\name"
global_currentSectionOrga = \orga
global_currentSectionSize = -1
section_\name_remaining = -1
  TRY_OPEN_SECTION
  OBJ \orga
tempint1 = (orga-global_objBase)
  SECTION_\name\??_IGNORE_{global_currentFileName}??\$tempint1\:
  endm

;=========
; end the current section
;=========

ENDS macro
  TRY_CLOSE_SECTION
  ENDS_{global_currentSectionName}??:
  OBJEND
  endm

;=======================================
; pretend to open a file we want to
; background for our hacks.
; the assembler can't actually do this,
; but it looks nice.
;=======================================

BACKGROUND macro fileName,base
global_objBase = \base
global_currentFileName equs "\fileName"
  endm

* BACKGROUND_STRING macro fileName,base
* global_objBase = \base
* global_currentFileName equs \fileName
*   endm

;=======================================
; file management
;=======================================

; register a file for easy reference
;
; refName = name used to refer to this file
; fName = encoded filename for use in labels.
;         replace '/' with '?s' and '.' with '?p'.
;         (i'd encode it automatically via the assembler if that was possible,
;         but it isn't.)
; oBase = load address of the file
REGISTER_FILE macro refName,fName,oBase
file_\refName_fileName equs "\fName"
file_\refName_orgBase = \oBase
  endm

; sets a file that was previously registered via REGISTER_FILE as the active
; file target for output
OPEN_FILE macro refName
global_currentOpenFileRefName equs "\refName"
  BACKGROUND {file_\refName_fileName}, file_\refName_orgBase
  endm

* OPEN_FILE_STRING macro refName
* global_currentOpenFileRefName equs "{refName}"
* tempstring1 equs "{global_currentOpenFileRefName}"
* tempstring2 equs "file_{tempstring1}_fileName"
*   BACKGROUND_STRING {tempstring2}, file_\refName_orgBase
*   endm

;=======================================
; arrays
;=======================================

MAKE_ARRAY macro name
;   if def(array_\name_size)
;     INFORM 3,"failed"
;   else
;     
;   endif
  ASSERT !def(array_\name_size)
array_\name_size = 0
  endm

ARRAY_PUSH_INT macro name,element
  if !def(array_\name_size)
    MAKE_ARRAY name
  endif
tempint1 = array_\name_size
; tempstr1 equs "array_\name_size"
;   PRINT "\tempint1"
array_\name_elem_\#tempint1 = element
array_\name_size = (tempint1 + 1)
  endm

ARRAY_PUSH_STRING macro name,element
  if !def(array_\name_size)
    MAKE_ARRAY name
  endif
tempint1 = array_\name_size
; tempstr1 equs element
; array_\name_elem_\#tempint1 equs "{tempstr1}"
array_\name_elem_\#tempint1 equs element
array_\name_size = (tempint1 + 1)
  endm

ARRAY_POP macro name
  ASSERT def(array_\name_size)
tempint1 = array_\name_size
  ASSERT (tempint1 > 0)
array_\name_size = (tempint1 - 1)
  endm

GET_ARRAY_SIZE macro name
retInt = array_\name_size
  endm

GET_ARRAY_ELEM_INT macro name,offset
  GET_ARRAY_SIZE name
  ASSERT (offset<retInt)
retInt = array_\name_elem_\offset
  endm

GET_ARRAY_ELEM_STRING macro name,offset
;   PRINT "name,offset"
; tempstr1 equs "array_\name_elem_\offset"
; retString equs "{{tempstr1}}"
  GET_ARRAY_SIZE name
  ASSERT (offset<retInt)
retString equs "{array_\name_elem_\offset}"
  endm

;=======================================
; auto-freespace
;=======================================

; this macro takes an array containing a list of freespace names
; and places 

; restrictions:
; - only local labels may be used (code is assembled twice in a loop
;   to determine the output size, so non-local labels will become
;   duplicates and generate an error)
; - any relative instructions must be capable of being assembled at
;   the position at which they fall within the specified optionalProtoOrg.
;   be very careful when using relative instructions to refer to external
;   labels.
; - any relative instructions must be capable of being assembled at
;   any point in any of the target freespaces

; initialize globals
autoFreeSpaceNumPseudoPasses = 0

AUTOFREESPACE_START macro fsArrayName,optionalProtoOrg
autoFreeSpace_targetArrayName equs "\fsArrayName\"
autoFreeSpace_passNum = 0
autoFreeSpace_targetSpaceName equs "(null)"
autoFreeSpace_targetSpaceSize = 0x7FFFFFFF
autoFreeSpace_protoOrg = 0x0
autoFreeSpace_allPassesDone = 0

  if narg > 1
autoFreeSpace_protoOrg = optionalProtoOrg
  endif
  
;   include "asm/generic/autofree_start.inc"
  
  endm

;=====
; 
;=====

AUTOFREESPACE_STARTSUB macro label
  if (autoFreeSpace_passNum == 0)
;     PRINT "here0"
    ; initial pass to get content size
    SECTION_IGNORE autoFreeSpace_pseudoSection_\#autoFreeSpaceNumPseudoPasses,autoFreeSpace_protoOrg
    ; create a parent label so that child labels generated during
    ; this pass will be distinct from those of the final pass
    autoFreeSpace_pseudoSection_parentLabel\#autoFreeSpaceNumPseudoPasses:
;     PRINT "here1"
  elseif (autoFreeSpace_passNum == 1)
    ; open the freespace we determined to be optimal
    OPEN_FREESPACE {autoFreeSpace_targetSpaceName}
    if narg > 0
      \label:
    endif
;     PRINT "here2: {autoFreeSpace_targetSpaceName}"
  endif
  
autoFreeSpace_contentOrigin = *
  
;   PRINT "here3"
  endm

;=====
; 
;=====

AUTOFREESPACE_ENDSUB macro
;   include "asm/generic/autofree_end.inc"
;   PRINT "end of instr"
  
; autoFreeSpace_contentSize = (*-autoFreeSpace_contentOrigin)
  
  if (autoFreeSpace_passNum == 0)
    ; first pass done:
    ; we now know the size of the content to be placed
; autoFreeSpace_contentSize = *
autoFreeSpace_contentSize = (*-autoFreeSpace_contentOrigin)
;     PRINTVAR autoFreeSpace_contentSize
    ENDS
    
    ; check all freespaces in the array and determine smallest one
    ; that can fit the content
    AUTOFREESPACE_GETSMALLESTARRAY
  elseif (autoFreeSpace_passNum == 1)
    ; content has been output, so close freespace
    CLOSE_FREESPACE
  endif
  
  ; increment pass num
autoFreeSpace_passNum = (autoFreeSpace_passNum+1)
;   PRINTVAR autoFreeSpace_passNum
  if (autoFreeSpace_passNum >= 2)
autoFreeSpace_allPassesDone = 1
  endif
  endm

;=====
; 
;=====

AUTOFREESPACE_GETSMALLESTARRAY macro
      GET_ARRAY_SIZE {autoFreeSpace_targetArrayName}
GETSMALLESTARRAY_arraySize = retInt
GETSMALLESTARRAY_arrayIterator = 0
      
      while (GETSMALLESTARRAY_arrayIterator<GETSMALLESTARRAY_arraySize)
;       PRINTVAR GETSMALLESTARRAY_arrayIterator
        GET_ARRAY_ELEM_STRING {autoFreeSpace_targetArrayName},\#GETSMALLESTARRAY_arrayIterator
autoFreeSpace_currentCheckArrayName equs "{retString}"
autoFreeSpace_currentCheckArraySize = freespace_{autoFreeSpace_currentCheckArrayName}_remaining
        
;         PRINT "{autoFreeSpace_currentCheckArrayName}:"
;         PRINTVAR autoFreeSpace_currentCheckArraySize
        if (autoFreeSpace_currentCheckArraySize >= autoFreeSpace_contentSize) && (autoFreeSpace_currentCheckArraySize < autoFreeSpace_targetSpaceSize)
autoFreeSpace_targetSpaceName equs "{autoFreeSpace_currentCheckArrayName}"
autoFreeSpace_targetSpaceSize = autoFreeSpace_currentCheckArraySize
        endif
        
autoFreeSpaceNumPseudoPasses=autoFreeSpaceNumPseudoPasses+1
        
GETSMALLESTARRAY_arrayIterator=GETSMALLESTARRAY_arrayIterator+1
      endw
  endm

;=====
; 
;=====

AUTOFREESPACE_INCBIN macro fsArrayName,label,filename
  
  AUTOFREESPACE_START \fsArrayName\
  while (autoFreeSpace_allPassesDone == 0)
  AUTOFREESPACE_STARTSUB \label\
    incbin \filename\
    @end:
    ; HACK: to make my life easier
    EVEN
  AUTOFREESPACE_ENDSUB
  endw
  
  endm

;=======================================
; make decompressor
;=======================================

MAKE_decmpRuxLz macro outPrefix
  ; a0 = src
  ; a1 = dst
  \outPrefix\_decmpRuxLz:
    PUSHREGS a0-a2/d0-d4/d7
      ; d4 = decompressed size
      moveq #3,d1
      bsr.s @decmpRuxLz_readSized
      move.l d0,d4
      
      @loopOverCommands:
        ; load new command word
        ; d3 = command word
        moveq #1,d1
        bsr.s @decmpRuxLz_readSized
        move.w d0,d3
        ; d7 = remaining bits counter
        move.w #15,d7
        @loopOverCommandBits:
          ; check next bit of command
          ; TODO: use btst with d7 for this?
          asl.w #1,d3
          bcs.s @notLiteral
          
          ; unset = literal
          @literal:
;             move.b (a0)+,d0
;             move.b d0,(a1)+
            move.b (a0)+,(a1)+
            ; decrement remaining counter
            subq.l #1,d4
;                beq @done
            bra.s @doNextCommandBit
          
          ; set = lookback
          @notLiteral:
            ; d3 = subcmd word
            moveq #1,d1
            bsr.s @decmpRuxLz_readSized
;              move d0,d3
            
            ; d1 = high nybble = length
            move.w d0,d1
            lsr.w #8,d1
            lsr.w #4,d1
            andi.b #$0F,d1
            ; if length == 0, fetch next byte and add 0x10 to get true length
            bne.s @lookbackLenNotZero
              move.b (a0)+,d1
              addi.w #0x10,d1
            @lookbackLenNotZero:
            ; note that value can be used as DBF counter as-is
            
            ; update remaining counter
            ext.l d1
            sub.l d1,d4
            subq.l #1,d4
            
            ; d2 = distance
            move.w d0,d2
            andi.l #$FFF,d2
            addq.w #1,d2
            
            ; a2 = copy src
            movea.l a1,a2
            suba.l d2,a2
            
            ; copy byte sequence
            @lookbackCopyLoop:
;               move.b (a2)+,d0
;               move.b d0,(a1)+
              move.b (a2)+,(a1)+
              dbf d1,@lookbackCopyLoop
          
          @doNextCommandBit:
          ; check if done
          tst.l d4
          beq.s @done
          ; iterate over 16 bits in source word
          dbf d7,@loopOverCommandBits 
        bra.s @loopOverCommands
      @done:
      
    POPREGS
    rts
      
    ; a0 = src
    ; d1 = count of bytes to read - 1
    ; returns d0 = result
    @decmpRuxLz_readSized:
      moveq #0,d0
      @loop:
        asl.l #8,d0
        move.b (a0)+,d0
        dbf d1,@loop
      rts
  endm

;=======================================
; utilities
;=======================================

SETVAR macro target,value
\target\ = \value\
  endm

INCVAR macro target
\target\ = \target\+1
  endm

SETSTR macro target,value
\target\ equs \value\
  endm

WRITE_LONG_IF_EXISTS macro target
  if def(\target\)
    dc.l \target\
  else
    dc.l 0
  endif
  endm

NUM2STR_sub macro digitNum,value
  if (value == 1)
retStr_\digitNum\ equs "1"
  elseif (value == 2)
retStr_\digitNum\ equs "2"
  elseif (value == 3)
retStr_\digitNum\ equs "3"
  elseif (value == 4)
retStr_\digitNum\ equs "4"
  elseif (value == 5)
retStr_\digitNum\ equs "5"
  elseif (value == 6)
retStr_\digitNum\ equs "6"
  elseif (value == 7)
retStr_\digitNum\ equs "7"
  elseif (value == 8)
retStr_\digitNum\ equs "8"
  elseif (value == 9)
retStr_\digitNum\ equs "9"
  else
retStr_\digitNum\ equs "0"
  endif
  endm

NUM2STR macro target
  ; HACK: to get minimal number of digits
  ; (\# pads to a minimum of 3 digits with zeroes)
  if (target<10)
    NUM2STR_sub 1,(target)
retStr equs "{retStr_1}"
  elseif (target<100)
    NUM2STR_sub 1,(target % 10)
    NUM2STR_sub 10,((target / 10) % 10)
retStr equs "{retStr_10}{retStr_1}"
  else
retStr equs "\#\target\"
  endif
  endm

OVERWRITE_NOP1 macro target
  SECTION_OVERWRITE OVERWRITE_NOP1_\@,\target\
    nop
  ENDS
  endm

OVERWRITE_NOP2 macro target
  SECTION_OVERWRITE OVERWRITE_NOP2_\@,\target\
    nop
    nop
  ENDS
  endm

OVERWRITE_NOP3 macro target
  SECTION_OVERWRITE OVERWRITE_NOP3_\@,\target\
    nop
    nop
    nop
  ENDS
  endm

INCBIN_WITH_LABELS macro filename,label
  \label\:
    incbin \filename\
  \label\_end:
  endm

;   TBufStream ofs;
;   for (int i = 0; i < 256; i++) {
;     double value = (((double)PI * (double)2) / 256) * i;
;     value = std::sin(value);
;     int intVal = (value * 0x7FFF);
;     ofs.writes16be(intVal);
;   }
;   ofs.seek(0);
;   binToDcw(ofs, std::cout);
; yes yes my math is slightly off, it will never matter
MAKE_SINE_TABLE macro
  dc.w $0000,$0324,$0647,$096A,$0C8B,$0FAB,$12C7,$15E1
  dc.w $18F8,$1C0B,$1F19,$2223,$2527,$2826,$2B1E,$2E10
  dc.w $30FB,$33DE,$36B9,$398C,$3C56,$3F16,$41CD,$447A
  dc.w $471C,$49B3,$4C3F,$4EBF,$5133,$539A,$55F4,$5842
  dc.w $5A81,$5CB3,$5ED6,$60EB,$62F1,$64E7,$66CE,$68A5
  dc.w $6A6C,$6C23,$6DC9,$6F5E,$70E1,$7254,$73B5,$7503
  dc.w $7640,$776B,$7883,$7989,$7A7C,$7B5C,$7C29,$7CE2
  dc.w $7D89,$7E1C,$7E9C,$7F08,$7F61,$7FA6,$7FD7,$7FF5
  dc.w $7FFF,$7FF5,$7FD7,$7FA6,$7F61,$7F08,$7E9C,$7E1C
  dc.w $7D89,$7CE2,$7C29,$7B5C,$7A7C,$7989,$7883,$776B
  dc.w $7640,$7503,$73B5,$7254,$70E1,$6F5E,$6DC9,$6C23
  dc.w $6A6C,$68A5,$66CE,$64E7,$62F1,$60EB,$5ED6,$5CB3
  dc.w $5A81,$5842,$55F4,$539A,$5133,$4EBF,$4C3F,$49B3
  dc.w $471C,$447A,$41CD,$3F16,$3C56,$398C,$36B9,$33DE
  dc.w $30FB,$2E10,$2B1E,$2826,$2527,$2223,$1F19,$1C0B
  dc.w $18F8,$15E1,$12C7,$0FAB,$0C8B,$096A,$0647,$0324
  dc.w $0000,$FCDC,$F9B9,$F696,$F375,$F055,$ED39,$EA1F
  dc.w $E708,$E3F5,$E0E7,$DDDD,$DAD9,$D7DA,$D4E2,$D1F0
  dc.w $CF05,$CC22,$C947,$C674,$C3AA,$C0EA,$BE33,$BB86
  dc.w $B8E4,$B64D,$B3C1,$B141,$AECD,$AC66,$AA0C,$A7BE
  dc.w $A57F,$A34D,$A12A,$9F15,$9D0F,$9B19,$9932,$975B
  dc.w $9594,$93DD,$9237,$90A2,$8F1F,$8DAC,$8C4B,$8AFD
  dc.w $89C0,$8895,$877D,$8677,$8584,$84A4,$83D7,$831E
  dc.w $8277,$81E4,$8164,$80F8,$809F,$805A,$8029,$800B
  dc.w $8001,$800B,$8029,$805A,$809F,$80F8,$8164,$81E4
  dc.w $8277,$831E,$83D7,$84A4,$8584,$8677,$877D,$8895
  dc.w $89C0,$8AFD,$8C4B,$8DAC,$8F1F,$90A2,$9237,$93DD
  dc.w $9594,$975B,$9932,$9B19,$9D0F,$9F15,$A12A,$A34D
  dc.w $A57F,$A7BE,$AA0C,$AC66,$AECD,$B141,$B3C1,$B64D
  dc.w $B8E4,$BB86,$BE33,$C0EA,$C3AA,$C674,$C947,$CC22
  dc.w $CF05,$D1F0,$D4E2,$D7DA,$DAD9,$DDDD,$E0E7,$E3F5
  dc.w $E708,$EA1F,$ED39,$F055,$F375,$F696,$F9B9,$FCDC
  endm
