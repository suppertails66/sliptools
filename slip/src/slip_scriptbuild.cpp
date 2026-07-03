#include "slip/SlipScriptReader.h"
#include "slip/SlipMsgConsts.h"
#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TGraphic.h"
#include "util/TStringConversion.h"
#include "util/TFileManip.h"
#include "util/TPngConversion.h"
#include "util/TFreeSpace.h"
#include "util/TBitmapFont.h"
#include "util/TStringSearch.h"
#include <map>
#include <unordered_map>
#include <cctype>
#include <string>
#include <vector>
#include <iostream>
#include <sstream>
#include <fstream>

// if 1, and the file (outPrefix + "script_dictionary.bin") exists, then
// that existing dictionary will be read in instead of generating a new one.
// note that the "simple" byte-pair compression dictionary used for other
// things is regenerated regardless.
#define USE_CACHED_DICTIONARY_IF_AVAILABLE 1

using namespace std;
using namespace BlackT;
using namespace Md;

const static int textCharsStart = 0x20;
const static int textCharsEnd = textCharsStart + 0x60;
const static int textEncodingMax = 0x100;
const static int maxDictionarySymbols = textEncodingMax - textCharsEnd;

//TThingyTable tableStd;

std::string asHex(int value) {
  std::string str = TStringConversion::intToString(value,
    TStringConversion::baseHex);
  str = str.substr(2, std::string::npos);
  return str;
}

std::string as1bHex(int value) {
  std::string str = TStringConversion::intToString(value,
    TStringConversion::baseHex);
  str = str.substr(2, std::string::npos);
  while (str.size() < 2) str = std::string("0") + str;
  return str;
}

string as1bHexPrefix(int num) {
  return "$" + as1bHex(num) + "";
}

string as2bHex(int num) {
  string str = TStringConversion::intToString(num,
                  TStringConversion::baseHex).substr(2, string::npos);
  while (str.size() < 4) str = string("0") + str;
  
//  return "<$" + str + ">";
  return str;
}

string as2bHexPrefix(int num) {
  return "$" + as2bHex(num) + "";
}

std::string getNumStr(int num) {
  std::string str = TStringConversion::intToString(num);
  while (str.size() < 2) str = string("0") + str;
  return str;
}

std::string getHexByteNumStr(int num) {
  std::string str = TStringConversion::intToString(num,
    TStringConversion::baseHex).substr(2, string::npos);
  while (str.size() < 2) str = string("0") + str;
  return string("$") + str;
}

std::string getHexWordNumStr(int num) {
  std::string str = TStringConversion::intToString(num,
    TStringConversion::baseHex).substr(2, string::npos);
  while (str.size() < 4) str = string("0") + str;
  return string("$") + str;
}

void binToDcb(TStream& ifs, std::ostream& ofs) {
  int constsPerLine = 16;
  
  while (true) {
    if (ifs.eof()) break;
    
    ofs << "    dc.b ";
    
    for (int i = 0; i < constsPerLine; i++) {
      if (ifs.eof()) break;
      
      TByte next = ifs.get();
      ofs << as1bHexPrefix(next);
      if (!ifs.eof() && (i != constsPerLine - 1)) ofs << ",";
    }
    
    ofs << std::endl;
  }
}

typedef std::vector<std::string> FileList;

void readFileList(std::string filename, FileList& dst) {
  TBufStream ifs;
  ifs.open(filename.c_str());
  while (!ifs.eof()) {
    std::string line;
    ifs.getLine(line);
    if (line.empty()) continue;
    
    dst.push_back(line);
    
//    if (ifs.eof()) break;
  }
}

//==============================================================
// compressor
//==============================================================

typedef std::map<std::string, int> UseCountTable;
//typedef std::map<std::string, double> EfficiencyTable;
typedef std::map<double, std::string> EfficiencyTable;

SlipMsgConsts::Mode getModeFromFontName(std::string name) {
/*  if ((name.compare("std_prep") == 0)
      || (name.compare("narrow_prep") == 0)
      || (name.compare("bold_prep") == 0)) {
    return SlipMsgConsts::mode_prep;
  }
  else if ((name.compare("std_raw") == 0)
      || (name.compare("narrow_raw") == 0)
      || (name.compare("bold_raw") == 0)) {
    return SlipMsgConsts::mode_raw;
  }*/
/*  if ((name.compare("std") == 0)) {
    return SlipMsgConsts::mode_raw;
  }
  else if ((name.compare("scene") == 0)) {
    return SlipMsgConsts::mode_scene;
  }*/
  if ((name.compare("scene") == 0)) {
    return SlipMsgConsts::mode_scene;
  }
  else // if ((name.compare("std") == 0))
  {
    return SlipMsgConsts::mode_raw;
  }
  
  throw TGenericException(T_SRCANDLINE,
                          "getModeFromFontName()",
                          std::string("Unknown font name: ")
                            + name);
}

