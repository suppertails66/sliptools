    if (autoFreeSpace_passNum == 0)
      ; first pass done:
      ; we now know the size of the content to be placed
autoFreeSpace_contentSize = *
      ENDS
      
      ; check all freespaces in the array and determine smallest one
      ; that can fit the content
      
      ;freespace_\name_pos, freespace_\name_remaining
      GET_ARRAY_SIZE {autoFreeSpace_targetArrayName}
arraySize = retInt
arrayIterator = 0
      while (arrayIterator<arraySize)
        GET_ARRAY_ELEM_STRING {autoFreeSpace_targetArrayName},\#arrayIterator
autoFreeSpace_currentCheckArrayName equs "{retString}"
autoFreeSpace_currentCheckArraySize = freespace_{autoFreeSpace_currentCheckArrayName}_remaining
        
        PRINT "{autoFreeSpace_currentCheckArrayName}:"
        PRINTVAR autoFreeSpace_currentCheckArraySize
        if (autoFreeSpace_currentCheckArraySize < autoFreeSpace_targetSpaceSize)
autoFreeSpace_targetSpaceName equs "{autoFreeSpace_currentCheckArrayName}"
autoFreeSpace_targetSpaceSize = autoFreeSpace_currentCheckArraySize
        endif
        
autoFreeSpaceNumPseudoPasses=autoFreeSpaceNumPseudoPasses+1
        
arrayIterator=arrayIterator+1
      endw
    elseif (autoFreeSpace_passNum == 1)
      ; content has been output, so close freespace
      CLOSE_FREESPACE
    endif
    
    ; increment pass num
autoFreeSpace_passNum = (autoFreeSpace_passNum+1)
  endw
