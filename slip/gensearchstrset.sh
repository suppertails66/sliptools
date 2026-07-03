set -o errexit

make searchstrmaker_md

function makeSearchStr() {
  infile=$1
  name=$2
  start=$3
  end=$4
  
  echo "  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,"
  echo "    \"${name}\","
  ./searchstrmaker_md "$infile" -s "$start" -f "$end"
  echo "    );"
}

function makeWordReadDefine() {
  baseValName=$1
  baseValRefAddr=$2
  offsetValRefAddr=$3
  defName=$4
  
  echo "  output2bDefineReadFromStream(ifs,"
  echo "    defMap.at(\"${baseValName}\").intVal - loadAddr + ($offsetValRefAddr - $baseValRefAddr),"
  echo "    oss, defMap, definePrefix, \"${defName}\");"
}

function makeByteReadDefine() {
  baseValName=$1
  baseValRefAddr=$2
  offsetValRefAddr=$3
  defName=$4
  
  echo "  output1bDefineReadFromStream(ifs,"
  echo "    defMap.at(\"${baseValName}\").intVal - loadAddr + ($offsetValRefAddr - $baseValRefAddr),"
  echo "    oss, defMap, definePrefix, \"${defName}\");"
}

function makeRelativeWordDefine() {
  baseValName=$1
  baseValRefAddr=$2
  offsetValRefAddr=$3
  defName=$4
  
  echo "  output2bDefine(oss, defMap, definePrefix,"
  echo "    \"${defName}\","
  echo "    defMap.at(\"${baseValName}\").intVal + ($offsetValRefAddr - $baseValRefAddr));"
#  echo "      + ($offsetValRefAddr - $baseValRefAddr));"
}



# makeSearchStr "disasm/OP02.txt" "finishSpriteTable" 0x00208FEE 0x00209000
# makeSearchStr "disasm/OP02.txt" "resetSpriteTable" 0x00209000 0x00209012
# makeSearchStr "disasm/V002.txt" "resetSpriteTable_type2" 0x00205C3E 0x00205C70
# makeSearchStr "disasm/V007.txt" "resetSpriteTable_type3" 0x002003BA 0x002003E4
# makeSearchStr "disasm/OP02.txt" "sceneCdAudioStart" 0x00200074 0x00200080
# makeSearchStr "disasm/OP02.txt" "sceneResetRoutines" 0x0020887E 0x00208978
# makeSearchStr "disasm/OP02.txt" "doFadeOut" 0x00200396 0x002003DC



#makeSearchStr "disasm/LOAD.txt" "stdPrint_type1" 0x0020119A 0x00201220
#makeSearchStr "disasm/CLAS.txt" "stdPrint_type2" 0x00200E5C 0x00200EEC
#makeSearchStr "disasm/SMP0.txt" "stdPrint_type3" 0x00205E38 0x00205E94
# makeSearchStr "disasm/T001.txt" "altPrint" 0x00202766 0x002027FA
# makeSearchStr "disasm/LOAD.txt" "dlogDelay_type1" 0x00201688 0x002016B6
# makeSearchStr "disasm/P001.txt" "dlogDelay_type2" 0x00FFB59E 0x00FFB5DC
# makeSearchStr "disasm/T001.txt" "dlogDelay_type3" 0x0020243E 0x00202492
# makeSearchStr "disasm/CLAS.txt" "dlogDelay_type4" 0x002012E8 0x0020131E

# makeSearchStr "disasm/T001.txt" "updatePcmPlaybackPos" 0x00200AE4 0x00200B12

# makeSearchStr "disasm/P001.txt" "fontInitSnippet" 0x00FF408C 0x00FF40A4