bool isCompressible(std::string& str, SlipMsgConsts::Mode mode,
                    bool recursive = false) {
  for (int i = 0; i < str.size(); i++) {
 /*   if (mode == SlipMsgConsts::mode_prep) {
      if (
        ((unsigned char)str[i] != 0x04)
        && ((unsigned char)str[i] != 0x05)
        && ((unsigned char)str[i] != 0x06)
        && ((unsigned char)str[i] != 0x07)
        && ((unsigned char)str[i] != 0x0C)
        && ((unsigned char)str[i] != 0x0D)
        && ((unsigned char)str[i] != 0x0E)
        && ((unsigned char)str[i] != 0x0F)
        && ((unsigned char)str[i] != 0x12)
        && ((unsigned char)str[i] != 0x14)
        && ((unsigned char)str[i] != 0x16)
        && ((unsigned char)str[i] != 0x17)
        && ((unsigned char)str[i] != 0x18)
        && ((unsigned char)str[i] != 0x19)
        && ((unsigned char)str[i] != 0x1A)
        && ((unsigned char)str[i] != 0x1B)
        && ((unsigned char)str[i] < textCharsStart)
        ) {
        return false;
      }
    }
    else {*/
      if ((unsigned char)str[i] < textCharsStart) return false;
//    }
    
    if (!recursive) {
      if ((unsigned char)str[i] >= textCharsEnd) return false;
    }
    else {
      // HACK: no recursive multi-byte compression sequences
//      if ((unsigned char)str[i] == 0xFF) return false;
    }
    
    // HACK: don't compress ASCII digits, which are used for VARDIGIT params
//    if ((str[i] >= '0') && (str[i] <= '9')) return false;
    
//    if ((unsigned char)str[i] == fontEmphToggleOp) return false;
  }
  
  return true;
}

void addStringToUseCountTable(std::string& input,
                        UseCountTable& useCountTable,
                        int minLength, int maxLength,
                        SlipMsgConsts::Mode mode,
                        bool recursive = false) {
  int total = input.size() - minLength;
  if (total <= 0) return;
  
  for (int i = 0; i < total; ) {
    int basePos = i;
    for (int j = minLength; j < maxLength; j++) {
      int length = j;
      if (basePos + length >= input.size()) break;
      
      std::string str = input.substr(basePos, length);
      
      // HACK: avoid analyzing parameters of control sequences
      // the ops themselves are already ignored in the isCompressible check;
      // we just check when an op enters into the first byte of the string,
      // then advance the check position so the parameter byte will
      // never be considered
//      if ((str.size() > 0) && ((unsigned char)str[0] < textCharsStart)) {
//        unsigned char value = str[0];
//        if ((value == 0x02) // "L"
//            || (value == 0x05) // "P"
//            || (value == 0x06)) { // "W"
//          // skip the argument byte
//          i += 1;
//        }
//        break;
//      }
      if (str.size() > 0) {
        unsigned char value = str[0];
        if (SlipMsgConsts::isOp(mode, value)) {
          // skip the arguments
          i += SlipMsgConsts::getOpArgsSize(mode, value);
          break;
        }
        // HACK: skip 2-byte compression sequences
//        else if (value == 0xFF) {
//          i += 1;
//          break;
//        }
      }
      
      if (!isCompressible(str, mode, recursive)) break;
      
      ++(useCountTable[str]);
    }
    
    // skip literal arguments to ops
//    if ((unsigned char)input[i] < textCharsStart) {
//      ++i;
//      int opSize = numOpParamWords((unsigned char)input[i]);
//      i += opSize;
//    }
//    else {
//      ++i;
//    }
    ++i;
  }
}

void addRegionsToUseCountTable(SlipScriptReader::NameToRegionMap& input,
                        UseCountTable& useCountTable,
                        int minLength, int maxLength,
                        bool recursive = false) {
  for (SlipScriptReader::NameToRegionMap::iterator it = input.begin();
       it != input.end();
       ++it) {
    SlipScriptReader::ResultCollection& results = it->second.strings;
    for (SlipScriptReader::ResultCollection::iterator jt = results.begin();
         jt != results.end();
         ++jt) {
//      std::cerr << jt->srcOffset << std::endl;
      if (jt->isLiteral) continue;
      if (jt->isNotCompressible) continue;
      
      SlipMsgConsts::Mode mode = getModeFromFontName(jt->finalFontName);
      
      addStringToUseCountTable(jt->str, useCountTable,
                               minLength, maxLength,
                               mode, recursive);
    }
  }
}

void buildEfficiencyTable(UseCountTable& useCountTable,
                        EfficiencyTable& efficiencyTable,
                        std::unordered_map<int, int>& recursionDepthMap,
                        int dictCodeLen = 1,
                        int maxRecursionDepth = -1) {
  for (UseCountTable::iterator it = useCountTable.begin();
       it != useCountTable.end();
       ++it) {
    std::string str = it->first;
    // penalize by 1 byte (length of the dictionary code)
    double strLen = str.size() - dictCodeLen;
    double uses = it->second;
//    efficiencyTable[str] = strLen / uses;
    
    if (maxRecursionDepth != -1) {
      bool limitReached = false;
      for (const auto c: str) {
        int val = (unsigned char)c;
        auto findIt = recursionDepthMap.find(val);
        // stop if any entry in the string exceeds the max recursion depth
        if ((findIt != recursionDepthMap.end())
            && (findIt->second >= maxRecursionDepth)) {
          limitReached = true;
          break;
        }
      }
      
      if (limitReached) continue;
    }
    
    // wow i'm dumb
//    efficiencyTable[strLen / uses] = str;
    // TODO: prefer shorter strings if equally efficient
    if (strLen == 0) continue;
    efficiencyTable[(double)1 / (strLen * uses)] = str;
  }
}

