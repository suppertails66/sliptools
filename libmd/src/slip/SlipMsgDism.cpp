#include "slip/SlipMsgDism.h"
#include "slip/SlipMsgDismException.h"
#include "slip/SlipMsgConsts.h"
#include "util/TStringConversion.h"
#include "util/TBufStream.h"
#include "util/TParse.h"
#include "util/TSjis.h"
#include "exception/TGenericException.h"
#include <list>
#include <iostream>

using namespace BlackT;

namespace Md {


std::string SlipMsgDismEntry
  ::getStringForm(const TThingyTable& table,
      bool doScriptConversion, SlipMsgConsts::Font font,
      SlipMsgConsts::ShortKanaType shortKanaType,
      const BlackT::TThingyTable* table_1bsjis_hiragana,
      const BlackT::TThingyTable* table_1bsjis_katakana,
      const BlackT::TThingyTable* table_2bsjis_hiraganaToKatakana,
      const BlackT::TThingyTable* table_2bsjis_katakanaToHiragana) const {
  std::string result;
  
  switch (type) {
  case type_string:
  {
    TBufStream ifs;
    ifs.writeString(content);
    ifs.seek(0);
    while (!ifs.eof()) {
      // HACK: deal with special remapping for 1b sjis sequences in 12x16 and
      // 8x16 fonts
/*      if (doScriptConversion && (font != SlipMsgConsts::font_8x8)) {
        int next = ifs.readu8();
        ifs.seekoff(-1);
        if ((next < 0xA0) || (next > 0xDF)) {
          
        }
        else {
          const BlackT::TThingyTable* srcTable = NULL;
          switch (shortKanaType) {
          case SlipMsgConsts::shortKanaType_hiragana:
            srcTable = table_1bsjis_hiragana;
            break;
          case SlipMsgConsts::shortKanaType_katakana:
            srcTable = table_1bsjis_katakana;
            break;
          default:
            break;
          }
          
          TThingyTable::MatchResult matchResult = srcTable->matchId(ifs);
          if (matchResult.id == -1) {
            throw TGenericException(T_SRCANDLINE,
                                        "SlipMsgDismEntry::getStringForm()",
                                        "Could not match 1b SJIS symbol");
          }
          
          std::string output = srcTable->getEntry(matchResult.id);
          
          // the above sequence may actually have mapped to a diacriticed
          // hiragana character which must now be remapped to katakana
          if (shortKanaType == SlipMsgConsts::shortKanaType_katakana) {
            
//            std::cerr << output << std::endl;
            
            TThingyTable::MatchResult matchResult
              = srcTable->matchTableEntry(output);
            if ((matchResult.id != -1)
                && table_2bsjis_hiraganaToKatakana->hasEntry(matchResult.id)) {
//              std::cerr << "match: " << std::hex << matchResult.id << std::endl;
              result += table_2bsjis_hiraganaToKatakana->getEntry(matchResult.id);
              continue;
            }
          }
          
          result += output;
          continue;
        }
      }*/
      
      TThingyTable::MatchResult matchResult = table.matchId(ifs);
      
      if (matchResult.id == -1) {
        throw TGenericException(T_SRCANDLINE,
                                    "SlipMsgDismEntry::getStringForm()",
                                    "Could not match symbol");
      }
      
      std::string output = table.getEntry(matchResult.id);
      
      // shortKanaType actually applies to ALL kana types.
      // check if input is convertable from hiragana to katakana, and do
      // so if applicable.
/*      if (doScriptConversion && (font != SlipMsgConsts::font_8x8)
          && (shortKanaType == SlipMsgConsts::shortKanaType_katakana)) {
        TBufStream ifs;
        ifs.writeString(output);
        ifs.seek(0);
        
//        std::cerr << ": ";
//        while (!ifs.eof()) std::cerr << " " << std::hex << (int)(unsigned char)ifs.get();
//        std::cerr << std::endl;
//        ifs.seek(0);
        
        // see if the string we acquired as a result of the above can be
        // reverse-mapped to a hiragana entry
        TThingyTable::MatchResult matchResult
          = table_2bsjis_katakanaToHiragana->matchTableEntry(ifs);
        
        // if so, output the string corresponding to the matching katakana
        // codepoint
        if (matchResult.id != -1) {
          std::string output = table.getEntry(matchResult.id);
//          std::cerr << output << std::endl;
          result += output;
          continue;
        }
      }*/
      
//      std::cerr << std::hex << matchResult.id << std::endl;
      result += output;
    }
  }
    break;
  case type_literalString:
  {
    result += content;
  }
    break;
  case type_op:
  {
    // op
    if (!table.hasEntry(opNum)) {
      throw TGenericException(T_SRCANDLINE,
                                  "SlipMsgDismEntry::getStringForm()",
                                  std::string("Could not match op: ")
                                  + TStringConversion::intToString(opNum,
                                      TStringConversion::baseHex));
    }
    result += table.getEntry(opNum);
    // args
    for (int i = 0; i < content.size(); i++) {
      int value = (unsigned char)content[i];
      result += (std::string("<$")
        + TStringConversion::intToFixedWHexString(value, 2)
        + ">");
    }
  }
    break;
  case type_null:
  {
    result += table.getEntry(0x00);
  }
    break;
  default:
    throw TGenericException(T_SRCANDLINE,
                                "SlipMsgDismEntry::getStringForm()",
                                "Illegal type");
    break;
  }
  
  return result;
}

TThingyTable::MatchResult SlipMsgDismEntry::hiraganaToKatakana(
    TStream& ifs,
    const BlackT::TThingyTable* table_2bsjis_hiraganaToKatakana) {
  TThingyTable::MatchResult result;
  result.id = -1;
  result.size = 0;
  if (table_2bsjis_hiraganaToKatakana == NULL) {
    return result;
  }
  
//  if (ifs.remaining() >= 2) {
//    std::cerr << std::hex << (int)(unsigned char)ifs.peek() << std::endl;
//  }
  
  result = table_2bsjis_hiraganaToKatakana->matchId(ifs);
  return result;
}

SlipMsgDism::SlipMsgDism()
  : msgType(0),
    msgTypeArg(0),
    msgStartOffset(0),
    msgContentStartOffset(0),
    msgFirstStringStartOffset(-1),
    msgEndOffset(0),
    doScriptConversion(true),
    scriptMode(SlipMsgConsts::mode_raw),
    font(SlipMsgConsts::font_12x16),
    shortKanaType(SlipMsgConsts::shortKanaType_hiragana),
    prepOp07Activated(false),
    // FIXME: something in map05 table0 actually depends on the initial state
    // of this being correct -- is this right?
    oldFont(SlipMsgConsts::font_12x16),
//    frontTable(NULL),
//    backTable(NULL),
//    usingFrontPage(NULL),
    table_main(NULL)
/*    table_12x16_raw(NULL),
    table_8x8_raw(NULL),
    table_8x16_raw(NULL),
    table_12x16_prep(NULL),
    table_8x8_prep(NULL),
    table_8x16_prep(NULL),
    table_1bsjis_hiragana(NULL),
    table_1bsjis_katakana(NULL)*/ {
  resetFontState();
}

void SlipMsgDism::dism(BlackT::TStream& ifs,
          const BlackT::TThingyTable& table) {
  if (ifs.eof()) {
    throw SlipMsgDismException(T_SRCANDLINE,
                                "SlipMsgDism::dism()",
                                "out of space");
  }
  
  msgStartOffset = ifs.tell();
  
  msgContentStartOffset = ifs.tell();
  
  // try to read data
  while (true) {
    if (ifs.eof()) {
      throw SlipMsgDismException(T_SRCANDLINE,
                                  "SlipMsgDism::dism()",
                                  "out of space");
    }
    
    int basePos = ifs.tell();
    SlipMsgDismEntry entry;
    
//    bool nullCharsAllowed = false;
//    if (dismMode == dismMode_raw) nullCharsAllowed = true;

/*    if (usingFrontPage != NULL) {
      if (*usingFrontPage) srcTable = frontTable;
      else srcTable = backTable;
    }*/
    const TThingyTable* srcTable = getTargetTable();
    if (srcTable == NULL) srcTable = &table;
    
    std::string strContent;
    // null strings need to be preserved
    if (tryStringRead(ifs, *srcTable, strContent)
        && (strContent.size() > 0)
        ) {
      entry.type = SlipMsgDismEntry::type_string;
      entry.content = strContent;
      entries.push_back(entry);
      
      if (msgFirstStringStartOffset == -1)
        msgFirstStringStartOffset = basePos;
      
      continue;
    }
    else {
      ifs.seek(basePos);
    }
    
    // not a string: check for ops
    
    // terminator
    int opNum = ifs.readu8();
    
    if (opNum == SlipMsgConsts::opcode_end) break;
    
    if (!SlipMsgConsts::isOp(scriptMode, opNum)) {
      throw SlipMsgDismException(T_SRCANDLINE,
                                  "SlipMsgDism::dism()",
                                  "not valid string");
    }
    
    int opArgsSize = SlipMsgConsts::getOpArgsSize(scriptMode, opNum);
    if (ifs.remaining() < opArgsSize) {
      throw SlipMsgDismException(T_SRCANDLINE,
                                  "SlipMsgDism::dism()",
                                  "not enough space for op args");
    }
    
    // TODO: check for VARDIGIT args?
    
    entry.type = SlipMsgDismEntry::type_op;
    entry.opNum = opNum;
    for (int i = 0; i < opArgsSize; i++) entry.content += ifs.get();
    
    // validate op arguments
    // TODO?
    
    updateFontStateForOp(opNum);
    
    entries.push_back(entry);
    
    // check for special terminators
    // TODO?
//    if (opNum == SlipMsgConsts::opcode_jump) break;
//    if (opNum == SlipMsgConsts::opcode_subop1B_end) break;
  }
  
  msgEndOffset = ifs.tell();
}

std::string SlipMsgDism::getHexByte(BlackT::TStream& ifs) {
  std::string str = TStringConversion::intToString(ifs.readu8(),
    TStringConversion::baseHex).substr(2, std::string::npos);
  while (str.size() < 2) str = std::string("0") + str;
  return std::string("<$") + str + ">";
}

bool SlipMsgDism::hasStringContent() const {
  for (SlipMsgDismEntryCollection::const_iterator it = entries.cbegin();
       it != entries.cend();
       ++it) {
    if (it->type == SlipMsgDismEntry::type_string) return true;
  }
  
  return false;
}

void SlipMsgDism::stripInitialNonStringContent() {
  SlipMsgDismEntryCollection oldEntries = entries;
  entries.clear();
  
  SlipMsgDismEntryCollection::iterator it = oldEntries.begin();
  while (it != oldEntries.end()) {
    if (it->type == SlipMsgDismEntry::type_string) break;
//    if ((it->type == SlipMsgDismEntry::type_op)
//        && (it->opNum == SlipMsgConsts::)) break;
    
    ++it;
  }
  
  while (it != oldEntries.end()) {
    entries.push_back(*it);
    ++it;
  }
  
  msgContentStartOffset = msgFirstStringStartOffset;
}

std::string SlipMsgDism::getStringForm(const TThingyTable& table,
                            bool noAutoLinebreak) {
  std::string result;
  
  int lineNum = 0;
  for (SlipMsgDismEntryCollection::const_iterator it = entries.cbegin();
       it != entries.cend();
       ++it) {
    const SlipMsgDismEntry& item = *it;
    
    if (item.type == SlipMsgDismEntry::type_op) {
      int linebreakCount
        = SlipMsgConsts::numDismPreOpLinebreaks(scriptMode, item.opNum);
      for (int i = 0; i < linebreakCount; i++) {
        result += "\n";
      }
    }
    
/*    if (!noAutoLinebreak
        && (item.type == SlipMsgDismEntry::type_op)
        && (item.opNum == SlipMsgConsts::opcode_br)
        && (lineNum == 4)) {
      // HACK: replace box-breaking linebreaks with an alternate sequence
      // to explicitly notate that a box break should occur here
      // (for use in the translation)
//      result += "\\p";
      result += "#BOXPAUSE()";
    }
    else {*/
      result += item.getStringForm(table, doScriptConversion, font,
        shortKanaType);
//    }
    
    if (item.type == SlipMsgDismEntry::type_op) {
      int linebreakCount
        = SlipMsgConsts::numDismPostOpLinebreaks(scriptMode, item.opNum);
      for (int i = 0; i < linebreakCount; i++) {
        result += "\n";
      }
      
      if (item.opNum == SlipMsgConsts::opcode_br) {
//        result += "\n";
        ++lineNum;
        
        // text boxes are automatically broken every three lines
/*        if (!noAutoLinebreak
            && (lineNum >= 3)) {
          result += "\n";
          lineNum = 0;
        }*/
      }
    }
  }
  
  // strip trailing linebreaks
  while (result.back() == '\n') result = result.substr(0, result.size() - 1);
  
  return result;
}

SlipSubStringCollection SlipMsgDism::getSplitStringForm(
    const BlackT::TThingyTable& table) {
  resetFontState();
  SlipSubStringCollection result;
  
  SlipMsgDismEntryCollection::const_iterator it = entries.cbegin();
  int lineNum = 0;
  int portraitNum = -1;
  while (it != entries.cend()) {
    generateNextSubStrings(entries, it, table, result, lineNum, portraitNum);
  }
  
  return result;
}

bool SlipMsgDism::tryStringRead(BlackT::TStream& ifs,
                                 const BlackT::TThingyTable& table,
                                 std::string& dst) {
  if (ifs.eof()) return false;
  
  while (!ifs.eof()) {
    unsigned int basePos = ifs.tell();
    
    // any special validity checks go here...
    
    ifs.seek(basePos);
    
    // check for valid terminating content
    // (any op, including terminator)
//    unsigned char first = ifs.peek();
    int first = ifs.readu8();
    ifs.seekoff(-1);
    
//    if ((first >= SlipMsgConsts::opcodeBase)
//        && (first < SlipMsgConsts::opcodeRangeEnd)) {
    if (SlipMsgConsts::isOp(scriptMode, first)) {
      bool ignore = false;
      
      if (!ignore)
        return true;
    }
    
    // HACK: deal with special remapping for 1b sjis sequences in 12x16 and
    // 8x16 fonts
/*    if (doScriptConversion && (font != SlipMsgConsts::font_8x8)) {
      int next = ifs.readu8();
      ifs.seekoff(-1);
      if ((next < 0xA0) || (next > 0xDF)) {
        
      }
      else {
        const BlackT::TThingyTable* srcTable = NULL;
        switch (shortKanaType) {
        case SlipMsgConsts::shortKanaType_hiragana:
          srcTable = table_1bsjis_hiragana;
          break;
        case SlipMsgConsts::shortKanaType_katakana:
          srcTable = table_1bsjis_katakana;
          break;
        default:
          break;
        }
        
        TThingyTable::MatchResult matchResult = srcTable->matchId(ifs);
        if (matchResult.id == -1) {
          return false;
        }
        
        ifs.seekoff(-matchResult.size);
        for (int i = 0; i < matchResult.size; i++)
          dst += ifs.get();
//        dst += srcTable->getEntry(matchResult.id);
        
        continue;
      }
    }*/
    
    // try to match next character
    TThingyTable::MatchResult matchResult = table.matchId(ifs);
    if (matchResult.id == -1) {
      std::cerr << "rejecting: " << std::hex << ifs.tell() << " " << std::hex << (int)(unsigned char)ifs.peek() << " " << first << std::endl;
      return false;
    }
    
    // if matched, add raw content
    ifs.seekoff(-matchResult.size);
    for (int i = 0; i < matchResult.size; i++)
      dst += ifs.get();
    
    // if EOF, string is not terminated and therefore invalid
//    if (ifs.eof()) return false;
  }
  
  return false;
}

void SlipMsgDism::generateNextSubStrings(
    const SlipMsgDismEntryCollection& input,
    SlipMsgDismEntryCollection::const_iterator& it,
    const BlackT::TThingyTable& table,
    SlipSubStringCollection& dst,
    int& lineNum,
    int& portraitNum) {
  SlipSubString result;
//  int lineNum = 0;
  bool typeSet = false;
  bool needsAutoPause = false;
  int pendingNumLinebreaks = 0;
  bool fullyTerminated = false;
  bool cleared = false;
  int startingLineNum = lineNum;
  while (it != input.cend()) {
    const SlipMsgDismEntry& item = *it;
//    const TThingyTable* srcTable = &table;
    
    // HACK: wait commands followed by a linebreak start a new box of text
    // (the linebreak is necessary to keep text from continuing on the
    // current line).
    // we don't want to have to deal with those extra linebreaks, so we
    // detect this combination and avoid inlineing it.
/*    bool previousWasWait = false;
    if (it != input.cbegin()) {
      --it;
      previousWasWait = ((it->type == SlipMsgDismEntry::type_op)
          && (it->opNum == SlipMsgConsts::opcode_wait));
      ++it;
    }*/
    
    const TThingyTable* srcTable = getTargetTable();
    if (srcTable == NULL) srcTable = &table;
    
    if (!typeSet) {
      if (item.type == SlipMsgDismEntry::type_op) {
        
        // linebreaks that IMMEDIATELY FOLLOW a wait command are not inlineable
/*        if (previousWasWait && (item.opNum == SlipMsgConsts::opcode_br)) {
          result.visible = false;
        }
        else*/ if (SlipMsgConsts::isInlineableOp(scriptMode, item.opNum)) {
          result.visible = true;
        }
        else {
          result.visible = false;
        }
      }
      else {
        // literal
        result.visible = true;
      }
      
      typeSet = true;
      continue;
    }
    else {
      if (item.type == SlipMsgDismEntry::type_op) {
        bool isInlineable = SlipMsgConsts::isInlineableOp(scriptMode, item.opNum);
        
/*        if (previousWasWait && (item.opNum == SlipMsgConsts::opcode_br)) {
          isInlineable = false;
        }*/
        
        if ((item.opNum == SlipMsgConsts::opcode_end)) {
          fullyTerminated = true;
        }
//        else if (item.opNum == SlipMsgConsts::opcode_clear) {
//          cleared = true;
//        }
        
        if (result.visible && !isInlineable) {
          break;
        }
        else if (!result.visible && isInlineable) {
          break;
        }
      }
      else {
        // literal
        if (!result.visible) {
          break;
        }
      }
    }
    
    ++it;
    
    if (item.type == SlipMsgDismEntry::type_op) {
//      if (item.opNum == SlipMsgConsts::opcode_wait)
//        lastWasWait = true;
//      else
//        lastWasWait = false;
      
      updateFontStateForOp(item.opNum);
      
      int linebreakCount
        = SlipMsgConsts::numDismPreOpLinebreaks(scriptMode, item.opNum);
      for (int i = 0; i < linebreakCount; i++) {
        result.content += "\n";
      }
    }
//    else {
//      lastWasWait = false;
//    }
    
/*    if ((item.type == SlipMsgDismEntry::type_op)
        && ((item.opNum == SlipMsgConsts::opcode_textModeFull)
//            || (item.opNum == SlipMsgConsts::opcode_textMode8x8)
            || (item.opNum == SlipMsgConsts::opcode_textModeHalf)
            || (item.opNum == SlipMsgConsts::opcode_printModeKatakana)
            || (item.opNum == SlipMsgConsts::opcode_printModeHiragana)
            || (item.opNum == SlipMsgConsts::opcode_restoreTextMode)
            )) {
      // don't place in the output.
      // 8x8 commands get kept because they're rarely used and do matter
      // for our purposes.
    }
    else*/ if ((item.type == SlipMsgDismEntry::type_op)
        && (item.opNum == SlipMsgConsts::opcode_br)) {
      result.content += item.getStringForm(*srcTable,
        doScriptConversion, font,
        shortKanaType);
    }
    else {
      result.content += item.getStringForm(*srcTable,
        doScriptConversion, font,
        shortKanaType);
    }
    
    if (item.type == SlipMsgDismEntry::type_op) {
      if (item.opNum != SlipMsgConsts::opcode_br) {
        int linebreakCount
          = SlipMsgConsts::numDismPostOpLinebreaks(scriptMode, item.opNum);
        
        for (int i = 0; i < linebreakCount; i++) {
          result.content += "\n";
        }
      }
      
      if (item.opNum == SlipMsgConsts::opcode_br) {
        result.content += "\n";
        ++lineNum;
        ++pendingNumLinebreaks;
      }
    }
  }
  
  if (it == input.cend())
    fullyTerminated = true;
  
  // strip trailing linebreaks
  while (result.content.back() == '\n')
    result.content = result.content.substr(0, result.content.size() - 1);
  
  // convert nametags to prefixes.
  // nametags:
  // - appear on the first line only
  // - MAY begin with op10 (set speed) followed by ascii "0"
  // - begin with op16 (set color to 2)
  // - end with op14 (set color to 0) followed by a linebreak
  // - contain only literals (no opcodes) between start and end
  // TODO: new logic
  
  const TThingyTable* srcTable = getTargetTable();
  if (srcTable == NULL) srcTable = &table;
  
  SymbolList rawContent;
  reverseDismLiteralString(result.content, *srcTable, rawContent);
  SymbolListSequence splitSeq;
//    splitNametag(rawContent, *srcTable, splitSeq, srcTable->getEntry(0xED00), 8);
  splitSymbolList(rawContent, "\n", splitSeq);
  
  int prefix_startPoint = 0;
  int prefix_endPoint = 0;
  
  if ((splitSeq.size() >= 1) && (splitSeq[0].size() >= 1)
  		) {
    for (int i = 0; i < splitSeq[0].size(); i++) {
      if (splitSeq[0][i].compare("「") == 0) {
        prefix_endPoint = i + 1;
        break;
      }
    }
  }
  
  int suffix_endLine = splitSeq.size() - 1;
  int suffix_startPoint = 0;
  int suffix_endPoint = 0;
  
  if (splitSeq.size() >= 1) {
    for (int i = splitSeq[suffix_endLine].size() - 1; i >= 0; i--) {
      if (splitSeq[suffix_endLine][i].compare("」") == 0) {
        suffix_startPoint = i;
        suffix_endPoint = splitSeq[suffix_endLine].size();
      }
    }
  }
  
  if ((splitSeq.size() >= 1)
      // must have prefix, or prefix and suffix, but not suffix only
      && ((prefix_endPoint != 0)
          || ((prefix_endPoint != 0) && (suffix_endPoint != 0))
          )
        ) {
    std::string nametag;
    std::string content;
    std::string suffix;
    
    for (int i = prefix_startPoint; i < prefix_endPoint; i++) {
      nametag += splitSeq[0][prefix_startPoint + i];
    }
    
    for (int i = 0; i < splitSeq.size(); i++) {
      int j = 0;
      if (i == 0) j = prefix_endPoint;
      
      for ( ; j < splitSeq[i].size(); j++) {
        if ((suffix_endPoint != 0) && (i == suffix_endLine)
            && (j >= suffix_startPoint)) {
          suffix += splitSeq[i][j];
        }
        else {
          content += splitSeq[i][j];
        }
      }
      
//      for (const auto& item: splitSeq[i]) content += item;
      
      if (i != splitSeq.size() - 1) {
//        content += srcTable->getEntry(0x0D);
        content += '\n';
      }
    }
    
    result.prefix = nametag;
    result.content = content;
    result.suffix = suffix;
  }
  
//  nametagDone:
  
/*  if (doScriptConversion) {
    // save font state
    SlipMsgConsts::Font temp_font = font;
    SlipMsgConsts::ShortKanaType temp_shortKanaType = shortKanaType;
    bool temp_prepOp07Activated = prepOp07Activated;
    
    // we've normalized the output to a standard font, so using a single table
    // for processing it should be fine
    resetFontState();
    const TThingyTable* srcTable = getTargetTable();
    if (srcTable == NULL) srcTable = &table;
    
    SymbolList rawContent;
    reverseDismLiteralString(result.content, *srcTable, rawContent);
    SymbolListSequence splitSeq;
//    splitNametag(rawContent, *srcTable, splitSeq, srcTable->getEntry(0xED00), 8);
    splitSymbolList(rawContent, "\n", splitSeq);
    
    int startPoint = 0;
    
    if ((splitSeq.size() >= 2) && (splitSeq[0].size() >= 2)
    		&& (splitSeq[0][0].compare(srcTable->getEntry(0x10)) == 0)
    		&& (splitSeq[0][1].compare("0") == 0)
    		) {
      startPoint += 2;
    }
    
    if ((splitSeq.size() >= 2) && (splitSeq[0].size() >= 3)
        && (splitSeq[0][startPoint + 0].compare(srcTable->getEntry(0x16)) == 0)
        && (splitSeq[0][splitSeq[0].size() - 2].compare(srcTable->getEntry(0x14)) == 0)
        ) {
//      if (!(splitSeq[0][0].compare(srcTable->getEntry(0x16)) == 0)
//          && !(splitSeq[0][splitSeq[0].size() - 2].compare(srcTable->getEntry(0x14)) == 0)) {
//        goto nametagDone;
//      }
      
      for (int i = startPoint + 1; i < splitSeq[0].size() - 2; i++) {
        const auto& item = splitSeq[0][i];
        // HACK: anything beginning with '[' or '\' is assumed to be an op
        if ((item.size() <= 0)
            || (item[0] == '[')
            || (item[0] == '\\')) {
          goto nametagDone;
        }
      }
      
      std::string nametagCharStr;
      for (int i = startPoint + 1; i < splitSeq[0].size() - 2; i++) {
        nametagCharStr += splitSeq[0][startPoint + i];
      }
      
      
      std::string nametag;
      std::string content;
      for (const auto& item: splitSeq[0]) nametag += item;
//      std::cerr << "nametag: " << nametag << std::endl;
      // linebreak
//      nametag += srcTable->getEntry(0x0D);
       nametag += '\n';
      
      for (int i = 1; i < splitSeq.size(); i++) {
        for (const auto& item: splitSeq[i]) content += item;
//        if (i != splitSeq.size() - 1) content += srcTable->getEntry(0x0D);
        if (i != splitSeq.size() - 1) content += '\n';
      }
      
      result.prefix = nametag;
      result.content = content;
      
//      result.properties["hasNametag"] = "1";
      
      // if the nametag belongs to a character with a portrait,
      // flag it as such so future processing can assume that the string
      // belongs to a reduced-width "portrait" textbox
      // TODO: fill in the rest of these
      if ((nametagCharStr.compare("アトルシャン") == 0)
          || (nametagCharStr.compare("タムリン") == 0)
          || (nametagCharStr.compare("ホスロウ") == 0)
          || (nametagCharStr.compare("名医ワラムル") == 0)
          || (nametagCharStr.compare("白龍") == 0)
          
          ) {
        result.properties["hasPortraitNametag"] = "1";
      }
    }
    nametagDone:
    
    // restore old font state
    font = temp_font;
    shortKanaType = temp_shortKanaType;
    prepOp07Activated = temp_prepOp07Activated;
  }*/
  
  if (result.content.size() > 0) {
    dst.push_back(result);
  }
  
  if (cleared) lineNum = 0;
}

void SlipMsgDism::outputLinebreaks(SlipSubString& dst,
    const BlackT::TThingyTable& table, int count) {
  SlipMsgDismEntry brEntry;
  brEntry.type = SlipMsgDismEntry::type_op;
  brEntry.opNum = SlipMsgConsts::opcode_br;
  std::string output = brEntry.getStringForm(table);
  for (int i = 0; i < count; i++) {
    dst.content += output;
    dst.content += "\n";
  }
}

void SlipMsgDism::reverseDismLiteralString(
    const std::string& src, const BlackT::TThingyTable& table,
    SymbolList& dstSymbolList) {
  TBufStream stringIfs;
  stringIfs.writeString(src);
  stringIfs.seek(0);
  while (!stringIfs.eof()) {
    std::string line;
    stringIfs.getLine(line);
    
    TBufStream ifs;
    ifs.writeString(line);
    ifs.seek(0);
    
    while (!ifs.eof()) {
      TThingyTable::MatchResult result = table.matchTableEntry(ifs);
      if (result.id == -1) {
        throw TGenericException(T_SRCANDLINE,
                                "SlipMsgDism::reverseDismLiteralString()",
                                std::string("Unable to match content: ")
                                  + TStringConversion::intToString(ifs.tell())
                                  + " "
           + TStringConversion::intToString((unsigned char)ifs.peek())
                                  + " "
                                  + line);
      }
      
//      dstCodeList.push_back(result.id);
      dstSymbolList.push_back(table.getEntry(result.id));
    }
    
    // add linebreak if not last line
    if (!stringIfs.eof()) dstSymbolList.push_back("\n");
  }
}

void SlipMsgDism::splitSymbolList(
    const SymbolList& src, std::string splitSym, SymbolListSequence& dst) {
  SymbolList currentList;
  bool lastWasSplit = false;
  for (const auto& item: src) {
    if (item.compare(splitSym) == 0) {
      dst.push_back(currentList);
      currentList.clear();
      lastWasSplit = true;
    }
    else {
      currentList.push_back(item);
      lastWasSplit = false;
    }
  }
  
  // add final list
  if (!currentList.empty() || lastWasSplit) dst.push_back(currentList);
}

bool SlipMsgDism::containsSymbol(const SymbolList& src, std::string sym) {
  for (const auto& item: src) {
    if (item.compare(sym) == 0) return true;
  }
  return false;
}

bool SlipMsgDism::containsNonWhitespace(
    const SymbolList& src, const BlackT::TThingyTable& table) {
  for (const auto& item: src) {
    if (!(
        // space
        (item.compare(table.getEntry(0x20)) == 0)
        // end
          || (item.compare(table.getEntry(SlipMsgConsts::opcode_end)) == 0)
        // linebreak
          || (item.compare(table.getEntry(SlipMsgConsts::opcode_br)) == 0)
        // wait
          || (item.compare(table.getEntry(SlipMsgConsts::opcode_wait)) == 0)
        // actual linebreaks
          || (item.compare("\n") == 0)
        )
      ) {
      return true;
    }
  }
  
  return false;
}

const BlackT::TThingyTable* SlipMsgDism::getTargetTable() const {
  if (!doScriptConversion) return NULL;
  
//  return table_main;
  return NULL;
  
/*  switch (scriptMode) {
  case SlipMsgConsts::mode_raw:
    switch (font) {
    case SlipMsgConsts::font_12x16:
      return table_12x16_raw;
      break;
    case SlipMsgConsts::font_8x8:
      return table_8x8_raw;
      break;
    case SlipMsgConsts::font_8x16:
      return table_8x16_raw;
      break;
    default:
      break;
    }
    break;
  case SlipMsgConsts::mode_prep:
    switch (font) {
    case SlipMsgConsts::font_12x16:
      return table_12x16_prep;
      break;
    case SlipMsgConsts::font_8x8:
      return table_8x8_prep;
      break;
    case SlipMsgConsts::font_8x16:
      return table_8x16_prep;
      break;
    default:
      break;
    }
    break;
  default:
    break;
  }
  
  throw TGenericException(T_SRCANDLINE,
                          "SlipMsgDism::getTargetTable()",
                          std::string("Bad mode state: ")
                            + TStringConversion::intToString(scriptMode)
                            + " "
                            + TStringConversion::intToString(font));*/
}

void SlipMsgDism::updateFontStateForOp(int opNum) {
/*  if (doScriptConversion) {
    switch (opNum) {
    case SlipMsgConsts::opcode_textModeFull:
      oldFont = font;
      font = SlipMsgConsts::font_12x16;
      break;
    case SlipMsgConsts::opcode_textMode8x8:
      oldFont = font;
      font = SlipMsgConsts::font_8x8;
      break;
    case SlipMsgConsts::opcode_textModeHalf:
      oldFont = font;
      font = SlipMsgConsts::font_8x16;
      break;
    case SlipMsgConsts::opcode_printModeKatakana:
      shortKanaType = SlipMsgConsts::shortKanaType_katakana;
      break;
    case SlipMsgConsts::opcode_printModeHiragana:
      shortKanaType = SlipMsgConsts::shortKanaType_hiragana;
      break;
    default:
      break;
    }
    
    switch (scriptMode) {
    case SlipMsgConsts::mode_raw:
      switch (opNum) {
      case SlipMsgConstsRaw::opcode_restoreTextMode:
        font = oldFont;
        break;
      default:
        break;
      }
      break;
    case SlipMsgConsts::mode_prep:
      // in prep mode, every first use of op 07 is internally converted to
      // op 06 (switch to 8x16), and every second use remains as op 07
      switch (opNum) {
      case SlipMsgConstsPrep::opcode_swapHalfTextMode:
        if (prepOp07Activated) {
          font = oldFont;
        }
        else {
          oldFont = font;
          font = SlipMsgConsts::font_8x16;
        }
        prepOp07Activated = !prepOp07Activated;
        break;
      default:
        break;
      }
      break;
    default:
      break;
    }
  }*/
}

void SlipMsgDism::resetFontState() {
  font = SlipMsgConsts::font_12x16;
//  oldFont = SlipMsgConsts::font_12x16;
  shortKanaType = SlipMsgConsts::shortKanaType_hiragana;
  prepOp07Activated = false;
}


}