# makeSearchStr "disasm/P001.txt" "moveLipUpSnippet" 0x00FF4BEC 0x00FF4C00
# makeSearchStr "disasm/P001.txt" "moveLipDownSnippet" 0x00FF4C2C 0x00FF4C46
# makeSearchStr "disasm/P001.txt" "moveLipLeftSnippet" 0x00FF4C6E 0x00FF4C82
# makeSearchStr "disasm/P001.txt" "moveLipRightSnippet" 0x00FF4CAC 0x00FF4CC0
# makeSearchStr "disasm/P001.txt" "moveLipUpSnippet" 0x00FF4BC0 0x00FF4C00
# makeSearchStr "disasm/P001.txt" "moveLipDownSnippet" 0x00FF4C00 0x00FF4C46
# makeSearchStr "disasm/P001.txt" "moveLipLeftSnippet" 0x00FF4C46 0x00FF4C82
# makeSearchStr "disasm/P001.txt" "moveLipRightSnippet" 0x00FF4C82 0x00FF4CC0
# makeSearchStr "disasm/P001.txt" "handlePendingTalkInteraction" 0x00FF831E 0x00FF83AA
# makeSearchStr "disasm/P001.txt" "handlePendingLookInteraction" 0x00FF82AE 0x00FF831E
# makeSearchStr "disasm/P001.txt" "seekNext8000" 0x00FF8402 0x00FF840C
# makeSearchStr "disasm/P001.txt" "handleOverworldCButtonPressSnippet" 0x00FF49DE 0x00FF4A00
# makeSearchStr "disasm/P001.txt" "openMsgWindow" 0x00FFA622 0x00FFA686
# makeSearchStr "disasm/P001.txt" "closeMsgWindow" 0x00FFA55C 0x00FFA622
# makeSearchStr "disasm/LOAD.txt" "printDialogueString_load" 0x0020153A 0x002015A6
# makeSearchStr "disasm/LOAD.txt" "printSystemString_load" 0x00201606 0x00201688

# # also used in LOAD, though prefixed by one additional instruction
# # (which we should be able to simply ignore for replacement purposes)
# makeSearchStr "disasm/P001.txt" "printDialogueString_map" 0x00FFB456 0x00FFB4BC
# makeSearchStr "disasm/P001.txt" "printSystemString_map" 0x00FFB51C 0x00FFB59E
# # CLAS, ROOM, T***
# makeSearchStr "disasm/T001.txt" "printDialogueString_talk" 0x0020236C 0x002023DE
# makeSearchStr "disasm/T001.txt" "printSystemString_talk" 0x00202B24 0x00202B92
# makeSearchStr "disasm/SMP0.txt" "printSystemString_battle_type1" 0x002055EE 0x00205676
# makeSearchStr "disasm/SMP0.txt" "printSystemString_battle_type2" 0x00205C0C 0x00205C94
# makeSearchStr "disasm/SMP0.txt" "printSystemString_battle_type3" 0x0020617C 0x00206204

# CLAS, ROOM
# makeSearchStr "disasm/CLAS.txt" "doDialogueWait_clas" 0x0020131E 0x002013C0
# makeSearchStr "disasm/LOAD.txt" "doDialogueWait_load" 0x002016B6 0x00201734
# makeSearchStr "disasm/P001.txt" "doDialogueWait_map" 0x00FFB5DC 0x00FFB682
# makeSearchStr "disasm/T001.txt" "doDialogueWait_talk" 0x00202492 0x00202544

# makeSearchStr "disasm/P001.txt" "loadSecondaryPortraitTilemap" 0x00FFA192 0x00FFA1E4
# makeSearchStr "disasm/P001.txt" "loadSecondaryPortraitGrp" 0x00FFA142 0x00FFA192

# makeSearchStr "disasm/TI01.txt" "loadEpTitleGrp" 0x00200186 0x0020019E
# makeSearchStr "disasm/TI01.txt" "loadEpTitleTilemap" 0x0020019E 0x002001D6

# makeSearchStr "disasm/T001.txt" "loadInterfaceGrp" 0x00201F18 0x00201F30
# makeSearchStr "disasm/T001.txt" "pcmClipEndWaitLoop" 0x00200802 0x00200820

# makeSearchStr "disasm/P001.txt" "loadSavedGame" 0x00FF46D6 0x00FF479A