void applyDictionaryEntry(std::string entry,
                          SlipScriptReader::NameToRegionMap& input,
                          std::string replacement) {
  for (SlipScriptReader::NameToRegionMap::iterator it = input.begin();
       it != input.end();
       ++it) {
    SlipScriptReader::ResultCollection& results = it->second.strings;
    int index = -1;
    for (SlipScriptReader::ResultCollection::iterator jt = results.begin();
         jt != results.end();
         ++jt) {
      ++index;
      
      if (jt->isNotCompressible) continue;
      
      // HACK: set mode based on whatever the final font was
      SlipMsgConsts::Mode mode = getModeFromFontName(jt->finalFontName);
      
      std::string str = jt->str;
      if (str.size() < entry.size()) continue;
      
      std::string newStr;
      int i;
      for (i = 0; i < str.size() - entry.size(); ) {
        if (SlipMsgConsts::isOp(mode, (unsigned char)str[i])) {
//          int numParams = numOpParamWords((unsigned char)str[i]);
//          
//          newStr += str[i];
//          for (int j = 0; j < numParams; j++) {
//            newStr += str[i + 1 + j];
//          }
//          
//          ++i;
//          i += numParams;
          
//          newStr += str[i];
//          ++i;
//          continue;
          
          int numParams = SlipMsgConsts::getOpArgsSize(mode, (unsigned char)str[i]);
          newStr += str[i++];
          for (int j = 0; j < numParams; j++) {
            newStr += str[i + j];
          }
          i += numParams;
          
          continue;
        }
        
        if (entry.compare(str.substr(i, entry.size())) == 0) {
          newStr += replacement;
          i += entry.size();
        }
        else {
          newStr += str[i];
          ++i;
        }
      }
      
      while (i < str.size()) newStr += str[i++];
      
      jt->str = newStr;
    }
  }
}

// FIXME: come now, explain to me why LOWERING the max recursion depth
// is INCREASING the efficiency of the compression.
// i've clearly screwed something up here.
void generateCompressionDictionary(
    SlipScriptReader::NameToRegionMap& results,
    std::string outputDictFileName,
    int minLen = 2,
    int lenLimit = 4,
    bool recursive = true,
    int maxRecursionDepth = -1) {
  
  // TODO: if further compaction is desired, FF could be reserved for an
  // extended (multi-byte) compression sequence, where e.g. FF 80+ targets
  // additional entries. (which need to be at least 3 bytes each to be
  // efficient. would we need to rework things to check the efficiency
  // of assigning each command to a single vs. multi-byte sequence?)
  // but i don't believe we'll need such a scheme here, so i'm not planning
  // to bother.
  
  TBufStream dictOfs;
  std::unordered_map<int, int> recursionDepthMap;
  for (int i = 0; i < maxDictionarySymbols; i++) {
//    cerr << i << endl;
    UseCountTable useCountTable;
    addRegionsToUseCountTable(results, useCountTable,
      minLen, lenLimit, recursive);
    EfficiencyTable efficiencyTable;
    buildEfficiencyTable(useCountTable, efficiencyTable, recursionDepthMap,
      1, maxRecursionDepth);
    
//    std::cout << efficiencyTable.begin()->first << std::endl;
    
    // if no compressions are possible, give up
    if (efficiencyTable.empty()) break;
    
    std::string symToReplace = efficiencyTable.begin()->second;
    int symbol = i + textCharsEnd;
    
    int recursionDepth = -1;
    for (const auto c: symToReplace) {
      int val = (unsigned char)c;
/*      if (val >= textCharsEnd) {
        if (recursionDepthMap.find(val) == recursionDepthMap.end()) {
          recursionDepthMap[val] = 1;
        }
        else {
          ++(recursionDepthMap[val]);
        }
      }*/
//      std::cerr << "x: " << std::hex << val << std::endl;
      auto findIt = recursionDepthMap.find(val);
      if ((findIt != recursionDepthMap.end())
          && (findIt->second > recursionDepth)) {
        recursionDepth = findIt->second;
      }
    }
    ++recursionDepth;
    recursionDepthMap[symbol] = recursionDepth;
//    std::cerr << "x2: " << std::hex << recursionDepthMap[symbol] << std::endl;
    
    applyDictionaryEntry(efficiencyTable.begin()->second,
                         results,
                         std::string() + (char)symbol);
    
    // debug
    TBufStream temp;
    temp.writeString(efficiencyTable.begin()->second);
    temp.seek(0);
    std::cout << std::hex << i << " (" << recursionDepth << ")" << ": ";
    binToDcb(temp, cout);
//    std::cout << "\"";
//    while (!temp.eof()) {
//      std::cout << table.getEntry(temp.get());
//    }
//    std::cout << "\"" << std::endl;
    
    dictOfs.writeString(efficiencyTable.begin()->second);
    // FIXME: relies on 0 as fill char
    dictOfs.alignToBoundary(lenLimit - 1);
  }
  
/*  for (int i = 0; i < 0x80; i++) {
//    cerr << i << endl;
    UseCountTable useCountTable;
    addRegionsToUseCountTable(results, useCountTable, 3, 5, false);
    EfficiencyTable efficiencyTable;
    buildEfficiencyTable(useCountTable, efficiencyTable, 2);
    
//    std::cout << efficiencyTable.begin()->first << std::endl;
    
    // if no compressions are possible, give up
    if (efficiencyTable.empty()) break;
    
//    int symbol = i;
    int symbol1 = 0xFF;
    int symbol2 = i;
    applyDictionaryEntry(efficiencyTable.begin()->second,
                         results,
                         std::string() + (char)symbol1 + (char)symbol2);
    
    // debug
    TBufStream temp;
    temp.writeString(efficiencyTable.begin()->second);
    temp.seek(0);
    std::cout << std::hex << i << ": ";
    binToDcb(temp, cout);
//    std::cout << "\"";
//    while (!temp.eof()) {
//      std::cout << table.getEntry(temp.get());
//    }
//    std::cout << "\"" << std::endl;
    
    dictOfs.writeString(efficiencyTable.begin()->second);
  }*/
  
/*  for (int i = 0x80; i < 0x100; i++) {
//    cerr << i << endl;
    UseCountTable useCountTable;
    addRegionsToUseCountTable(results, useCountTable, 4, 5, true);
    EfficiencyTable efficiencyTable;
    buildEfficiencyTable(useCountTable, efficiencyTable, 2);
    
//    std::cout << efficiencyTable.begin()->first << std::endl;
    
    // if no compressions are possible, give up
    if (efficiencyTable.empty()) break;
    
//    int symbol = i;
    int symbol1 = 0xFF;
    int symbol2 = i;
    applyDictionaryEntry(efficiencyTable.begin()->second,
                         results,
                         std::string() + (char)symbol1 + (char)symbol2);
    
    // debug
    TBufStream temp;
    temp.writeString(efficiencyTable.begin()->second);
    temp.seek(0);
    std::cout << std::hex << i << ": ";
    binToDcb(temp, cout);
//    std::cout << "\"";
//    while (!temp.eof()) {
//      std::cout << table.getEntry(temp.get());
//    }
//    std::cout << "\"" << std::endl;
    
    dictOfs.writeString(efficiencyTable.begin()->second);
  }*/
  
//  dictOfs.save((outPrefix + "dictionary.bin").c_str());
  dictOfs.save(outputDictFileName.c_str());
}

