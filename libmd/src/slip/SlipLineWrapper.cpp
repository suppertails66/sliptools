#include "slip/SlipLineWrapper.h"
#include "slip/SlipMsgConsts.h"
#include "util/TParse.h"
#include "util/TStringConversion.h"
#include "exception/TGenericException.h"
#include <iostream>

using namespace BlackT;

namespace Md {


SlipLineWrapper::SlipLineWrapper(BlackT::TStream& src__,
                ResultCollection& dst__,
                SlipMsgConsts::Mode mode__)
  : TLineWrapper(src__, dst__, TThingyTable(), -1, -1),
    breakMode(breakMode_single),
    indentMode(indentMode_none),
    failOnBoxOverflow(false),
    doubleWidthModeOn(false),
    doubleWidthCharsInWord(false),
    padAndCenter_on(false),
    padAndCenter_leftPad(0),
    padAndCenter_width(0),
//    padAndCenter_rightPad(0),
    longestLineLen(0),
    emphModeOn(false),
    lastChar(-1),
    overflowedY(false),
    currentMessageExceededBox(false),
    fontBaseDir("font/"),
    tableBaseDir("table/"),
    mode(mode__),
    padBasePos(0),
    greatestXExtent(0),
    greatestYExtent(0),
    vardigitSeqActive(false) {
//  if (kerningMatrix__ != NULL) kerningMatrix = *kerningMatrix__;
}

SlipLineWrapper::~SlipLineWrapper() {
  // destroy internally loaded fonts
  for (auto& item: loadedFonts) {
    delete item.second;
  }
  
  // destroy internally loaded tables
  for (auto& item: loadedOutputTables) {
    delete item.second;
  }
}

int SlipLineWrapper::getLocalBrId() const {
  return thingy.matchTableEntry("\\n").id;
}

int SlipLineWrapper::getLocalSpaceId() const {
  // HACK
  return thingy.matchTableEntry(" ").id;
}

int SlipLineWrapper::widthOfKey(int key) {
  if ((key == getLocalBrId())) return 0;
  else if ((key == SlipMsgConsts::opcode_end)
//            || (key == SlipMsgConsts::opcode_wait)
            ) return 0;
  // HACK: these ops have been moved to the 00-1F range for the translation,
  // so don't treat them as ops.
  // otherwise, line wrapping will get screwed up if these characters
  // get involved.
  else if ((key == SlipMsgConsts::opcode_wait)
           || (key == SlipMsgConsts::opcode_space4px)) { }
  else if (SlipMsgConsts::isOp(mode, key)) return 0;
  
//  if (vardigitSeqActive) {
//    return 0;
//  }
  
  const LoadedFont& font = getCurrentActiveFont();
  int localGlyphIndex = convertOutputCodepointToActiveFontIndex(font, key);
  int result = font.font.fontChar(localGlyphIndex).advanceWidth;
  
  // apply kerning.
  // note that if fonts are switched and kerning is not reset (e.g. with a
  // linebreak), the kerning from the new font's table will be used, and applied
  // as though lastChar had been its equivalent glyph in the new font.
  if ((lastChar != -1)) {
    int lastCharLocalGlyphIndex
      = convertOutputCodepointToActiveFontIndex(font, lastChar);
    int kernValue
      = font.font.getKerning(lastCharLocalGlyphIndex, localGlyphIndex);
//    std::cerr << std::hex << key << " " << std::hex << lastChar << " " << std::dec << kernValue << std::endl;
    result += kernValue;
  }
  
  return result;
}

int SlipLineWrapper::advanceWidthOfKey(int key) {
  return widthOfKey(key);
}

bool SlipLineWrapper::isWordDivider(int key) {
  if ((key == getLocalBrId())
      || (key == getLocalSpaceId()
      )
     ) return true;
  
  return false;
}

bool SlipLineWrapper::isVisibleWordDivider(int key, int nextKey) {
//  if (isNonstd) return false;
  
/*  if ((key == code_hyphen)
      || (key == code_ellipsis)
      || (key == code_dash)) {
    // if followed by punctuation, do not treat as divider
    if ((nextKey == code_exclaim)
        || (nextKey == code_question)
        || (nextKey == code_rquote)
        || (nextKey == code_rquotesing)) {
      return false;
    }
    
    return true;
  }*/
  
  if (outputCodepointMatchesSymbol(key, "...")
      // hyphen
      || outputCodepointMatchesSymbol(key, "-")
      // em dash
      || outputCodepointMatchesSymbol(key, "—")
      // en dash
//      || outputCodepointMatchesSymbol(key, "–")
      ) {
    // if followed by punctuation, do not treat as divider
    if (outputCodepointMatchesSymbol(nextKey, "!")
        || outputCodepointMatchesSymbol(nextKey, "?")
        || outputCodepointMatchesSymbol(nextKey, "}")
        || outputCodepointMatchesSymbol(nextKey, "'")) {
      return false;
    }
    
    return true;
  }
  
  return false;
}

bool SlipLineWrapper::isLinebreak(int key) {
  if ((key == getLocalBrId())
      ) return true;
  
  return false;
}

bool SlipLineWrapper::isBoxClear(int key) {
  // TODO
  if (
//      (key == SlipMsgConsts::opcode_wait)
      (key == SlipMsgConsts::transOp_wait)
      // treat setpos as a box clear.
      // we have absolutely no idea what the significance of the new
      // position is, and without this, order of e.g. auto-generated
      // line centering data will be disrupted.
//      || (key == SlipMsgConsts::opcode_setPrintPos)
    ) return true;
  
  return false;
}

void SlipLineWrapper::onBoxFull() {
  std::string content;
  if (lineHasContent) {
    // TODO
    // wait
    content += thingy.getEntry(SlipMsgConsts::transOp_wait);
//    content += thingy.getEntry(SlipMsgConsts::opcode_clear);
    // advance to next line after wait
////    content += linebreakString();
    
    currentScriptBuffer.write(content.c_str(), content.size());
    lineHasContent = false;
  }
  // linebreak
  stripCurrentPreDividers();
  
  currentScriptBuffer.put('\n');
  currentScriptBuffer.put('\n');
  xPos = 0;
  // FIXME?
  yPos = 0;
  currentMessageExceededBox = true;
}

std::string SlipLineWrapper::linebreakString() const {
  std::string breakString = thingy.getEntry(getLocalBrId());
  if (breakMode == breakMode_single) {
    return breakString;
  }
  else {
    return breakString + breakString;
  }
}

void SlipLineWrapper::onSymbolAdded(BlackT::TStream& ifs, int key) {
/*  if (isLinebreak(key)) {
    if ((yPos != -1) && (yPos >= ySize - 1)) {
      flushActiveWord();
      
    }
  } */
  
//  if (key == code_emphModeToggle) {
//    emphModeOn = !emphModeOn;
//  }
    
  // HACK
/*  bool currentFontIsPrep = false;
  if ((activeFontName.size() >= 4)
      &&
      (activeFontName.substr(activeFontName.size() - 4, 4).compare("prep")
        == 0)) {
    currentFontIsPrep = true;
  }
  
  // handle font switch ops
  switch (key) {
  case SlipMsgConsts::transOp_setFont_std:
    setActiveFont(currentFontIsPrep ? "std_prep" : "std_raw");
    break;
  case SlipMsgConsts::transOp_setFont_narrow:
    setActiveFont(currentFontIsPrep ? "narrow_prep" : "narrow_raw");
    break;
  case SlipMsgConsts::transOp_setFont_bold:
    setActiveFont(currentFontIsPrep ? "bold_prep" : "bold_raw");
    break;
  case SlipMsgConsts::transOp_setFont_nobold:
    setActiveFont(currentFontIsPrep ? "std_prep" : "std_raw");
    break;
  default:
    break;
  }*/
  
  // handle font switch ops
  switch (key) {
  case SlipMsgConsts::transOp_setFont_std:
    setActiveFont("std");
    break;
  case SlipMsgConsts::transOp_setFont_stdItalic:
    setActiveFont("std_italic");
    break;
  case SlipMsgConsts::transOp_setFont_stdNarrow:
    setActiveFont("std_narrow");
    break;
  default:
    break;
  }
}

void SlipLineWrapper::afterSymbolAdded(BlackT::TStream& ifs, int key) {
  if (
//      !vardigitSeqActive
//      (key < 0x10000)
//      && ((key & 0xFFFFFF00) != (SlipMsgConsts::transOp_setFont_std & 0xFF00))
//      &&
//      &&
      !SlipMsgConsts::isOp(mode, key)
      // HACK: don't treat these codepoints as ops anymore
      || (key == SlipMsgConsts::opcode_wait)
      || (key == SlipMsgConsts::opcode_space4px)) {
    lastChar = key;
  }
  else {
    // HACK
    if (key == SlipMsgConsts::transOp_resetX) {
      flushActiveWord();
      xPos = 0;
    }
  }
    
  // HACK
//  bool currentFontIsPrep = false;
/*  if ((activeFontName.size() >= 4)
      &&
      (activeFontName.substr(activeFontName.size() - 4, 4).compare("prep")
        == 0)) {
 //   currentFontIsPrep = true;
    if ((key == SlipMsgConstsPrep::opcode_setX)
        || (key == SlipMsgConstsPrep::opcode_setY)
        || (key == SlipMsgConstsPrep::opcode_setSpeed)
        || (key == SlipMsgConstsPrep::opcode_delay)
        || (key == SlipMsgConstsPrep::opcode_setColor)
        || (key == SlipMsgConstsPrep::opcode_13generator)
        || (key == SlipMsgConstsPrep::opcode_1Dgenerator)
        || (key == SlipMsgConstsPrep::opcode_1Egenerator)
        ) {
      vardigitSeqActive = true;
    }
  }*/
  
}

void SlipLineWrapper
    ::handleManualLinebreak(TLineWrapper::Symbol result, int key) {
  if ((key != getLocalBrId()) || (breakMode == breakMode_single)) {
    TLineWrapper::handleManualLinebreak(result, key);
  }
  else {
    outputLinebreak(linebreakString());
  }
}

void SlipLineWrapper::onLineContentStarted() {
  lineContentStartOffsets.push_back(currentScriptBuffer.tell());
}

void SlipLineWrapper::beforeLinebreak(
    LinebreakSource clearSrc, int key) {
  if (clearSrc == linebreakManual) {
    applyPadAndCenterToCurrentLine();
    doLineEndPadChecks();
  }
  
  doGreatestExtentChecks();
}

void SlipLineWrapper::afterLinebreak(
    LinebreakSource clearSrc, int key) {
  // linebreak resets kerning
  lastChar = -1;
  // and pad base pos
  padBasePos = 0;
}

void SlipLineWrapper::beforeBoxClear(
    BoxClearSource clearSrc, int key) {
//  if (((clearSrc == boxClearManual) && (key == SlipMsgConsts::opcode_wait))) {
//    xBeforeWait = xPos;
//  }
  if (failOnBoxOverflow && (clearSrc != boxClearManual)) {
    overflowedY = true;
    throw TGenericException(T_SRCANDLINE,
                            "SlipLineWrapper::beforeBoxClear()",
                            "Line "
                              + TStringConversion::intToString(lineNum)
                              + ": box overflow");
  }
  
  doLineEndPadChecks();
  doGreatestExtentChecks();
  
//  currentScriptBuffer.put('\n');
//  currentScriptBuffer.put('\n');
}

void SlipLineWrapper::afterBoxClear(
  BoxClearSource clearSrc, int key) {
  // wait pauses but does not automatically break the line
//  if (((clearSrc == boxClearManual) && (key == SlipMsgConsts::opcode_wait))) {
//    xPos = xBeforeWait;
//    yPos = -1;
/*    if (breakMode == breakMode_single) {
      yPos = -1;
    }
    else {
      yPos = -2;
    } */
//  }
  
  // TODO
/*  if (((clearSrc == boxClearManual) && (key == SlipMsgConsts::opcode_clear))) {
    if (breakMode == breakMode_single) {
      yPos = -1;
    }
    else {
      yPos = -2;
    }
  }*/
  
  // box clear resets kerning
  lastChar = -1;
}

void SlipLineWrapper::beforeWordFlushed() {
  doubleWidthCharsInWord = false;
}

char SlipLineWrapper::literalOpenSymbol() const {
  return myLiteralOpenSymbol;
}

char SlipLineWrapper::literalCloseSymbol() const {
  return myLiteralCloseSymbol;
}

void SlipLineWrapper::flushActiveScript() {
  TLineWrapper::flushActiveScript();
  lastChar = -1;
  padBasePos = 0;
  currentMessageExceededBox = false;
}

void SlipLineWrapper::setFailOnBoxOverflow(bool failOnBoxOverflow__) {
  failOnBoxOverflow = failOnBoxOverflow__;
}

bool SlipLineWrapper::didYOverflow() const {
  return overflowedY;
}

void SlipLineWrapper::addActiveFont(
    std::string name, const LoadedFont& loadedFont) {
  activeFonts[name] = &loadedFont;
}

void SlipLineWrapper::addActiveOutputTable(
    std::string name, const BlackT::TThingyTable& table) {
  activeOutputTables[name] = &table;
}

void SlipLineWrapper::setActiveFont(std::string fontName) {
  auto findIt = activeFonts.find(fontName);
  if (findIt == activeFonts.end()) {
    throw TGenericException(T_SRCANDLINE,
                            "SlipLineWrapper::setActiveFont()",
                            "Line "
                              + TStringConversion::intToString(lineNum)
                              + ": tried to activate unknown font '"
                              + fontName
                              + "'");
  }
  
  // look up symbol for lastChar in current font
  std::string lastCharSymbol;
  if (lastChar != -1) {
    lastCharSymbol = convertOutputCodepointToSymbol(
      *activeFonts.at(activeFontName), lastChar);
  }
  
  activeFontName = fontName;
  const LoadedFont& font = *findIt->second;
  
  // switch to corresponding output table for font
  std::string outputTableName = font.outputCodepointTableName;
  auto tableFindIt = activeOutputTables.find(outputTableName);
  if (tableFindIt == activeOutputTables.end()) {
    throw TGenericException(T_SRCANDLINE,
                            "SlipLineWrapper::processUserDirective()",
                            "Line "
                              + TStringConversion::intToString(lineNum)
                              + ": tried to activate unknown output table '"
                              + outputTableName
                              + "'");
  }
  thingy = *tableFindIt->second;
  
  // attempt to convert lastChar to its equivalent symbol in the new text
  // encoding; if none, reset it
  if (lastChar != -1) {
    TThingyTable::MatchResult result = thingy.matchTableEntry(lastCharSymbol);
    if (result.id != -1) {
      lastChar = result.id;
    }
    else {
      lastChar = -1;
    }
  }
}

bool SlipLineWrapper::processUserDirective(BlackT::TStream& ifs) {
  TParse::skipSpace(ifs);
  
  std::string name = TParse::matchName(ifs);
  TParse::matchChar(ifs, '(');
  
  for (std::string::size_type i = 0; i < name.size(); i++) {
    name[i] = toupper(name[i]);
  }
  
  if (name.compare("STARTSTRING") == 0) {
/*    // don't care
    TParse::matchInt(ifs);
    // don't care
    TParse::matchChar(ifs, ',');
    TParse::matchInt(ifs);
    // don't care
    TParse::matchChar(ifs, ',');
    TParse::matchInt(ifs);
    // isLiteral
    TParse::matchChar(ifs, ',');
    
    // turn on literal mode if literal
    copyEverythingLiterally = (TParse::matchInt(ifs) != 0); */
    
    return false;
  }
  else if (name.compare("ENDSTRING") == 0) {
    // HACK: for pad+center.
    // i don't remember how much of this is actually necessary,
    // this is pure copy and paste from another file
    // FIXME
      // output current word
      flushActiveWord();
      
      doLineEndPadChecks();
      doGreatestExtentChecks();
      applyPadAndCenterToCurrentLine();
//      applyPadAndCenterToCurrentBlock();
//      padAndCenter_on = false;
      
      beforeBoxClear(boxClearManual, SlipMsgConsts::opcode_end);
        
      xPos = 0;
      yPos = 0;
      pendingAdvanceWidth = 0;
      
      lineContentStartOffsets.clear();
      longestLineLen = 0;
      
      afterBoxClear(boxClearManual, SlipMsgConsts::opcode_end);
      
      lineHasContent = false;
      currentLineContentStartInBuffer = -1;
    
//    doGreatestExtentChecks();
    
    // HACK: easiest way to include computed dimension information in the
    // output is to set a string property
//    flushActiveWord();
    currentScriptBuffer.writeString(
      std::string("\n\n#SETSTRINGPROPERTY(\"GREATESTXEXTENT\", \"")
      + TStringConversion::intToString(greatestXExtent)
      + "\")\n");
    currentScriptBuffer.writeString(
      std::string("#SETSTRINGPROPERTY(\"GREATESTYEXTENT\", \"")
      + TStringConversion::intToString(greatestYExtent)
      + "\")\n");
    
    greatestXExtent = 0;
    greatestYExtent = 0;
    
    processEndMsg(ifs);
    return true;
  }
  else if (name.compare("SETBREAKMODE") == 0) {
    std::string type = TParse::matchName(ifs);
    
    if (type.compare("SINGLE") == 0) {
      breakMode = breakMode_single;
    }
    else if (type.compare("DOUBLE") == 0) {
      breakMode = breakMode_double;
    }
    else {
      throw TGenericException(T_SRCANDLINE,
                              "SlipLineWrapper::processUserDirective()",
                              "Line "
                                + TStringConversion::intToString(lineNum)
                                + ": unknown break mode '"
                                + type
                                + "'");
    }
    
    return true;
  }
  else if (name.compare("SETFAILONBOXOVERFLOW") == 0) {
    int value = TParse::matchInt(ifs);
    failOnBoxOverflow = (value != 0);
    
    return true;
  }
  else if (name.compare("SETPADANDCENTER") == 0) {
    padAndCenter_leftPad = TParse::matchInt(ifs);
    TParse::matchChar(ifs, ',');
    padAndCenter_width = TParse::matchInt(ifs);
    
//    if (TParse::checkChar(ifs, ',')) {
//      TParse::matchChar(ifs, ',');
//      padAndCenter_rightPad = TParse::matchInt(ifs);
//    }
    
    padAndCenter_on = true;
    
    return true;
  }
  else if (name.compare("DISABLEPADANDCENTER") == 0) {
    // output current word
    flushActiveWord();
    applyPadAndCenterToCurrentLine();
    padAndCenter_on = false;
    
    return true;
  }
  else if ((name.compare("SETPADBASE") == 0)) {
//    padBasePos = xPos + maxCurrentWordWidth;
    flushActiveWord();
    padBasePos = xPos;
    
//    std::cerr << "base x: " << padBasePos << std::endl;
    
    return true;
  }
  else if ((name.compare("PADTOWIDTH") == 0)) {
//    std::cerr << "initial: " << xPos << " " << currentWordWidth << " " << maxCurrentWordWidth << std::endl;
    
    // HACK: chances are this all goes to hell once auto-linebreaks get involved
    int targetWidth = TParse::matchInt(ifs);
//    int neededPadding = (xPos + maxCurrentWordWidth) - padBasePos;
    flushActiveWord();
    
//    std::cerr << "after flush 1: " << xPos << " " << currentWordWidth << " " << maxCurrentWordWidth << std::endl;
    
    int neededPadding = targetWidth - (xPos - padBasePos);
    if (neededPadding < 0) {
      throw TGenericException(T_SRCANDLINE,
                              "SlipLineWrapper::processUserDirective()",
                              "Line "
                                + TStringConversion::intToString(lineNum)
                                + ": content too long to fit within PADTOWIDTH"
                                + " target");
    }
    
//    std::cerr << "final x: " << xPos << ", " << neededPadding << std::endl;
    
//    std::string padStr = getPadStringContent(neededPadding);
    std::string padStr = getPadString(neededPadding);
//    flushActiveWord();
//    currentScriptBuffer.writeString(padStr);
//    xPos += neededPadding;
    
//    std::cerr << "neededPadding: " << neededPadding << std::endl;
//    std::cerr << "padStr: " << padStr << std::endl;

    currentWordBuffer.writeString(padStr);
//    currentWordWidth += neededPadding;
//    maxCurrentWordWidth += neededPadding;
    
//    std::cerr << "before flush 2: " << xPos << " " << currentWordWidth << " " << maxCurrentWordWidth << std::endl;
    
    flushActiveWord();
    
//    std::cerr << "after flush 2: " << xPos << " " << currentWordWidth << " " << maxCurrentWordWidth << std::endl;
    
//    std::cerr << "final: " << xPos << " " << currentWordWidth << " " << maxCurrentWordWidth << std::endl;
    
    return true;
  }
  else if ((name.compare("BREAKBOX") == 0)) {
/*    flushActiveWord();
    int count = ySize - yPos;
    for (int i = 0; i < count; i++) {
      outputLinebreak();
    } */
    
    int targetSize = ySize - 1;
    
    if (ySize == -1) {
      throw TGenericException(T_SRCANDLINE,
                              "SlipLineWrapper::processUserDirective()",
                              "Line "
                                + TStringConversion::intToString(lineNum)
                                + ": tried to break infinitely-high box");
    }
    
    flushActiveWord();
    std::string breakstr = thingy.getEntry(getLocalBrId());
    while (yPos < targetSize) {
      currentScriptBuffer.write(breakstr.c_str(), breakstr.size());
      ++yPos;
    }
    
    onBoxFull();
    
    return true;
  }
/*  else if ((name.compare("BOXPAUSE") == 0)
           || (name.compare("BOXEND") == 0)) {
    if (ySize == -1) {
      // for autowrap, where we don't know how many lines are needed
      // to reach the end of the box
      flushActiveWord();
      applyPadAndCenterToCurrentLine();
      std::string str;
      if (name.compare("BOXPAUSE") == 0) {
        str = thingy.getEntry(code_forceBoxPause);
      }
      else {
        str = thingy.getEntry(code_forceBoxEnd);
      }
      currentScriptBuffer.write(str.c_str(), str.size());
      stripCurrentPreDividers();
      currentScriptBuffer.put('\n');
      currentScriptBuffer.put('\n');
      xPos = 0;
      yPos = 0;
      lineHasContent = false;
      br4ModeOn = false;
      return true;
    }
    
//    std::cerr << "initial: " << yPos << std::endl;
    
    int targetSize = ySize - 1;
    if (name.compare("BOXPAUSE") == 0)
      targetSize = ySize - 0;
    
    flushActiveWord();
    applyPadAndCenterToCurrentLine();
    std::string breakstr = thingy.getEntry(getLocalBrId());
    while (yPos < targetSize) {
      currentScriptBuffer.write(breakstr.c_str(), breakstr.size());
      ++yPos;
    }
    
//    std::cerr << "semifinal: " << yPos << std::endl;
    
    if (name.compare("BOXPAUSE") == 0) {
//      onBoxFull();
      stripCurrentPreDividers();
      
      currentScriptBuffer.put('\n');
      currentScriptBuffer.put('\n');
      xPos = 0;
      yPos = 0;
    }
    
    lineHasContent = false;
//    std::cerr << "final: " << yPos << std::endl;
    return true;
  }*/
  else if (name.compare("BREAKGROUP") == 0) {
//    if (yPos > ((ySize/2) - 1)) {
    if (yPos > ((ySize/2))) {
      throw TGenericException(T_SRCANDLINE,
                              "SlipLineWrapper::processUserDirective()",
                              "Line "
                                + TStringConversion::intToString(lineNum)
                                + ": tried to break overflowed group");
    }
      
    std::string breakstr = thingy.getEntry(getLocalBrId());
  
//    if (currentWordBuffer.size() <= 0) {
//      currentScriptBuffer.write(breakstr.c_str(), breakstr.size());
//    }
    
//    if (yPos != ((ySize/2) - 1)) {
//      std::cerr << "1: " << ySize << " " << yPos << std::endl;
    flushActiveWord();
//      std::cerr << "2: " << ySize << " " << yPos << std::endl;
//    while (yPos < ((ySize/2) - 1)) {
    while (yPos < ((ySize/2))) {
      currentScriptBuffer.write(breakstr.c_str(), breakstr.size());
      ++yPos;
    }
//      std::cerr << "3: " << ySize << " " << yPos << std::endl;
  
    // HACK to correctly handle empty groups
    lineHasContent = true;
    
    onBoxFull();
//      std::cerr << "4: " << ySize << " " << yPos << std::endl;
//    }
    
    return true;
  }
  else if (name.compare("ADDFONT") == 0) {
    if (secureModeOn) return true;
    
    std::string fontName = TParse::matchString(ifs);
    TParse::matchChar(ifs, ',');
    std::string tableName = TParse::matchString(ifs);
    
    // if an internally loaded font by this name exists, destroy it
    auto findIt = loadedFonts.find(fontName);
    if (findIt != loadedFonts.end()) {
      // remove pointer from active font table
      activeFonts.erase(activeFonts.find(fontName));
      // destroy object
      delete findIt->second;
      findIt->second = NULL;
    }
    
    // instantiate new font
    loadedFonts[fontName] = new LoadedFont();
    LoadedFont& loadedFont = *loadedFonts.at(fontName);
    
    // load font
    std::string fontBase = fontBaseDir + localeId + "/" + fontName + "/";
    loadedFont.font.load(fontBase);
    loadedFont.glyphIndexTable.readUtf8(fontBase + "table.tbl");
    loadedFont.outputCodepointTableName = tableName;
    
    // add to active font table
    addActiveFont(fontName, loadedFont);
    
    // load output codepoint table if not already done
    loadOutputTable(tableName);
  }
  else if (name.compare("SETFONT") == 0) {
    std::string fontName = TParse::matchString(ifs);
    
    // switch to new font
    setActiveFont(fontName);
  }
  else if (name.compare("SETMODE") == 0) {
    std::string modeName = TParse::matchString(ifs);
    mode = SlipMsgConsts::modeNameToValue(modeName);
  }
  else if (name.compare("SETAUTOINDENT") == 0) {
    std::string modeName = TParse::matchString(ifs);
    
    if (modeName.compare("none") == 0)
      indentMode = indentMode_none;
    else if (modeName.compare("firstLine") == 0)
      indentMode = indentMode_firstLine;
    else if (modeName.compare("allLines") == 0)
      indentMode = indentMode_allLines;
    else if (modeName.compare("allNonFirstLines") == 0)
      indentMode = indentMode_allNonFirstLines;
    else {
      throw TGenericException(T_SRCANDLINE,
                              "SlipLineWrapper::processUserDirective()",
                              std::string("Line ")
                                + TStringConversion::intToString(lineNum)
                                + ": unknown indent mode '"
                                + modeName
                                + "'");
    }
    
    return true;
  }
/*  else if (name.compare("OPENFONTKERNINGMATRIX") == 0) {
    if (secureModeOn) return true;
    
    std::string filename = TParse::matchString(ifs);
    TBufStream tableIfs;
    tableIfs.open(filename.c_str());
    
    int dimension = sizeTable.size();
    kerningMatrix = KerningMatrix(dimension, dimension);
    for (int j = 0; j < kerningMatrix.h(); j++) {
      for (int i = 0; i < kerningMatrix.w(); i++) {
        kerningMatrix.data(i, j) = tableIfs.reads8();
      }
    }
    
    return true;
  }
  else if (name.compare("OPENFONTWIDTHTABLE") == 0) {
    if (secureModeOn) return true;
    
    std::string filename = TParse::matchString(ifs);
//    TParse::matchChar(ifs, ',');
//    int textCharsStart = TParse::matchInt(ifs);
    
    sizeTable = CharSizeTable();
    TBufStream tableIfs;
    tableIfs.open(filename.c_str());
    int index = 0;
    while (!tableIfs.eof()) {
      sizeTable[swapWordEnd(index++)] = tableIfs.readu8();
    }
    
    return true;
  }
  else if (name.compare("OPENFONTWIDTHTABLE_EMPH") == 0) {
    if (secureModeOn) return true;
    
    std::string filename = TParse::matchString(ifs);
//    TParse::matchChar(ifs, ',');
//    int textCharsStart = TParse::matchInt(ifs);
    
    sizeTableEmph = CharSizeTable();
    TBufStream tableIfs;
    tableIfs.open(filename.c_str());
    int index = 0;
    while (!tableIfs.eof()) {
      sizeTableEmph[swapWordEnd(index++)] = tableIfs.readu8();
    }
    
    return true;
  }*/
//  else if (name.compare("ENDMSG") == 0) {
//    processEndMsg(ifs);
//    return true;
//  }
  
  return false;
}

std::string SlipLineWrapper::getPadString(int width, int mode) {
  std::string output;
  if (width <= 0) return output;
  
//  std::cerr << "getPadString: " << xPos << std::endl;
  
  while (width > 0) {
    // HACK: only generate 8px spaces if we're at an 8px boundary
    // (and correctly apply for right-pad mode).
    // the text generation code is optimized not to bother outputting patterns
    // for pattern-aligned 8px spaces, so this saves vram.
//    if ((xPos % 8 == 0) && (width >= 8)) {
    if (
//        ((mode >= 0) && (width >= 8))
//        || ((mode == -1) && (xPos % 8 == 0) && (width >= 8))
        (width >= 8)
        ) {
//      output += thingy.getEntry(code_space8px);
      output += "[8px]";
      width -= 8;
      // HACK: these xpos modifications won't work in block mode.
      // but we're not using it right now.
      xPos += 8;
    }
    else if (width >= 4) {
//      output += thingy.getEntry(code_space4px);
      output += "[4px]";
      width -= 4;
      xPos += 4;
    }
    else {
//      output += thingy.getEntry(code_space1px);
      output += "[1px]";
      width -= 1;
      xPos += 1;
    }
  }
  
/*  output += thingy.getEntry(TenmaTextScript::op_spaces);
  output += "<$";
  std::string valstr
    = TStringConversion::intToString(width, TStringConversion::baseHex)
        .substr(2, std::string::npos);
  while (valstr.size() < 2) valstr = std::string("0") + valstr;
  output += valstr;
  output += ">";*/
  return output;
}

// why did i tie together the concepts of "generating a padding string" and
// "updating the x position"? ugh
std::string getPadStringContent(int width) {
  std::string output;
  if (width <= 0) return output;
  
  while (width > 0) {
    if (width >= 8) {
      output += "[8px]";
      width -= 8;
    }
    else if (width >= 4) {
      output += "[4px]";
      width -= 4;
    }
    else {
      output += "[1px]";
      width -= 1;
    }
  }
  
  return output;
}

void SlipLineWrapper::doLineEndPadChecks() {
  if (xPos > longestLineLen) longestLineLen = xPos;
}

void SlipLineWrapper::applyPadAndCenterToCurrentLine() {
  if (!padAndCenter_on) return;
  if (!lineHasContent) return;

  TBufStream temp;
  
  // copy script buffer up to start of current line content
  currentScriptBuffer.seek(0);
  temp.writeFrom(currentScriptBuffer, currentLineContentStartInBuffer);
  
  // insert padding at start of current line
//  std::cerr << "x: " << xPos << std::endl;
//  std::cerr << "padAndCenter_width: " << padAndCenter_width << std::endl;
  int centerOffset = 0;
  if (padAndCenter_width > 0) {
    centerOffset = (padAndCenter_width - xPos) / 2;
//    if (centerOffset < padAndCenter_leftPad) {
    if (centerOffset < 0) {
      throw TGenericException(T_SRCANDLINE,
                              "SlipLineWrapper::applyPadAndCenterToCurrentLine()",
                              "Line "
                                + TStringConversion::intToString(lineNum)
                                + ": cannot fit on line");
    }
  }
//  std::cerr << "centerOffset: " << centerOffset << std::endl;
//  char c;
//  std::cin >> c;
//  temp.writeString(getPadString(padAndCenter_leftPad + centerOffset));
  // HACK: left pad of -1 means "don't center, but pad to target width on right"
  if (padAndCenter_leftPad == -1) {
    int offset = padAndCenter_width - xPos;
    
    if (offset < 0) {
      throw TGenericException(T_SRCANDLINE,
                              "SlipLineWrapper::applyPadAndCenterToCurrentLine()",
                              "Line "
                                + TStringConversion::intToString(lineNum)
                                + ": cannot fit on line (left pad == -1)");
    }
    
    if (currentScriptBuffer.remaining() > 0)
      temp.writeFrom(currentScriptBuffer, currentScriptBuffer.remaining());
    temp.writeString(
      getPadString(offset, padAndCenter_leftPad));
  }
  else {
//    temp.writeString(
//      getPadString(padAndCenter_leftPad + centerOffset, padAndCenter_leftPad));
    // HACK: -2 = "pad on left to target width)
    int remaining = padAndCenter_width - (centerOffset + xPos);
    if (padAndCenter_leftPad == -2) {
//      std::cerr << "remaining: " << remaining << ", " << padAndCenter_width << ", " << xPos << "," << centerOffset << std::endl;
//      temp.writeString(
//        getPadString(0 + centerOffset, 0));
      temp.writeString(
        getPadString(padAndCenter_width - xPos, 0));
    }
    else {
      temp.writeString(
        getPadString(padAndCenter_leftPad + centerOffset, padAndCenter_leftPad));
    }
  
    // copy remaining content from original script buffer
    if (currentScriptBuffer.remaining() > 0)
      temp.writeFrom(currentScriptBuffer, currentScriptBuffer.remaining());
  }
  
  currentScriptBuffer = temp;
}

void SlipLineWrapper::applyPadAndCenterToCurrentBlock() {
  if (!padAndCenter_on) return;
  if (longestLineLen <= 0) return;
  if (lineContentStartOffsets.size() <= 0) return;

  TBufStream temp;
  
//  std::cerr << longestLineLen << std::endl;
  
  int centerOffset = 0;
  if (padAndCenter_width > 0) {
    centerOffset = (padAndCenter_width - longestLineLen) / 2;
    if ((centerOffset < 0)
        || (longestLineLen > padAndCenter_width)) {
      throw TGenericException(T_SRCANDLINE,
                              "SlipLineWrapper::applyPadAndCenterToCurrentBlock()",
                              "Line "
                                + TStringConversion::intToString(lineNum)
                                + ": cannot fit on line");
    }
  }
  
  // copy script buffer up to start of first line
  currentScriptBuffer.seek(0);
  temp.writeFrom(currentScriptBuffer, lineContentStartOffsets[0]);
  
  std::string padString = getPadString(padAndCenter_leftPad + centerOffset);
//  std::cerr << padString << std::endl;
  // awkwardly splice all subsequent lines together with padding applied
  for (std::vector<int>::size_type i = 0;
       i < lineContentStartOffsets.size() - 1;
       i++) {
    temp.writeString(padString);
    temp.writeFrom(currentScriptBuffer,
      lineContentStartOffsets[i + 1] - lineContentStartOffsets[i]);
  }
  
  // remaining content
  temp.writeString(padString);
  if (currentScriptBuffer.remaining() > 0)
    temp.writeFrom(currentScriptBuffer, currentScriptBuffer.remaining());
  
  currentScriptBuffer = temp;
}

void SlipLineWrapper::doGreatestExtentChecks() {
  if (xPos >= greatestXExtent) greatestXExtent = xPos;
  if (yPos >= greatestYExtent) greatestYExtent = yPos;
}

int SlipLineWrapper::swapWordEnd(int value) {
  return ((value & 0x00FF) << 8) | ((value & 0xFF00) >> 8);
}

void SlipLineWrapper::loadOutputTable(std::string name) {
  // if an internally loaded table by this name exists, destroy it
  auto findIt = loadedOutputTables.find(name);
  if (findIt != loadedOutputTables.end()) {
    // remove pointer from active table
    activeOutputTables.erase(activeOutputTables.find(name));
    // destroy object
    delete findIt->second;
    findIt->second = NULL;
  }
  
  // instantiate new table
  loadedOutputTables[name] = new BlackT::TThingyTable();
  BlackT::TThingyTable& loadedTable = *loadedOutputTables.at(name);
  
  // load content
  std::string tableBase = tableBaseDir + localeId + "/" + name;
  loadedTable.readUtf8(tableBase);
  
  // add to active table
  addActiveOutputTable(name, loadedTable);
}

std::string SlipLineWrapper::convertOutputCodepointToSymbol(
    const LoadedFont& font, int key) const {
  std::string symbol = thingy.getEntry(key);
  return symbol;
}

int SlipLineWrapper::convertOutputCodepointToActiveFontIndex(
    const LoadedFont& font, int key) const {
  std::string symbol = thingy.getEntry(key);
//  std::cerr << std::hex << key << " " << symbol << std::endl;
  TThingyTable::MatchResult matchResult
    = font.glyphIndexTable.matchTableEntry(symbol);
  if (matchResult.id == -1) {
    throw TGenericException(T_SRCANDLINE,
         "SlipLineWrapper::convertOutputCodepointToActiveFontIndex()",
                            std::string("No match for symbol in font: ")
                            + symbol
//                            + " ("
//                            + TStringConversion::intToString(font.glyphIndexTable.entries.size())
//                            + ")"
                            );
  }
  
  return matchResult.id;
}

const SlipLineWrapper::LoadedFont&
    SlipLineWrapper::getCurrentActiveFont() const {
  const LoadedFont& font = *activeFonts.at(activeFontName);
  return font;
}

bool SlipLineWrapper::outputCodepointMatchesSymbol(
    int key, std::string symbol) {
  if (!thingy.hasEntry(key)) return false;
  return (thingy.getEntry(key).compare(symbol) == 0);
}

}
