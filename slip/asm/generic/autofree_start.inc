  while (autoFreeSpace_passNum < 2)
    if (autoFreeSpace_passNum == 0)
      PRINT "here0"
      ; initial pass to get content size
      SECTION_IGNORE autoFreeSpace_pseudoSection_\#autoFreeSpaceNumPseudoPasses,autoFreeSpace_protoOrg
      ; create a parent label so that child labels generated during
      ; this pass will be distinct from those of the final pass
      autoFreeSpace_pseudoSection_parentLabel\#autoFreeSpaceNumPseudoPasses:
      PRINT "here1"
    elseif (autoFreeSpace_passNum == 1)
      ; open the freespace we determined to be optimal
      OPEN_FREESPACE {autoFreeSpace_targetSpaceName}
      PRINT "here2"
    endif
    PRINT "here3"