// merge a set of NameToRegionMaps into a single NameToRegionMap
void mergeResultMaps(
    std::vector<SlipScriptReader::NameToRegionMap*>& allSrcPtrs,
    SlipScriptReader::NameToRegionMap& dst) {
  int targetOutputId = 0;
  for (std::vector<SlipScriptReader::NameToRegionMap*>::iterator it
        = allSrcPtrs.begin();
       it != allSrcPtrs.end();
       ++it) {
    SlipScriptReader::NameToRegionMap& src = **it;
    for (SlipScriptReader::NameToRegionMap::iterator jt = src.begin();
         jt != src.end();
         ++jt) {
      if (jt->second.propertyIsTrue("uncompressible")) continue;
      dst[TStringConversion::intToString(targetOutputId++)] = jt->second;
    }
  }
}

// undo the effect of mergeResultMaps(), applying any changes made to
// the merged maps back to the separate originals
void unmergeResultMaps(
    SlipScriptReader::NameToRegionMap& src,
    std::vector<SlipScriptReader::NameToRegionMap*>& allSrcPtrs) {
  int targetInputId = 0;
  for (std::vector<SlipScriptReader::NameToRegionMap*>::iterator it
        = allSrcPtrs.begin();
       it != allSrcPtrs.end();
       ++it) {
    SlipScriptReader::NameToRegionMap& dst = **it;
    for (SlipScriptReader::NameToRegionMap::iterator jt = dst.begin();
         jt != dst.end();
         ++jt) {
      if (jt->second.propertyIsTrue("uncompressible")) continue;
      jt->second = src[TStringConversion::intToString(targetInputId++)];
    }
  }
}

//==============================================================
// export functions
//==============================================================

void outputPrefixedStringInclude(std::ostream& includeOfs,
    std::string prefix, std::string name, std::string value) {
  includeOfs << ".define " << prefix << name
    << " \"" << value << "\""
    << std::endl;
}

void outputPrefixedNumInclude(std::ostream& includeOfs,
    std::string prefix, std::string name, int value) {
  if (value >= 0) {
    includeOfs << ".define " << prefix << name
      << " " << TStringConversion::intToString(value, TStringConversion::baseHex)
      << std::endl;
  }
  else {
    includeOfs << ".define " << prefix << name
      << " " << TStringConversion::intToString(value, TStringConversion::baseDec)
      << std::endl;
  }
}

void readScript(std::string filename, SlipScriptReader::NameToRegionMap& dst,
                std::string localeId) {
  TBufStream ifs;
  ifs.open(filename.c_str());
  SlipScriptReader(ifs, dst, localeId)();
}

void exportGenericString(SlipScriptReader::ResultString& str,
                         std::string prefix, bool omitEmpty = false) {
  if (omitEmpty && (str.str.size() <= 0)) return;
  
  std::string outName = prefix + str.id + ".bin";
  TFileManip::createDirectoryForFile(outName);
  
  TBufStream ofs;
  ofs.writeString(str.str);
  
  if (!str.propertyIsTrue("noTerminator")) {
    ofs.writeu8(SlipMsgConsts::opcode_end);
  }
  
  if (ofs.size() <= 0) return;
  
  ofs.save(outName.c_str());
}

void exportGenericRegion(SlipScriptReader::ResultCollection& results,
                         std::string prefix, bool omitEmpty = false) {
  for (SlipScriptReader::ResultCollection::iterator it = results.begin();
       it != results.end();
       ++it) {
//    if (it->str.size() <= 0) continue;
    SlipScriptReader::ResultString& str = *it;
    exportGenericString(str, prefix, omitEmpty);
  }
}

void exportGenericRegionWithIncludes(
    SlipScriptReader::ResultCollection& results,
    std::string prefix,
    std::ostream& includeOfs, std::string mapIncNameStr,
    std::string nameSuffix) {
  exportGenericRegion(results, prefix);
  
  int index = 0;
  for (auto& str: results) {
    outputPrefixedStringInclude(includeOfs, mapIncNameStr,
      nameSuffix + TStringConversion::intToString(index++),
      prefix + str.id + ".bin");
  }
}

void exportGenericRegionMap(SlipScriptReader::NameToRegionMap& results,
                         std::string prefix) {
  for (auto it: results) {
    exportGenericRegion(it.second.strings, prefix);
  }
}

std::string strIdToLabel(std::string str) {
  for (auto& c: str) if (c == '-') c = '_';
  return str;
}

void mergeIntoRegion(SlipScriptReader::ResultRegion& dst,
                     const SlipScriptReader::ResultRegion& src) {
  for (const auto& str: src.strings) {
    dst.strings.push_back(str);
  }
}

void mergeIntoRegionIfExists(SlipScriptReader::ResultRegion& dst,
                             const SlipScriptReader::NameToRegionMap& regions,
                             std::string regionName) {
  auto findIt = regions.find(regionName);
  if (findIt == regions.end()) return;
  mergeIntoRegion(dst, findIt->second);
}
  
void exportAsmStringUnbackground(SlipScriptReader::ResultRegion& region,
    std::string outFileName, std::string targetMetabankName,
    int bankOffset, int loadAddr) {
  
  std::ostringstream oss;
  
  for (const auto& item: region.strings) {
    int mappedAddr = (item.originalOffset - (bankOffset * 0x2000));
    if (mappedAddr < 0) {
      throw TGenericException(T_SRCANDLINE,
                              "exportAsmUnbackground()",
                              "bad offset");
    }
    mappedAddr += loadAddr;
    
    oss << "  unbackgroundMetabank \"" << targetMetabankName << "\""
      << "," << as2bHexPrefix(mappedAddr)
      << "," << as2bHexPrefix(mappedAddr + item.originalSize - 1)
      << std::endl;
  }
  
  TBufStream ofs;
  ofs.writeString(oss.str());
  TFileManip::createDirectoryForFile(outFileName);
  ofs.save(outFileName.c_str());
}
  
void exportAsmStringTable(SlipScriptReader::ResultRegion& region,
    std::string outFileName, std::string labelPrefix = "") {
  
  std::ostringstream oss;
  
  for (const auto& item: region.strings) {
/*    int mappedAddr = (item.originalOffset - (bankOffset * 0x2000));
    if (mappedAddr < 0) {
      throw TGenericException(T_SRCANDLINE,
                              "exportAsmUnbackground()",
                              "bad offset");
    }
    mappedAddr += loadAddr;
    
    oss << "  unbackgroundMetabank \"" << targetMetabankName << "\""
      << "," << as2bHexPrefix(mappedAddr)
      << "," << as2bHexPrefix(mappedAddr + item.originalSize - 1)
      << std::endl;*/
    TBufStream ofs;
    ofs.writeString(item.str);
    ofs.put(0x00);
    ofs.seek(0);
    
    oss << "  " << labelPrefix << strIdToLabel(item.id) << ":" << std::endl;
    binToDcb(ofs, oss);
  }
  
  TBufStream ofs;
  ofs.writeString(oss.str());
  TFileManip::createDirectoryForFile(outFileName);
  ofs.save(outFileName.c_str());
}
  
void exportAsmStringGenerator(SlipScriptReader::ResultRegion& region,
    std::string outFileName, std::string targetMetabankName,
    std::string labelPrefix = "") {
  
  std::ostringstream oss;
  
  int num = 0;
  for (const auto& item: region.strings) {
    TBufStream ofs;
    ofs.writeString(item.str);
    ofs.put(0x00);
    ofs.seek(0);
    
    oss << ".section \"" << targetMetabankName << " hardcoded strings "
      << num
      << "\""
      << " BANK metabank_" << targetMetabankName << " FREE" << std::endl;
    
    oss << "  " << labelPrefix << strIdToLabel(item.id) << ":" << std::endl;
    binToDcb(ofs, oss);
    
    oss << ".ends" << std::endl;
    
    ++num;
  }
  
  TBufStream ofs;
  ofs.writeString(oss.str());
  TFileManip::createDirectoryForFile(outFileName);
  ofs.save(outFileName.c_str());
}
  
void exportAsmStringOverwrite(SlipScriptReader::ResultRegion& region,
    std::string outFileName, std::string targetMetabankName,
    int bankOffset, int loadAddr) {
  
  std::ostringstream oss;
  
  for (const auto& item: region.strings) {
    int num = 0;
    while (true) {
      std::string name = std::string("hardcoded_ref_")
        + TStringConversion::intToString(num);
      if (!item.hasProperty(name)) break;
      
      int rawOffset = TStringConversion::stringToInt(
        item.properties.at(name));
      int mappedAddr = (rawOffset - (bankOffset * 0x2000));
      if (mappedAddr < 0) {
        throw TGenericException(T_SRCANDLINE,
                                "exportAsmStringOverwrite()",
                                "bad offset");
      }
      mappedAddr += loadAddr;
      
      oss << "  rewriteStringPtr metabank_" << targetMetabankName
        << "," << as2bHexPrefix(mappedAddr)
        << "," << strIdToLabel(item.id)
        << std::endl;
      
      ++num;
    }
  }
  
  TBufStream ofs;
  ofs.writeString(oss.str());
  TFileManip::createDirectoryForFile(outFileName);
  ofs.save(outFileName.c_str());
}

void exportStringTableAsmData(SlipScriptReader::ResultRegion& region,
    std::string outFileBase, std::string targetMetabankName,
    int bankOffset, int loadAddr) {
  exportAsmStringUnbackground(region,
    std::string("asm/gen/unbg/") + outFileBase + ".inc",
    targetMetabankName, bankOffset, loadAddr);
  exportAsmStringTable(region,
    std::string("asm/gen/strtbl/") + outFileBase + ".inc");
}

void exportHardcodedSectionAsmData(SlipScriptReader::ResultRegion& region,
    std::string outFileBase, std::string targetMetabankName,
    int bankOffset, int loadAddr) {
  exportAsmStringUnbackground(region,
    std::string("asm/gen/unbg/") + outFileBase + "_strings_hardcoded.inc",
    targetMetabankName, bankOffset, loadAddr);
  exportAsmStringGenerator(region,
    std::string("asm/gen/string_sets/") + outFileBase + "_strings_hardcoded.inc",
    targetMetabankName);
  exportAsmStringOverwrite(region,
    std::string("asm/gen/string_overwrites/") + outFileBase + "_strings_hardcoded.inc",
    targetMetabankName, bankOffset, loadAddr);
//  exportAsmStringTable(region,
//    std::string("asm/gen/strtbl/") + outFileBase + ".inc");
}

void exportStringOverwriteAsmInc(SlipScriptReader::ResultRegion& region,
    std::string filenameBase, int loadAddr, std::string fontFileName,
    std::string outFileName) {
  // ideally, we would simply declare freespaces for all strings in the region
  // and let the assembler handle allocating strings to them, as with wla-dx.
  // but here, the only way to do that is through assembler macros, and that
  // makes optimal allocation simply too slow to be acceptable.
  // as a compromise, we instead:
  // - declare string freespaces as appropriate
  // - keep track of freespaces and allocate strings to them manually (and
  //   optimally)
  // - output an array containing the freespace names, so these can be assigned
  //   content within the assembler if desired
  //
  // since we're allocating space manually anyway, we also include the string
  // content directly within the output INC file as DC.B statements, to save
  // the assembler having to manually open and process thousands of tiny
  // individual string files.
  
  std::ostringstream oss;
  
  oss << ";==============================="  << std::endl;
  oss << "  OPEN_FILE F_" << filenameBase << std::endl;
  oss << ";==============================="  << std::endl;
  oss << std::endl;
  
  // declare free space at string's original location
  TFreeSpace freeSpace;
  std::unordered_map<int,std::string> freeSpaceRangeNameMap;
  {
    int strNum = -1;
    for (const auto& item: region.strings) {
      // first 3 bytes of string are reserved for jump sequence
      ++strNum;
      if (item.originalSize <= 3) {
        continue;
      }
      
      int fsLocation = item.originalOffset + 3;
      int fsSize = item.originalSize - 3;
      std::string fsName = std::string("fs_")
        + filenameBase + "_str_"
        + TStringConversion::intToString(loadAddr + fsLocation,
             TStringConversion::baseHex);
      
      oss << "  MAKE_FREESPACE " << fsName
        << ","
        << TStringConversion::intToString(loadAddr + fsLocation,
             TStringConversion::baseHex)
        << ","
        << TStringConversion::intToString(fsSize,
             TStringConversion::baseHex)
        << std::endl;
      
      freeSpace.free(fsLocation, fsSize);
      // very dumb solution to mapping position ranges to corresponding names,
      // but i think we can live with it
      for (int i = 0; i < fsSize; i++) {
        freeSpaceRangeNameMap[fsLocation + i] = fsName;
      }
    }
    
    oss << std::endl;
  }
  
  {
    int strNum = -1;
    for (const auto& item: region.strings) {
      ++strNum;
      if (item.originalSize < 3) {
        continue;
      }
      
      std::string labelName = filenameBase
        + "_strData_" + TStringConversion::intToString(strNum,
             TStringConversion::baseDec);
      
      TBufStream temp;
      temp.writeString(item.str);
      // append terminator
      temp.writeu8(0x00);
      temp.seek(0);
      
      int itemSize = temp.size();
      std::string fsName = fontFileName;
      int offset = freeSpace.claim(itemSize);
      if (offset != -1) {
        fsName = freeSpaceRangeNameMap.at(offset);
      }
      
      oss << "  OPEN_FREESPACE " << fsName << std::endl;
      oss << "    " << labelName << ":" << std::endl;
      binToDcb(temp, oss);
      oss << "  CLOSE_FREESPACE" << std::endl;
      
      oss << "  SECTION_OVERWRITE autoSection_" << labelName
        << "_jump"
        << ","
        << TStringConversion::intToString((loadAddr + item.originalOffset),
             TStringConversion::baseHex)  << std::endl;
      oss << "    MAKE_STRING_JUMP_3B " << labelName << std::endl;
      oss << "  ENDS" << std::endl;
      
      oss << std::endl;
    }
  }
  
  // TODO: output array containing freespace names
  
  TBufStream ofs;
  ofs.writeString(oss.str());
  TFileManip::createDirectoryForFile(outFileName);
  ofs.save(outFileName.c_str());
}





//==============================================================
// main
//==============================================================

int main(int argc, char* argv[]) {
  if (argc < 4) {
    cout << "Silky Lip (MCD) script builder" << endl;
    cout << "Usage: " << argv[0] << " [inprefix] [outprefix] [locale]"
      << endl;
    return 0;
  }
  
//  string infile(argv[1]);
  string inPrefix(argv[1]);
  string outPrefix(argv[2]);
  string localeId(argv[3]);

//  tableStd.readUtf8("table/slip_en.tbl");
  
  //=====
  // read script
  //=====
  
  SlipScriptReader::NameToRegionMap scriptResults;
  
  readScript((inPrefix + "spec.txt"), scriptResults, localeId);
  
//  auto sceneBlockIds = SlipMsgConsts::getSceneBlockIds();
  
  //=====
  // HACK: need uncompressed subtitle files for prerendering some lines
  //=====
  
/*  for (auto id: sceneBlockIds) {
    int sectorNum = (id * 0x80) + 2;
    std::string sectorNumStr = asHex(sectorNum);
    std::string sceneIdStr = std::string("scene_") + sectorNumStr;
    
    exportGenericRegion(scriptResults.at(sceneIdStr).strings,
      outPrefix
      + "scene_uncompressed/"
//      + sceneIdStr
      + "/", true);
  }*/
  
  //=====
  // read files to be updated
  //=====
  
  // i wrote this code so long ago i don't even remember the helpful features
  // i added for things like this
//  scriptResults.at("credits")
//    .properties["uncompressible"] = "1";
//  scriptResults.at("slot_bank69_ptrtable_0x2B80")
//    .properties["uncompressible"] = "1";
  
  //=====
  // compress main
  //=====
  
  // temporary; these are compressed separately with a simpler method
  // FIXME: this actually worsens the compression ratio of the other parts
  // of the game! how??
/*  for (auto& item: scriptResults) {
    if ((item.second.metaRegion.compare("scene") == 0)
        || (item.second.metaRegion.compare("scene_game") == 0)
        || (item.second.metaRegion.compare("mbman") == 0)
        || (item.second.metaRegion.compare("error") == 0)) {
//      std::cout << item.first << std::endl;
      item.second.properties["uncompressible"] = "1";
    }
  }*/
  
  // TODO
/*  {
    SlipScriptReader::NameToRegionMap allStrings;
    
    std::vector<SlipScriptReader::NameToRegionMap*> allSrcPtrs;
    allSrcPtrs.push_back(&scriptResults);
    
    // merge everything into one giant map for compression
    mergeResultMaps(allSrcPtrs, allStrings);
    
    #if USE_CACHED_DICTIONARY_IF_AVAILABLE
    if (TFileManip::fileExists(outPrefix + "script_dictionary.bin")) {
      TBufStream dictIfs;
      dictIfs.open((outPrefix + "script_dictionary.bin").c_str());
      
      int index = 0;
      while (!dictIfs.eof()) {
        int symbol = index + textCharsEnd;
        std::string srcStr;
        for (int i = 0; i < 4; i++) {
          char next = dictIfs.get();
          if (next != 0x00) srcStr += next;
        }
        applyDictionaryEntry(srcStr,
                             allStrings,
                             std::string() + (char)symbol);
        ++index;
      }
    }
    else {
    #endif
      {
        // compress
        generateCompressionDictionary(
          allStrings, outPrefix + "script_dictionary.bin",
          2, 5, true, 1);
      }
    #if USE_CACHED_DICTIONARY_IF_AVAILABLE
    }
    #endif
    
    // restore results from merge back to individual containers
    unmergeResultMaps(allStrings, allSrcPtrs);
  }*/
  
  //=====
  // compress simple
  //=====
  
  {
    SlipScriptReader::NameToRegionMap allStrings;
    
    for (auto& item: scriptResults) {
      if ((item.second.metaRegion.compare("scene") == 0)
          || (item.second.metaRegion.compare("credits") == 0)
          || (item.second.metaRegion.compare("ed_credits") == 0)) {
        item.second.properties["uncompressible"] = "1";
//        allStrings[item.first] = item.second;
//        std::cout << item.first << std::endl;
//        std::cerr << item.first << std::endl;
      }
    }
    
    std::vector<SlipScriptReader::NameToRegionMap*> allSrcPtrs;
    allSrcPtrs.push_back(&scriptResults);
    
    // merge everything into one giant map for compression
    mergeResultMaps(allSrcPtrs, allStrings);
    
    // NOTE: the heavy duplication in the script (especially the map blocks) has
    // some consequences for the compression dictionary generation, which sees
    // 90 duplicates of things like "I tried, but nobody was there!" and assumes
    // that it'll get really good compression by choosing pairs from such
    // strings. but the game is so poorly constructed and we have so much free
    // space in pretty much all scenarios that it really doesn't matter at all.
    
    #if USE_CACHED_DICTIONARY_IF_AVAILABLE
    if (TFileManip::fileExists(outPrefix + "script_dictionary_2b.bin")) {
      TBufStream dictIfs;
      dictIfs.open((outPrefix + "script_dictionary_2b.bin").c_str());
      
      int index = 0;
      while (!dictIfs.eof()) {
        int symbol = index + textCharsEnd;
        std::string srcStr;
        for (int i = 0; i < 2; i++) {
          char next = dictIfs.get();
          if (next != 0x00) srcStr += next;
        }
        applyDictionaryEntry(srcStr,
                             allStrings,
                             std::string() + (char)symbol);
        ++index;
      }
    }
    else {
    #endif
      {
        // compress
        generateCompressionDictionary(
          allStrings, outPrefix + "script_dictionary_2b.bin",
          2, 3, false);
      }
    #if USE_CACHED_DICTIONARY_IF_AVAILABLE
    }
    #endif
    
/*    {
      // compress
      generateCompressionDictionary(
        allStrings, outPrefix + "script_dictionary_2b.bin",
        2, 3, false);
    }*/
    
    // restore results from merge back to individual containers
    unmergeResultMaps(allStrings, allSrcPtrs);
    
/*    for (auto& item: scriptResults) {
      if ((item.second.metaRegion.compare("scene") == 0)
          || (item.second.metaRegion.compare("credits") == 0)
          ) {
        item.second = allStrings.at(item.first);
      }
    }*/
  }
  
  //=========================
  // export
  //=========================
  
  //=====
  // standard text
  //=====
  
  {
    FileList printingFileList;
    readFileList("rsrc_raw/file_lists/need_text_patch.txt", printingFileList);
    
    for (const auto& item: printingFileList) {
      std::string filenameBase = item;
      
      // the target free block is the associated font block.
      // this is contained directly in the file in most cases, but for E*** files,
      // it's in the associated P***  file instead.
      std::string fontFileName = item;
      if ((item.size() == 4) && (item[0] == 'E') && isdigit(item[1])) {
        fontFileName[0] = 'P';
      }
      
      int loadAddr = SlipMsgConsts::getFileLoadAddr(item);
      
      SlipScriptReader::ResultRegion& src = scriptResults.at(item);
      
      exportStringOverwriteAsmInc(src, filenameBase, loadAddr,
        "fs_" + fontFileName + "_fontBlock",
        outPrefix + "asm/strings/" + filenameBase + ".inc");
    }
  }
  
  //=====
  // battle new
  //=====
  
  exportGenericRegion(scriptResults.at("battle_new_spellabbrev").strings,
    outPrefix
    + "battle_new_spellabbrev/"
    , true);
  
  exportGenericRegion(scriptResults.at("battle_new_misc").strings,
    outPrefix
    + "battle_new_misc/"
    , true);
  
  //=====
  // scenes
  //=====
  
  for (auto& item: scriptResults) {
    if (item.second.metaRegion.compare("subtitle") == 0) {
      exportGenericRegion(item.second.strings,
        outPrefix
        + "scene/"
        , true);
    }
  }
  
  //=====
  // ed credits
  //=====
  
  exportGenericRegion(scriptResults.at("ed_credits").strings,
    "out/script/ed_credits/");
  
  //=====
  // credits
  //=====
  
  exportGenericRegion(scriptResults.at("credits").strings,
    "out/script/credits/");
  
  //=====
  // new
  //=====
  
  exportGenericRegion(scriptResults.at("new_citymap").strings,
    "out/script/new_citymap/");
  exportGenericRegion(scriptResults.at("new_options").strings,
    "out/script/new_options/");
  exportGenericRegion(scriptResults.at("new_interface").strings,
    "out/script/new_interface/");
  
  //=========================
  // export sizing info
  //=========================
  
  // FIXME: generating a 1MB+ file with tens of thousands of assembler defines,
  // out of which we might use maybe a few dozen, is a bit ridiculous.
  // but it gets the job done the fastest, which is what i'm mostly concerned
  // with.
/*  {
    std::string outName("asm/gen/stringsizes.inc");
    TFileManip::createDirectoryForFile(outName);
    
//    std::ofstream ofs(outName.c_str());
    TBufStream ofs;
    
    for (const auto& region: scriptResults) {
      for (const auto& string: region.second.strings) {
        std::string id = string.id;
        
        // replace hyphens with underscores to form valid names for assembler
        for (char& c: id) { if (c == '-') c = '_'; }
        
        if (string.hasProperty("GREATESTXEXTENT")) {
          int val = TStringConversion::stringToInt(
            string.properties.at("GREATESTXEXTENT"));
          ofs.writeString(std::string(".define ")
            + id
            + "_staticWidth "
            + TStringConversion::intToString(val)
            + "\n");
        }
        
        if (string.hasProperty("GREATESTYEXTENT")) {
          int val = TStringConversion::stringToInt(
            string.properties.at("GREATESTYEXTENT")) + 1;
          ofs.writeString(std::string(".define ")
            + id
            + "_staticHeight "
            + TStringConversion::intToString(val)
            + "\n");
        }
      }
    }
    
    ofs.save(outName.c_str());
  }*/
  
  return 0;
}
