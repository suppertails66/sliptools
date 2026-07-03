#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TStringConversion.h"
#include "util/TFileManip.h"
#include "util/TStringSearchAdv.h"
#include "exception/TGenericException.h"
#include "slip/SlipMsgConsts.h"
#include <unordered_map>
#include <cctype>
#include <string>
#include <vector>
#include <iostream>
#include <sstream>
#include <fstream>

using namespace std;
using namespace BlackT;
using namespace Md;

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

string as3bHex(int num) {
  string str = TStringConversion::intToString(num,
                  TStringConversion::baseHex).substr(2, string::npos);
  while (str.size() < 6) str = string("0") + str;
  
//  return "<$" + str + ">";
  return str;
}

string as3bHexPrefix(int num) {
  return "$" + as3bHex(num) + "";
}

string as4bHex(int num) {
  string str = TStringConversion::intToString(num,
                  TStringConversion::baseHex).substr(2, string::npos);
  while (str.size() < 8) str = string("0") + str;
  
//  return "<$" + str + ">";
  return str;
}

string as4bHexPrefix(int num) {
  return "$" + as4bHex(num) + "";
}

string asHex(int num) {
  string str = TStringConversion::intToString(num,
                  TStringConversion::baseHex).substr(2, string::npos);
  return str;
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

struct DefinedValue {
  enum Type {
    type_int,
    type_string,
    type_symbol
  };
  
  Type type;
  int intVal;
  std::string stringVal;
};

typedef std::unordered_map<std::string,DefinedValue> DefinitionMap;

void outputStringDefine(std::ostream& ofs, DefinitionMap& defMap,
    std::string definePrefix,
    std::string name, std::string value) {
  ofs << definePrefix << name << " equs "
    << "\"" << value << "\"" << std::endl;
  
  DefinedValue def;
  def.type = DefinedValue::type_string;
  def.stringVal = value;
  defMap[name] = def;
}

void outputSymbolDefine(std::ostream& ofs, DefinitionMap& defMap,
    std::string definePrefix,
    std::string name, std::string value) {
  ofs << definePrefix << name << " equ "
    << value << std::endl;
  
  DefinedValue def;
  def.type = DefinedValue::type_symbol;
  def.stringVal = value;
  defMap[name] = def;
}

void outputIntDefine(std::ostream& ofs, DefinitionMap& defMap,
    std::string definePrefix,
    std::string name, int value) {
  ofs << definePrefix << name << " equ "
    << value << std::endl;
  
  DefinedValue def;
  def.type = DefinedValue::type_int;
  def.intVal = value;
  defMap[name] = def;
}

void outputPremadeIntDefine(std::ostream& ofs, DefinitionMap& defMap,
    std::string definePrefix,
    std::string name, int value, std::string valueStr) {
  ofs << definePrefix << name << " equ "
    << valueStr << std::endl;
  
  DefinedValue def;
  def.type = DefinedValue::type_int;
  def.intVal = value;
  defMap[name] = def;
}

void output1bDefine(std::ostream& ofs, DefinitionMap& defMap,
    std::string definePrefix,
    std::string name, int value) {
/*  ofs << definePrefix << name << " equ "
    << as1bHexPrefix(value) << std::endl;
  
  DefinedValue def;
  def.type = DefinedValue::type_int;
  def.intVal = value;
  defMap[name] = def;*/
  
  outputPremadeIntDefine(ofs, defMap, definePrefix, name,
    value, as1bHexPrefix(value));
}

/*void output2bDefine(std::ostream& ofs, DefinitionMap& defMap,
    std::string definePrefix,
    std::string name, int value) {
  ofs << definePrefix << name << " equ "
    << as2bHexPrefix(value) << std::endl;
  
  DefinedValue def;
  def.type = DefinedValue::type_int;
  def.intVal = value;
  defMap[name] = def;
}*/

void output2bDefine(std::ostream& ofs, DefinitionMap& defMap,
    std::string definePrefix,
    std::string name, int value) {
  outputPremadeIntDefine(ofs, defMap, definePrefix, name,
    value, as2bHexPrefix(value));
}

void output3bDefine(std::ostream& ofs, DefinitionMap& defMap,
    std::string definePrefix,
    std::string name, int value) {
  outputPremadeIntDefine(ofs, defMap, definePrefix, name,
    value, as3bHexPrefix(value));
}

void output4bDefine(std::ostream& ofs, DefinitionMap& defMap,
    std::string definePrefix,
    std::string name, int value) {
  outputPremadeIntDefine(ofs, defMap, definePrefix, name,
    value, as4bHexPrefix(value));
}

void outputRelativeOffsetDefine(std::ostream& ofs, DefinitionMap& defMap,
    std::string definePrefix, int loadAddr,
    std::string name, std::string baseDefName, std::string offsetDefName) {
  // address needs to be treated as unsigned here to get correct results
  // TODO: validate that the values used here are actually integers
  long unsigned int base = defMap.at(baseDefName).intVal & 0xFFFFFFFF;
  base += defMap.at(offsetDefName).intVal;
  base += 0;
  output4bDefine(ofs, defMap, definePrefix, name,
    base);
}

void outputRelativeOffsetDefine_1b(std::ostream& ofs, DefinitionMap& defMap,
    std::string definePrefix, int loadAddr,
    std::string name, std::string baseDefName, std::string offsetDefName) {
  long unsigned int base = defMap.at(baseDefName).intVal & 0xFFFFFFFF;
  base += defMap.at(offsetDefName).intVal;
  base += 1;
  output4bDefine(ofs, defMap, definePrefix, name,
    base);
}

void outputRelativeOffsetDefine_2b(std::ostream& ofs, DefinitionMap& defMap,
    std::string definePrefix, int loadAddr,
    std::string name, std::string baseDefName, std::string offsetDefName) {
  long unsigned int base = defMap.at(baseDefName).intVal & 0xFFFFFFFF;
//  base += (((long unsigned int)defMap.at(baseDefName).intVal) & 0xFFFFFFFF);
//  std::cerr << "base: " << std::hex << base << std::endl;
  base += defMap.at(offsetDefName).intVal;
  base += 2;
//  std::cerr << "final: " << std::hex << base << std::endl;
  output4bDefine(ofs, defMap, definePrefix, name,
    base);
}

void output1bDefineReadFromStream(TBufStream& ifs, int pos,
    std::ostream& ofs,
    DefinitionMap& defMap,
    std::string definePrefix,
    std::string name) {
  ifs.seek(pos);
  int value = ifs.readu8();
  output1bDefine(ofs, defMap, definePrefix, name, value);
}

void output2bDefineReadFromStream(TBufStream& ifs, int pos,
    std::ostream& ofs,
    DefinitionMap& defMap,
    std::string definePrefix,
    std::string name) {
  ifs.seek(pos);
  int value = ifs.readu16be();
  output2bDefine(ofs, defMap, definePrefix, name, value);
}

void outputUniqueRoutineDefine(TBufStream& ifs, std::ostream& ofs,
    DefinitionMap& defMap, std::string definePrefix,
    int loadAddr, std::string name,
    std::string searchStr,
    bool optional = false) {
//  std::cerr << name << std::endl;
  TStringSearchAdvResultList results
    = TStringSearchAdv::searchFullStream(ifs, searchStr);
  if (optional && (results.size() == 0)) {
    return;
  }
  
  if (results.size() != 1) {
    throw TGenericException(T_SRCANDLINE,
                            "outputUniqueRoutineDefine()",
                            std::string("Unable to generate definition ")
                            + name
                            + ": expected 1 result, got "
                            + TStringConversion::intToString(results.size()));
  }
  
  TStringSearchAdvResult result = results.at(0);
  output2bDefine(ofs, defMap, definePrefix, name,
    result.offset + loadAddr);
  output2bDefine(ofs, defMap, definePrefix, name + "_end",
    result.offset + loadAddr + result.size);
  
  for (const auto& item: result.variables) {
    outputIntDefine(ofs, defMap, definePrefix, item.first,
      item.second.valueInt);
  }
  
  for (const auto& item: result.labels) {
    output4bDefine(ofs, defMap, definePrefix, item.first,
      loadAddr + item.second.value);
  }
}

void outputNonUniqueRoutineDefine(TBufStream& ifs, std::ostream& ofs,
    DefinitionMap& defMap, std::string definePrefix,
    int loadAddr, std::string name,
    std::string searchStr,
    bool optional = false) {
//  std::cerr << name << std::endl;
  TStringSearchAdvResultList results
    = TStringSearchAdv::searchFullStream(ifs, searchStr);
  if (optional && (results.size() == 0)) {
    return;
  }
  
  int num = 0;
  for (const auto& result: results) {
    std::string suffix = std::string("_")
      + TStringConversion::intToString(num);
//    TStringSearchAdvResult result = results.at(0);
    output2bDefine(ofs, defMap, definePrefix, name + suffix,
      result.offset + loadAddr);
    output2bDefine(ofs, defMap, definePrefix, name + suffix + "_end",
      result.offset + loadAddr + result.size);
    
    for (const auto& item: result.variables) {
      outputIntDefine(ofs, defMap, definePrefix, item.first + suffix,
        item.second.valueInt);
    }
    
    for (const auto& item: result.labels) {
      output4bDefine(ofs, defMap, definePrefix, item.first + suffix,
        loadAddr + item.second.value);
    }
    
    ++num;
  }
}

void outputUnbackground(std::ostream& ofs, std::string metabank,
    std::string definePrefix,
    std::string start, std::string limit) {
  ofs << "unbackgroundMetabank \"" << metabank
    << "\"," << definePrefix << start
    << ",(" << definePrefix << limit << "-1)" << std::endl;
}





void generateFontIncludes(std::string basefile,
    std::string moduleName, std::string definePrefix,
    int loadAddr,
    std::ostream& oss) {
  TBufStream ifs;
  ifs.open(basefile.c_str());
  
  DefinitionMap defMap;
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "fontBlock",
    "00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 04 00 20 00 00 00 00 00 00 00 00 00 00 00 00 00 00 70 05 00 70 00 00 00 00 00 00 00 00 00 00 00 00"
    , true
    );
  
  //============================
  // maps and LOAD
  // LOAD actually prefixes this with a bit set instruction, but we
  // should be able to ignore that for what we're doing
  //============================
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "printDialogueString_map",
    "31 C0 <print_x,sint16be> " // MOVE.W   D0,0xDF30
    "31 C1 <print_y,sint16be> " // MOVE.W   D1,0xDF32
    ":printDialogueString_continue_map "
    "1E 18                          " // MOVE.B   (A0)+,D7
    "67 58                          " // BEQ.S    *+0x5A [0xFFB4BA]
    "6B 34                          " // BMI.S    *+0x36 [0xFFB498]
    "0C 07 00 0D                    " // CMPI.B   #0xD,D7
    "67 1C                          " // BEQ.S    *+0x1E [0xFFB486]
    "0C 07 00 40                    " // CMPI.B   #0x40,D7
    ":offsetToDoDialogueWait_base "
    "67 00 <offsetToDoDialogueWait_offset,sint16be> " // BEQ      *+0x16E [0xFFB5DC]
    "0C 07 00 5F                    " // CMPI.B   #0x5F,D7
    "67 1A                          " // BEQ.S    *+0x1C [0xFFB492]
    "02 47 00 FF                    " // ANDI.W   #0xFF,D7
    "04 47 00 20                    " // SUBI.W   #0x20,D7
    // 8-bit codepoint mapping table
    "1E 3B 70 <*,sint8be> " // MOVE.B   (0x3A,PC,D7.W),D7
    "60 22                          " // BRA.S    *+0x24 [0xFFB4A8]
    "58 78 <print_y,sint16be> " // ADDQ.W   #4,0xDF32
    "31 F8 <print_baseX,sint16be> <print_x,sint16be> " // MOVE.W   0xDF34,0xDF30
    "60 CC                          " // BRA.S    *-0x32 [0xFFB45E]
    "52 78 <print_y,sint16be> " // ADDQ.W   #1,0xDF32
    "60 C6                          " // BRA.S    *-0x38 [0xFFB45E]
    "E1 4F                          " // LSL.W    #8,D7
    "1E 18                          " // MOVE.B   (A0)+,D7
    "4E B9 <sjisLookupStep1,uint32be> " // JSR      0xFFB748
    "4E B9 <sjisLookupStep2,uint32be> " // JSR      0xFFB6CA
    // e.g. stdPrint, which we already search for separately
    "4E B9 <*,uint32be> " // JSR      0xFFB0B6
    "4E B9 <doLineAutoWrap,uint32be> " // JSR      0xFFB682
    // bsr to dialogue delay routine, which we search for separately
    "61 00 <*,sint16be> " // BSR      *+0xEA [0xFFB59E]
    "60 A4                          " // BRA.S    *-0x5A [0xFFB45E]
    "4E 75                          " // RTS
    , true
    );
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "printSystemString_map",
    "31 C0 DF 30                    " // MOVE.W   D0,0xDF30
    "31 C1 DF 32                    " // MOVE.W   D1,0xDF32
    ":printSystemString_continue_map "
    "1E 18                          " // MOVE.B   (A0)+,D7
    "67 58                          " // BEQ.S    *+0x5A [0xFFB580]
    "6B 38                          " // BMI.S    *+0x3A [0xFFB562]
    "0C 07 00 0D                    " // CMPI.B   #0xD,D7
    "67 20                          " // BEQ.S    *+0x22 [0xFFB550]
    "0C 07 00 40                    " // CMPI.B   #0x40,D7
    "67 00 00 26                    " // BEQ      *+0x28 [0xFFB55C]
    "0C 07 00 5F                    " // CMPI.B   #0x5F,D7
    "67 1E                          " // BEQ.S    *+0x20 [0xFFB55C]
    "02 47 00 FF                    " // ANDI.W   #0xFF,D7
    "04 47 00 20                    " // SUBI.W   #0x20,D7
    // note differing address mode compared to dialogue routine due to
    // displacement being too large
    "43 FA <*,sint16be> " // LEA      (-0x8C,PC) [0xFFB4BC],A1
    "1E 31 70 00                    " // MOVE.B   (0x0,A1,D7.W),D7
    "60 22                          " // BRA.S    *+0x24 [0xFFB572]
    "58 78 DF 32                    " // ADDQ.W   #4,0xDF32
    "31 F8 DF 34 DF 30              " // MOVE.W   0xDF34,0xDF30
    "60 C8                          " // BRA.S    *-0x36 [0xFFB524]
    "52 78 DF 32                    " // ADDQ.W   #1,0xDF32
    "60 C2                          " // BRA.S    *-0x3C [0xFFB524]
    "E1 4F                          " // LSL.W    #8,D7
    "1E 18                          " // MOVE.B   (A0)+,D7
    "4E B9 <*,uint32be> " // JSR      0xFFB748
    "4E B9 <*,uint32be> " // JSR      0xFFB6CA
    "4E B9 <*,uint32be> " // JSR      0xFFB0B6
    "4E B9 <*,uint32be> " // JSR      0xFFB682
    "60 A4                          " // BRA.S    *-0x5A [0xFFB524]
    "43 F9 <printSystemString_map_transferSrc,uint32be> " // LEA      0x20C000,A1
    "2A BC 60 00 00 01              " // MOVE.L   #0x60000001,(A5)
    "30 3C 01 1F                    " // MOVE.W   #0x11F,D0
    "2C 99                          " // MOVE.L   (A1)+,(A6)
    "2C 99                          " // MOVE.L   (A1)+,(A6)
    "2C 99                          " // MOVE.L   (A1)+,(A6)
    "2C 99                          " // MOVE.L   (A1)+,(A6)
    "51 C8 FF F6                    " // DBF      D0,*-0x8 [0xFFB590]
    "4E 75                          " // RTS
    , true
    );
  
  //============================
  // CLAS, ROOM, T***
  // same as previous except for addressing modes?
  //============================
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "printDialogueString_talk",
    // cheating a bit here: this is an unsigned 32-bit value, but we want it as
    // a signed 16-bit one
    "33 C0 00 FF <print_x,sint16be> " // MOVE.W   D0,0xFFDF30
    "33 C1 00 FF <print_y,sint16be> " // MOVE.W   D1,0xFFDF32
    ":printDialogueString_continue_talk "
    "1E 18                          " // MOVE.B   (A0)+,D7
    "67 60                          " // BEQ.S    *+0x62 [0x2023DC]
    "6B 3C                          " // BMI.S    *+0x3E [0x2023BA]
    "0C 07 00 0D                    " // CMPI.B   #0xD,D7
    "67 1C                          " // BEQ.S    *+0x1E [0x2023A0]
    "0C 07 00 40                    " // CMPI.B   #0x40,D7
    ":offsetToDoDialogueWait_base "
    "67 00 <offsetToDoDialogueWait_offset,sint16be> " // BEQ      *+0x10A [0x202492]
    "0C 07 00 5F                    " // CMPI.B   #0x5F,D7
    "67 20                          " // BEQ.S    *+0x22 [0x2023B2]
    "02 47 00 FF                    " // ANDI.W   #0xFF,D7
    "04 47 00 20                    " // SUBI.W   #0x20,D7
    "1E 3B 70 <*,sint8be> " // MOVE.B   (0x42,PC,D7.W),D7
    "60 2A                          " // BRA.S    *+0x2C [0x2023CA]
    "58 79 00 FF <print_y,sint16be> " // ADDQ.W   #4,0xFFDF32
    "33 F9 00 FF <print_baseX,sint16be> 00 FF <print_x,sint16be> " // MOVE.W   0xFFDF34,0xFFDF30
    "60 C6                          " // BRA.S    *-0x38 [0x202378]
    "52 79 00 FF <print_y,sint16be> " // ADDQ.W   #1,0xFFDF32
    "60 BE                          " // BRA.S    *-0x40 [0x202378]
    "E1 4F                          " // LSL.W    #8,D7
    "1E 18                          " // MOVE.B   (A0)+,D7
    "4E B9 <*,uint32be> " // JSR      0x2025F8
    "4E B9 <*,uint32be> " // JSR      0x20257A
    "4E B9 <*,uint32be> " // JSR      0x201FB2
    "4E B9 <*,uint32be> " // JSR      0x202544
    "61 00 <*,sint16be> " // BSR      *+0x68 [0x20243E]
    "60 9C                          " // BRA.S    *-0x62 [0x202378]
    "4E 75                          " // RTS
    , true
    );
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "printSystemString_talk",
    "33 C0 00 FF DF 30              " // MOVE.W   D0,0xFFDF30
    "33 C1 00 FF DF 32              " // MOVE.W   D1,0xFFDF32
    ":printSystemString_continue_talk "
    "1E 18                          " // MOVE.B   (A0)+,D7
    "67 5C                          " // BEQ.S    *+0x5E [0x202B90]
    "6B 3C                          " // BMI.S    *+0x3E [0x202B72]
    "0C 07 00 0D                    " // CMPI.B   #0xD,D7
    "67 1C                          " // BEQ.S    *+0x1E [0x202B58]
    "0C 07 00 40                    " // CMPI.B   #0x40,D7
    "67 00 00 28                    " // BEQ      *+0x2A [0x202B6A]
    "0C 07 00 5F                    " // CMPI.B   #0x5F,D7
    "67 20                          " // BEQ.S    *+0x22 [0x202B6A]
    "02 47 00 FF                    " // ANDI.W   #0xFF,D7
    "04 47 00 20                    " // SUBI.W   #0x20,D7
    "1E 3B 70 <*,sint8be> " // MOVE.B   (0x3E,PC,D7.W),D7
    "60 2A                          " // BRA.S    *+0x2C [0x202B82]
    "58 79 00 FF DF 32              " // ADDQ.W   #4,0xFFDF32
    "33 F9 00 FF DF 34 00 FF DF 30  " // MOVE.W   0xFFDF34,0xFFDF30
    "60 C6                          " // BRA.S    *-0x38 [0x202B30]
    "52 79 00 FF DF 32              " // ADDQ.W   #1,0xFFDF32
    "60 BE                          " // BRA.S    *-0x40 [0x202B30]
    "E1 4F                          " // LSL.W    #8,D7
    "1E 18                          " // MOVE.B   (A0)+,D7
    "4E B9 <*,uint32be> " // JSR      0x2025F8
    "4E B9 <*,uint32be> " // JSR      0x20257A
    "4E B9 <*,uint32be> " // JSR      0x202766
    "4E B9 <*,uint32be> " // JSR      0x202544
    "60 A0                          " // BRA.S    *-0x5E [0x202B30]
    "4E 75                          " // RTS
    , true
    );
  
  //============================
  // battles
  // all of these are the same except for the vram send at the end
  //============================
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "printSystemString_battle_type1",
    "33 C0 <print_x,uint32be> " // MOVE.W   D0,0x208D18
    "33 C1 <print_y,uint32be> " // MOVE.W   D1,0x208D1A
    ":printSystemString_continue_battle_type1 "
    "1E 18                          " // MOVE.B   (A0)+,D7
    "67 5A                          " // BEQ.S    *+0x5C [0x205658]
    "6B 3A                          " // BMI.S    *+0x3C [0x20563A]
    "0C 07 00 0D                    " // CMPI.B   #0xD,D7
    "67 1A                          " // BEQ.S    *+0x1C [0x205620]
    "0C 07 00 40                    " // CMPI.B   #0x40,D7
    "67 14                          " // BEQ.S    *+0x16 [0x205620]
    "0C 07 00 5F                    " // CMPI.B   #0x5F,D7
    "67 20                          " // BEQ.S    *+0x22 [0x205632]
    "02 47 00 FF                    " // ANDI.W   #0xFF,D7
    "04 47 00 20                    " // SUBI.W   #0x20,D7
    "1E 3B 70 <*,sint8be> " // MOVE.B   (0x5A,PC,D7.W),D7
    "60 2A                          " // BRA.S    *+0x2C [0x20564A]
    "56 79 <print_y,uint32be> " // ADDQ.W   #3,0x208D1A
    "33 F9 <print_baseX,uint32be> <print_x,uint32be>  " // MOVE.W   0x208D1C,0x208D18
    "60 C8                          " // BRA.S    *-0x36 [0x2055FA]
    "52 79 <print_y,uint32be> " // ADDQ.W   #1,0x208D1A
    "60 C0                          " // BRA.S    *-0x3E [0x2055FA]
    "E1 4F                          " // LSL.W    #8,D7
    "1E 18                          " // MOVE.B   (A0)+,D7
    "4E B9 <*,uint32be> " // JSR      0x2057A2
    "4E B9 <*,uint32be> " // JSR      0x205724
    "4E B9 <*,uint32be> " // JSR      0x2052AA
    "4E B9 <*,uint32be> " // JSR      0x2056D6
    "60 A2                          " // BRA.S    *-0x5C [0x2055FA]
    "43 F9 <printSystemString_battle_transferSrc,uint32be> " // LEA      0x208D1E,A1
    "2A BC 78 00 00 02              " // MOVE.L   #0x78000002,(A5)
    "30 3C 00 BF                    " // MOVE.W   #0xBF,D0
    "2C 99                          " // MOVE.L   (A1)+,(A6)
    "2C 99                          " // MOVE.L   (A1)+,(A6)
    "2C 99                          " // MOVE.L   (A1)+,(A6)
    "2C 99                          " // MOVE.L   (A1)+,(A6)
    "51 C8 FF F6                    " // DBF      D0,*-0x8 [0x205668]
    "4E 75                          " // RTS
    , true
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "printSystemString_battle_type2",
    "33 C0 <*,uint32be> " // MOVE.W   D0,0x208D18
    "33 C1 <*,uint32be> " // MOVE.W   D1,0x208D1A
    ":printSystemString_continue_battle_type2 "
    "1E 18                          " // MOVE.B   (A0)+,D7
    "67 5A                          " // BEQ.S    *+0x5C [0x205C76]
    "6B 3A                          " // BMI.S    *+0x3C [0x205C58]
    "0C 07 00 0D                    " // CMPI.B   #0xD,D7
    "67 1A                          " // BEQ.S    *+0x1C [0x205C3E]
    "0C 07 00 40                    " // CMPI.B   #0x40,D7
    "67 14                          " // BEQ.S    *+0x16 [0x205C3E]
    "0C 07 00 5F                    " // CMPI.B   #0x5F,D7
    "67 20                          " // BEQ.S    *+0x22 [0x205C50]
    "02 47 00 FF                    " // ANDI.W   #0xFF,D7
    "04 47 00 20                    " // SUBI.W   #0x20,D7
    "1E 3B 70 <*,sint8be> " // MOVE.B   (0x5A,PC,D7.W),D7
    "60 2A                          " // BRA.S    *+0x2C [0x205C68]
    "56 79 <*,uint32be> " // ADDQ.W   #3,0x208D1A
    "33 F9 <*,uint32be> <*,uint32be> " // MOVE.W   0x208D1C,0x208D18
    "60 C8                          " // BRA.S    *-0x36 [0x205C18]
    "52 79 <*,uint32be> " // ADDQ.W   #1,0x208D1A
    "60 C0                          " // BRA.S    *-0x3E [0x205C18]
    "E1 4F                          " // LSL.W    #8,D7
    "1E 18                          " // MOVE.B   (A0)+,D7
    "4E B9 <*,uint32be> " // JSR      0x205DC0
    "4E B9 <*,uint32be> " // JSR      0x205D42
    "4E B9 <*,uint32be> " // JSR      0x2058C8
    "4E B9 <*,uint32be> " // JSR      0x205CF4
    "60 A2                          " // BRA.S    *-0x5C [0x205C18]
    "43 F9 <*,uint32be> " // LEA      0x208D1E,A1
    "2A BC 78 00 00 02              " // MOVE.L   #0x78000002,(A5)
    "30 3C 00 BB                    " // MOVE.W   #0xBB,D0
    "2C 99                          " // MOVE.L   (A1)+,(A6)
    "2C 99                          " // MOVE.L   (A1)+,(A6)
    "2C 99                          " // MOVE.L   (A1)+,(A6)
    "2C 99                          " // MOVE.L   (A1)+,(A6)
    "51 C8 FF F6                    " // DBF      D0,*-0x8 [0x205C86]
    "4E 75                          " // RTS
    , true
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "printSystemString_battle_type3",
    "33 C0 <*,uint32be> " // MOVE.W   D0,0x208D18
    "33 C1 <*,uint32be> " // MOVE.W   D1,0x208D1A
    ":printSystemString_continue_battle_type3 "
    "1E 18                          " // MOVE.B   (A0)+,D7
    "67 5A                          " // BEQ.S    *+0x5C [0x2061E6]
    "6B 3A                          " // BMI.S    *+0x3C [0x2061C8]
    "0C 07 00 0D                    " // CMPI.B   #0xD,D7
    "67 1A                          " // BEQ.S    *+0x1C [0x2061AE]
    "0C 07 00 40                    " // CMPI.B   #0x40,D7
    "67 14                          " // BEQ.S    *+0x16 [0x2061AE]
    "0C 07 00 5F                    " // CMPI.B   #0x5F,D7
    "67 20                          " // BEQ.S    *+0x22 [0x2061C0]
    "02 47 00 FF                    " // ANDI.W   #0xFF,D7
    "04 47 00 20                    " // SUBI.W   #0x20,D7
    "1E 3B 70 <*,sint8be> " // MOVE.B   (0x5A,PC,D7.W),D7
    "60 2A                          " // BRA.S    *+0x2C [0x2061D8]
    "56 79 <*,uint32be> " // ADDQ.W   #3,0x208D1A
    "33 F9 <*,uint32be> <*,uint32be> " // MOVE.W   0x208D1C,0x208D18
    "60 C8                          " // BRA.S    *-0x36 [0x206188]
    "52 79 <*,uint32be> " // ADDQ.W   #1,0x208D1A
    "60 C0                          " // BRA.S    *-0x3E [0x206188]
    "E1 4F                          " // LSL.W    #8,D7
    "1E 18                          " // MOVE.B   (A0)+,D7
    "4E B9 <*,uint32be> " // JSR      0x206330
    "4E B9 <*,uint32be> " // JSR      0x2062B2
    "4E B9 <*,uint32be> " // JSR      0x205E38
    "4E B9 <*,uint32be> " // JSR      0x206264
    "60 A2                          " // BRA.S    *-0x5C [0x206188]
    "43 F9 <*,uint32be> " // LEA      0x208D1E,A1
    "2A BC 44 00 00 03              " // MOVE.L   #0x44000003,(A5)
    "30 3C 01 7B                    " // MOVE.W   #0x17B,D0
    "2C 99                          " // MOVE.L   (A1)+,(A6)
    "2C 99                          " // MOVE.L   (A1)+,(A6)
    "2C 99                          " // MOVE.L   (A1)+,(A6)
    "2C 99                          " // MOVE.L   (A1)+,(A6)
    "51 C8 FF F6                    " // DBF      D0,*-0x8 [0x2061F6]
    "4E 75                          " // RTS
    , true
    );
  // only in SMP1, replacing normal type3:
  // differs only by including BSET #0x0,0xFFFC02 before the RTS
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "printSystemString_battle_type3_alt",
    "33 C0 <*,uint32be> " // MOVE.W   D0,0x208D18
    "33 C1 <*,uint32be> " // MOVE.W   D1,0x208D1A
    ":printSystemString_continue_battle_type3_alt "
    "1E 18                          " // MOVE.B   (A0)+,D7
    "67 5A                          " // BEQ.S    *+0x5C [0x2061E6]
    "6B 3A                          " // BMI.S    *+0x3C [0x2061C8]
    "0C 07 00 0D                    " // CMPI.B   #0xD,D7
    "67 1A                          " // BEQ.S    *+0x1C [0x2061AE]
    "0C 07 00 40                    " // CMPI.B   #0x40,D7
    "67 14                          " // BEQ.S    *+0x16 [0x2061AE]
    "0C 07 00 5F                    " // CMPI.B   #0x5F,D7
    "67 20                          " // BEQ.S    *+0x22 [0x2061C0]
    "02 47 00 FF                    " // ANDI.W   #0xFF,D7
    "04 47 00 20                    " // SUBI.W   #0x20,D7
    "1E 3B 70 <*,sint8be> " // MOVE.B   (0x5A,PC,D7.W),D7
    "60 2A                          " // BRA.S    *+0x2C [0x2061D8]
    "56 79 <*,uint32be> " // ADDQ.W   #3,0x208D1A
    "33 F9 <*,uint32be> <*,uint32be> " // MOVE.W   0x208D1C,0x208D18
    "60 C8                          " // BRA.S    *-0x36 [0x206188]
    "52 79 <*,uint32be> " // ADDQ.W   #1,0x208D1A
    "60 C0                          " // BRA.S    *-0x3E [0x206188]
    "E1 4F                          " // LSL.W    #8,D7
    "1E 18                          " // MOVE.B   (A0)+,D7
    "4E B9 <*,uint32be> " // JSR      0x206330
    "4E B9 <*,uint32be> " // JSR      0x2062B2
    "4E B9 <*,uint32be> " // JSR      0x205E38
    "4E B9 <*,uint32be> " // JSR      0x206264
    "60 A2                          " // BRA.S    *-0x5C [0x206188]
    "43 F9 <*,uint32be> " // LEA      0x208D1E,A1
    "2A BC 44 00 00 03              " // MOVE.L   #0x44000003,(A5)
    "30 3C 01 7B                    " // MOVE.W   #0x17B,D0
    "2C 99                          " // MOVE.L   (A1)+,(A6)
    "2C 99                          " // MOVE.L   (A1)+,(A6)
    "2C 99                          " // MOVE.L   (A1)+,(A6)
    "2C 99                          " // MOVE.L   (A1)+,(A6)
    "51 C8 FF F6                    " // DBF      D0,*-0x8 [0x2061F6]
    "08 F9 00 00 00 FF FC 02 " // BSET     #0x0,0xFFFC02
    "4E 75                          " // RTS
    , true
    );
  
  //============================
  // and every single module gets its own variation on the
  // wait-for-button-to-advance-dialogue code, because of course
  // it does.
  // these are designed as an extension of the print loop and branch
  // directly into it, so we must locate them all and identify the final
  // BRA location so we can turn it into a callable subroutine instead.
  //============================
  
  // CLAS/ROOM
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "doDialogueWait_clas",
    "2F 08                          " // MOVE.L   A0,-(A7)
    "33 FC 00 1E <*,uint32be>        " // MOVE.W   #0x1E,0xFFE5B2
    "08 79 00 00 <*,uint32be>        " // BCHG     #0x0,0xFFE5B0
    "67 0E                          " // BEQ.S    *+0x10 [0x201340]
    "43 F9 <*,uint32be>              " // LEA      0x200D92,A1
    "23 C9 <*,uint32be>              " // MOVE.L   A1,0xFFE5B4
    "60 0C                          " // BRA.S    *+0xE [0x20134C]
    "43 F9 <*,uint32be>              " // LEA      0x200D9A,A1
    "23 C9 <*,uint32be>              " // MOVE.L   A1,0xFFE5B4
    "23 FC <*,uint32be> <*,uint32be>  " // MOVE.L   #0xFFDA8A,0xFFDD0A
    "13 FC 00 00 <*,uint32be>        " // MOVE.B   #0x0,0xFFDD33
    "30 3C 01 28                    " // MOVE.W   #0x128,D0
    "32 3C 00 98                    " // MOVE.W   #0x98,D1
    "22 79 <*,uint32be>              " // MOVEA.L  0xFFE5B4,A1
    "61 00 <*,sint16be>                    " // BSR      *-0x1112 [0x20025A]
    "61 00 <*,sint16be>                    " // BSR      *-0x1122 [0x20024E]
    "08 F9 00 03 00 FF FC 02        " // BSET     #0x3,0xFFFC02
    "08 F9 00 03 00 FF FC 01        " // BSET     #0x3,0xFFFC01
    "7E 05                          " // MOVEQ    #0x5,D7
    "4E 40                          " // TRAP     #0x0
    "53 79 <*,uint32be>              " // SUBQ.W   #1,0xFFE5B2
    "67 90                          " // BEQ.S    *-0x6E [0x201320]
    "08 39 00 06 <*,uint32be>        " // BTST     #0x6,0xFFFBF1
    "67 B2                          " // BEQ.S    *-0x4C [0x20134C]
    "48 E7 FF FE                    " // MOVEM.L  D0-D7/A0-A6,-(A7)
    "30 3C 00 02                    " // MOVE.W   #0x2,D0
    "7E 04                          " // MOVEQ    #0x4,D7
    "4E 43                          " // TRAP     #0x3
    "4C DF 7F FF                    " // MOVEM.L  (A7)+,D0-D7/A0-A6
    "61 00 <*,sint16be>                    " // BSR      *-0x5D0 [0x200DDA]
    "42 79 <*,uint32be>              " // CLR.W    0xFFDF30
    "42 79 <*,uint32be>              " // CLR.W    0xFFDF32
    "20 5F                          " // MOVEA.L  (A7)+,A0
    ":doDialogueWait_clas_exitPoint "
    "60 00 <*,sint16be>                    " // BRA      *-0x19A [0x201222]
    , true
    );
  // LOAD
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "doDialogueWait_load",
    "2F 08                          " // MOVE.L   A0,-(A7)
    "31 FC 00 1E <*,sint16be>              " // MOVE.W   #0x1E,0xE5B2
    "08 78 00 00 <*,sint16be>              " // BCHG     #0x0,0xE5B0
    "67 0C                          " // BEQ.S    *+0xE [0x2016D2]
    "43 F9 <*,uint32be>              " // LEA      0x200A14,A1
    "21 C9 <*,sint16be>                    " // MOVE.L   A1,0xE5B4
    "60 0A                          " // BRA.S    *+0xC [0x2016DC]
    "43 F9 <*,uint32be>              " // LEA      0x200A1C,A1
    "21 C9 <*,sint16be>                    " // MOVE.L   A1,0xE5B4
    "21 FC <*,uint32be> <*,sint16be>        " // MOVE.L   #0xFFDA8A,0xDD0A
    "11 FC 00 00 <*,sint16be>              " // MOVE.B   #0x0,0xDD33
    "30 3C 00 E0                    " // MOVE.W   #0xE0,D0
    "32 3C 00 D0                    " // MOVE.W   #0xD0,D1
    "22 78 <*,sint16be>                    " // MOVEA.L  0xE5B4,A1
    "61 00 <*,sint16be>                    " // BSR      *-0xA0C [0x200CEA]
    "20 78 <*,sint16be>                    " // MOVEA.L  0xDD0A,A0
    "42 98                          " // CLR.L    (A0)+
    "42 98                          " // CLR.L    (A0)+
    "08 F8 00 03 FC 02              " // BSET     #0x3,0xFC02
    "08 F8 00 03 FC 01              " // BSET     #0x3,0xFC01
    "7E 05                          " // MOVEQ    #0x5,D7
    "4E 40                          " // TRAP     #0x0
    "53 78 <*,sint16be>                    " // SUBQ.W   #1,0xE5B2
    "67 A0                          " // BEQ.S    *-0x5E [0x2016B8]
    "08 38 00 06 FB F1              " // BTST     #0x6,0xFBF1
    "67 BC                          " // BEQ.S    *-0x42 [0x2016DC]
    "61 00 <*,sint16be>                    " // BSR      *-0x5FA [0x201126]
    "42 78 <*,sint16be>                    " // CLR.W    0xDF30
    "42 78 <*,sint16be>                    " // CLR.W    0xDF32
    "20 5F                          " // MOVEA.L  (A7)+,A0
    // both LOAD and P*** add 1 to the src address after a wait.
    // this is to skip an assumed /n after the [clear].
    // we're not including those, so no need for this.
    ":doDialogueWait_load_exitPoint "
    "52 48                          " // ADDQ.W   #1,A0
    "60 00 FE 16                    " // BRA      *-0x1E8 [0x201548]
    , true
    );
  // P***
  // (same in every file, no need to genericize the search string)
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "doDialogueWait_map",
    "2F 08                          " // MOVE.L   A0,-(A7)
    "31 FC 00 1E E5 B2              " // MOVE.W   #0x1E,0xE5B2
    "08 78 00 00 E5 B0              " // BCHG     #0x0,0xE5B0
    "67 0C                          " // BEQ.S    *+0xE [0xFFB5F8]
    "43 F9 00 FF A5 24              " // LEA      0xFFA524,A1
    "21 C9 E5 B4                    " // MOVE.L   A1,0xE5B4
    "60 0A                          " // BRA.S    *+0xC [0xFFB602]
    "43 F9 00 FF A5 2C              " // LEA      0xFFA52C,A1
    "21 C9 E5 B4                    " // MOVE.L   A1,0xE5B4
    "21 FC 00 FF DA 8A DD 0A        " // MOVE.L   #0xFFDA8A,0xDD0A
    "11 FC 00 00 DD 33              " // MOVE.B   #0x0,0xDD33
    "61 00 F8 7E                    " // BSR      *-0x780 [0xFFAE90]
    "30 3C 00 E0                    " // MOVE.W   #0xE0,D0
    "32 3C 00 D0                    " // MOVE.W   #0xD0,D1
    "22 78 E5 B4                    " // MOVEA.L  0xE5B4,A1
    "61 00 9E 98                    " // BSR      *-0x6166 [0xFF54BA]
    "61 00 DC B8                    " // BSR      *-0x2346 [0xFF92DE]
    "42 78 E3 42                    " // CLR.W    0xE342
    "12 38 F6 03                    " // MOVE.B   0xF603,D1
    "61 00 9A 1A                    " // BSR      *-0x65E4 [0xFF504C]
    "61 00 94 E0                    " // BSR      *-0x6B1E [0xFF4B16]
    "20 78 DD 0A                    " // MOVEA.L  0xDD0A,A0
    "42 98                          " // CLR.L    (A0)+
    "42 98                          " // CLR.L    (A0)+
    "08 F8 00 03 FC 02              " // BSET     #0x3,0xFC02
    "08 F8 00 03 FC 01              " // BSET     #0x3,0xFC01
    "7E 05                          " // MOVEQ    #0x5,D7
    "4E 40                          " // TRAP     #0x0
    "53 78 E5 B2                    " // SUBQ.W   #1,0xE5B2
    "67 88                          " // BEQ.S    *-0x76 [0xFFB5DE]
    "02 38 00 60 FB F1              " // ANDI.B   #0x60,0xFBF1
    "67 A4                          " // BEQ.S    *-0x5A [0xFFB602]
    "48 E7 FF FE                    " // MOVEM.L  D0-D7/A0-A6,-(A7)
    "30 3C 00 02                    " // MOVE.W   #0x2,D0
    "7E 04                          " // MOVEQ    #0x4,D7
    "4E 43                          " // TRAP     #0x3
    "4C DF 7F FF                    " // MOVEM.L  (A7)+,D0-D7/A0-A6
    "61 00 F9 D2                    " // BSR      *-0x62C [0xFFB042]
    "42 78 DF 30                    " // CLR.W    0xDF30
    "42 78 DF 32                    " // CLR.W    0xDF32
    "20 5F                          " // MOVEA.L  (A7)+,A0
    ":doDialogueWait_map_exitPoint "
    "52 48                          " // ADDQ.W   #1,A0
    "60 00 FD DE                    " // BRA      *-0x220 [0xFFB45E]
    , true
    );
  // T***
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "doDialogueWait_talk",
    "2F 08                          " // MOVE.L   A0,-(A7)
    "33 FC 00 1E <*,uint32be>        " // MOVE.W   #0x1E,0xFFE5B2
    "08 79 00 00 <*,uint32be>        " // BCHG     #0x0,0xFFE5B0
    "67 0E                          " // BEQ.S    *+0x10 [0x2024B4]
    "43 F9 <*,uint32be>              " // LEA      0x2012B0,A1
    "23 C9 <*,uint32be>              " // MOVE.L   A1,0xFFE5B4
    "60 0C                          " // BRA.S    *+0xE [0x2024C0]
    "43 F9 <*,uint32be>              " // LEA      0x2012B8,A1
    "23 C9 <*,uint32be>              " // MOVE.L   A1,0xFFE5B4
    "23 FC <*,uint32be> <*,uint32be>  " // MOVE.L   #0xFFDA8A,0xFFDD0A
    "13 FC 00 00 <*,uint32be>        " // MOVE.B   #0x0,0xFFDD33
    "30 3C 00 94                    " // MOVE.W   #0x94,D0
    "32 3C 00 D4                    " // MOVE.W   #0xD4,D1
    "22 79 <*,uint32be>              " // MOVEA.L  0xFFE5B4,A1
    "61 00 <*,sint16be>                    " // BSR      *-0x223E [0x2002A2]
    "61 00 <*,sint16be>                    " // BSR      *-0x14DE [0x201006]
    "61 00 <*,sint16be>                    " // BSR      *-0x144A [0x20109E]
    "61 00 <*,sint16be>                    " // BSR      *-0x13AA [0x201142]
    "61 00 <*,sint16be>                    " // BSR      *-0x1316 [0x2011DA]
    "61 00 <*,sint16be>                    " // BSR      *-0x225E [0x200296]
    "08 F9 00 03 <*,uint32be>        " // BSET     #0x3,0xFFFC02
    "08 F9 00 03 <*,uint32be>        " // BSET     #0x3,0xFFFC01
    "7E 05                          " // MOVEQ    #0x5,D7
    "4E 40                          " // TRAP     #0x0
    "53 79 <*,uint32be>              " // SUBQ.W   #1,0xFFE5B2
    "67 80                          " // BEQ.S    *-0x7E [0x202494]
    "08 39 00 06 <*,uint32be>        " // BTST     #0x6,0xFFFBF1
    "67 A2                          " // BEQ.S    *-0x5C [0x2024C0]
    "48 E7 FF FE                    " // MOVEM.L  D0-D7/A0-A6,-(A7)
    "30 3C 00 02                    " // MOVE.W   #0x2,D0
    "7E 04                          " // MOVEQ    #0x4,D7
    "4E 43                          " // TRAP     #0x3
    "4C DF 7F FF                    " // MOVEM.L  (A7)+,D0-D7/A0-A6
    "61 00 <*,sint16be>                    " // BSR      *-0x5FE [0x201F30]
    "42 79 <*,uint32be>              " // CLR.W    0xFFDF30
    "42 79 <*,uint32be>              " // CLR.W    0xFFDF32
    "20 5F                          " // MOVEA.L  (A7)+,A0
    ":doDialogueWait_talk_exitPoint "
    "60 00 FE 36                    " // BRA      *-0x1C8 [0x202378]
    , true
    );
  
  //============================
  // derived values
  //============================
  
  {
    const auto& findIt = defMap.find("offsetToDoDialogueWait_base");
    if (findIt != defMap.end()) {
      outputRelativeOffsetDefine_2b(oss, defMap, definePrefix, loadAddr,
        "doDialogueWait",
        "offsetToDoDialogueWait_base",
        "offsetToDoDialogueWait_offset");
    }
  }
}

void generateDlogDelayIncludes(std::string basefile,
    std::string moduleName, std::string definePrefix,
    int loadAddr,
    std::ostream& oss) {
  TBufStream ifs;
  ifs.open(basefile.c_str());
  
  DefinitionMap defMap;
  
  // four, FOUR different routines for simply deciding how long to wait
  // between printing characters!
  
  // LOAD
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "dlogDelay_type1",
    ":doDialogueDelay "
    "48 E7 02 80                    " // MOVEM.L  D6/A0,-(A7)
    "08 38 00 06 FB F0              " // BTST     #0x6,0xFBF0
    "66 12                          " // BNE.S    *+0x14 [0x2016A6]
    "08 38 00 05 FB F0              " // BTST     #0x5,0xFBF0
    "66 0A                          " // BNE.S    *+0xC [0x2016A6]
    "7C 02                          " // MOVEQ    #0x2,D6
    ":dlogDelay_type1_waitRoutineOffset1_base "
    "61 00 <dlogDelay_type1_waitRoutineOffset1,sint16be> " // BSR      *-0x94C [0x200D52]
    "51 CE FF FA                    " // DBF      D6,*-0x4 [0x20169E]
    "7C 02                          " // MOVEQ    #0x2,D6
    "61 00 <dlogDelay_type1_waitRoutineOffset2,sint16be> " // BSR      *-0x956 [0x200D52]
    "51 CE FF FA                    " // DBF      D6,*-0x4 [0x2016A8]
    "4C DF 01 40                    " // MOVEM.L  (A7)+,D6/A0
    "4E 75                          " // RTS
    , true
    );
  
  {
    const auto& findIt = defMap.find("dlogDelay_type1_waitRoutineOffset1_base");
    if (findIt != defMap.end()) {
      outputRelativeOffsetDefine_2b(oss, defMap, definePrefix, loadAddr,
        "dlogDelay_type1_waitRoutine",
        "dlogDelay_type1_waitRoutineOffset1_base",
        "dlogDelay_type1_waitRoutineOffset1");
    }
  }
  
  // map programs
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "dlogDelay_type2",
    ":doDialogueDelay "
    "48 E7 80 80                    " // MOVEM.L  D0/A0,-(A7)
    "08 38 00 06 FB F0              " // BTST     #0x6,0xFBF0
    "66 16                          " // BNE.S    *+0x18 [0xFFB5C0]
    "70 02                          " // MOVEQ    #0x2,D0
    "08 B8 00 01 E7 66              " // BCLR     #0x1,0xE766
    "11 FC 00 00 F6 03              " // MOVE.B   #0x0,0xF603
    ":dlogDelay_type2_waitRoutineOffset1_base "
    "61 00 <dlogDelay_type2_waitRoutineOffset1,sint16be> " // BSR      *-0x6AEA [0xFF4ACE]
    "51 C8 FF EE                    " // DBF      D0,*-0x10 [0xFFB5AC]
    "70 02                          " // MOVEQ    #0x2,D0
    "08 B8 00 01 E7 66              " // BCLR     #0x1,0xE766
    "11 FC 00 00 F6 03              " // MOVE.B   #0x0,0xF603
    "61 00 <dlogDelay_type2_waitRoutineOffset2,sint16be> " // BSR      *-0x6B00 [0xFF4ACE]
    "51 C8 FF EE                    " // DBF      D0,*-0x10 [0xFFB5C2]
    "4C DF 01 01                    " // MOVEM.L  (A7)+,D0/A0
    "4E 75                          " // RTS
    , true
    );
  
  {
    const auto& findIt = defMap.find("dlogDelay_type2_waitRoutineOffset1_base");
    if (findIt != defMap.end()) {
      outputRelativeOffsetDefine_2b(oss, defMap, definePrefix, loadAddr,
        "dlogDelay_type2_waitRoutine",
        "dlogDelay_type2_waitRoutineOffset1_base",
        "dlogDelay_type2_waitRoutineOffset1");
    }
  }
  
  // talk programs
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "dlogDelay_type3",
    ":doDialogueDelay "
    "48 E7 02 80                    " // MOVEM.L  D6/A0,-(A7)
    "08 39 00 06 00 FF FB F0        " // BTST     #0x6,0xFFFBF0
    "66 20                          " // BNE.S    *+0x22 [0x20246C]
    "7C 02                          " // MOVEQ    #0x2,D6
    "4A 79 <dlogDelay_type3_205C98,uint32be> " // TST.W    0x205C98
    "67 0A                          " // BEQ.S    *+0xC [0x202460]
    // usually 0x83, but occasionally 0xC3
    "04 B9 <dlogDelay_type3_subtractionAmt,uint32be> <dlogDelay_type3_205C94,uint32be> " // SUBI.L   #0x83,0x205C94
    ":dlogDelay_type3_waitRoutineOffset1_base "
    "61 00 <dlogDelay_type3_waitRoutineOffset1,sint16be> " // BSR      *-0x14A0 [0x200FC0]
    "7E 05                          " // MOVEQ    #0x5,D7
    "4E 40                          " // TRAP     #0x0
    "51 CE FF E4                    " // DBF      D6,*-0x1A [0x20244E]
    "7C 02                          " // MOVEQ    #0x2,D6
    "4A 79 <dlogDelay_type3_205C98,uint32be> " // TST.W    0x205C98
    "67 0A                          " // BEQ.S    *+0xC [0x202480]
    "04 B9 <dlogDelay_type3_subtractionAmt,uint32be> <dlogDelay_type3_205C94,uint32be> " // SUBI.L   #0x83,0x205C94
    "61 00 <dlogDelay_type3_waitRoutineOffset2,sint16be> " // BSR      *-0x14C0 [0x200FC0]
    "7E 05                          " // MOVEQ    #0x5,D7
    "4E 40                          " // TRAP     #0x0
    "51 CE FF E4                    " // DBF      D6,*-0x1A [0x20246E]
    "4C DF 01 40                    " // MOVEM.L  (A7)+,D6/A0
    "4E 75                          " // RTS
    , true
    );
  
  {
    const auto& findIt = defMap.find("dlogDelay_type3_waitRoutineOffset1_base");
    if (findIt != defMap.end()) {
      outputRelativeOffsetDefine_2b(oss, defMap, definePrefix, loadAddr,
        "dlogDelay_type3_waitRoutine",
        "dlogDelay_type3_waitRoutineOffset1_base",
        "dlogDelay_type3_waitRoutineOffset1");
    }
  }
  
  // CLAS, ROOM
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "dlogDelay_type4",
    ":doDialogueDelay "
    "48 E7 80 80                    " // MOVEM.L  D0/A0,-(A7)
    "08 39 00 06 00 FF FB F0        " // BTST     #0x6,0xFFFBF0
    "66 06                          " // BNE.S    *+0x8 [0x2012FC]
    "70 02                          " // MOVEQ    #0x2,D0
    "7E 06                          " // MOVEQ    #0x6,D7
    "4E 40                          " // TRAP     #0x0
    "42 B9 00 FF DA 8A              " // CLR.L    0xFFDA8A
    "08 F9 00 03 00 FF FC 02        " // BSET     #0x3,0xFFFC02
    "08 F9 00 03 00 FF FC 01        " // BSET     #0x3,0xFFFC01
    "70 02                          " // MOVEQ    #0x2,D0
    "7E 06                          " // MOVEQ    #0x6,D7
    "4E 40                          " // TRAP     #0x0
    "4C DF 01 01                    " // MOVEM.L  (A7)+,D0/A0
    "4E 75                          " // RTS
    , true
    );
}

void generateStdPrint1Includes(std::string basefile,
    std::string moduleName, std::string definePrefix,
    int loadAddr,
    std::ostream& oss) {
  TBufStream ifs;
  ifs.open(basefile.c_str());
  
  DefinitionMap defMap;
  
//  std::ostringstream oss;
  
//  outputSymbolDefine(oss, defMap, definePrefix, "printingBank",
//    std::string("metabank_") + bankName);
//  outputStringDefine(oss, defMap, definePrefix, "printingBankName",
//    bankName);
  // HACK
//  outputSymbolDefine(oss, defMap, definePrefix, "printingMainBank",
//    std::string("metabank_") + moduleName + "_main");
//  outputStringDefine(oss, defMap, definePrefix, "printingMainBankName",
//    moduleName + "_main");

  // routine used in LOAD and all map programs, i.e. everything with
  // the standard game interface
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "stdPrint_type1",
    "48 E7 FF FE                    " // MOVEM.L  D0-D7/A0-A6,-(A7)
    "30 38 DF 30                    " // MOVE.W   0xDF30,D0
    "32 38 DF 32                    " // MOVE.W   0xDF32,D1
    "34 00                          " // MOVE.W   D0,D2
    "36 01                          " // MOVE.W   D1,D3
    "E2 4A                          " // LSR.W    #1,D2
    "E2 4B                          " // LSR.W    #1,D3
    "78 00                          " // MOVEQ    #0x0,D4
    "08 00 00 00                    " // BTST     #0x0,D0
    "67 02                          " // BEQ.S    *+0x4 [0x2011B8]
    "78 04                          " // MOVEQ    #0x4,D4
    "08 01 00 00                    " // BTST     #0x0,D1
    "67 04                          " // BEQ.S    *+0x6 [0x2011C2]
    "00 44 00 08                    " // ORI.W    #0x8,D4
    "C6 FC 00 12                    " // MULU.W   #0x12,D3
    "D4 43                          " // ADD.W    D3,D2
    "D4 78 <fontVramOffset,sint16be> " // ADD.W    0xDF2C,D2
    "EB 4A                          " // LSL.W    #5,D2
    "3F 02                          " // MOVE.W   D2,-(A7)
    "45 F9 <fontPatternCompositeBuf,uint32be> " // LEA      0x2019AC,A2
    "D4 C2                          " // ADDA.W   D2,A2
    "21 CA DD 2E                    " // MOVE.L   A2,0xDD2E
    "CE FC 00 12                    " // MULU.W   #0x12,D7
    "41 F9 <origFontLoadAddr,uint32be> " // LEA      0x20F9AC,A0
    "D1 C7                          " // ADDA.L   D7,A0
    "7E F0                          " // MOVEQ    #-0x10,D7
    "26 7B 40 34                    " // MOVEA.L  (0x34,PC,D4.W),A3
    "4E 93                          " // JSR      (A3)
    "30 1F                          " // MOVE.W   (A7)+,D0
    "06 40 60 00                    " // ADDI.W   #0x6000,D0
    "7E 02                          " // MOVEQ    #0x2,D7
    "4E 40                          " // TRAP     #0x0
    "20 78 DD 2E                    " // MOVEA.L  0xDD2E,A0
    "7E 0F                          " // MOVEQ    #0xF,D7
    "2C 98                          " // MOVE.L   (A0)+,(A6)
    "51 CF FF FC                    " // DBF      D7,*-0x2 [0x201200]
    "D0 FC 02 00                    " // ADDA.W   #0x200,A0
    "06 40 02 40                    " // ADDI.W   #0x240,D0
    "7E 02                          " // MOVEQ    #0x2,D7
    "4E 40                          " // TRAP     #0x0
    "7E 0F                          " // MOVEQ    #0xF,D7
    "2C 98                          " // MOVE.L   (A0)+,(A6)
    "51 CF FF FC                    " // DBF      D7,*-0x2 [0x201214]
    "4C DF 7F FF                    " // MOVEM.L  (A7)+,D0-D7/A0-A6
    "4E 75                          " // RTS
    "<stdPrint_type1_handler0,uint32be> "
    "<stdPrint_type1_handler1,uint32be> "
    "<stdPrint_type1_handler2,uint32be> "
    "<stdPrint_type1_handler3,uint32be> "
    );
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "fontInitSnippet",
    "42 78 E5 B8                    " // CLR.W    0xE5B8
    "41 F9 <fontBlockSrcAddr,uint32be> " // LEA      0x34C8C,A0
    "43 F9 00 22 80 00              " // LEA      0x228000,A1
    "30 3C E8 50                    " // MOVE.W   #0xE850,D0
    "61 00 * *                    " // BSR      *+0x448 [copyPramToLocal? [0xFF44E8]]
    , true
    );
  
  generateDlogDelayIncludes(basefile,
    moduleName, definePrefix,
    loadAddr,
    oss);
  generateFontIncludes(basefile,
    moduleName, definePrefix,
    loadAddr,
    oss);
  
  //===================================
  // done: output generated file
  //===================================
  
//  TBufStream ofs;
//  ofs.writeString(oss.str());
//  std::string outFileName = outPrefix + "printing.inc";
//  TFileManip::createDirectoryForFile(outFileName);
//  ofs.save(outFileName.c_str());
}

void generateStdPrint2Includes(std::string basefile,
    std::string moduleName, std::string definePrefix,
    int loadAddr,
    std::ostream& oss) {
  TBufStream ifs;
  ifs.open(basefile.c_str());
  
  DefinitionMap defMap;
  
  // variation of type1 with different addressing modes, constants.
  // used in talk files and CLAS, ROOM
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "stdPrint_type2",
    "48 E7 FF FE                    " // MOVEM.L  D0-D7/A0-A6,-(A7)
    "30 39 <stdPrint_type2_x,uint32be> " // MOVE.W   0xFFDF30,D0
    "32 39 <stdPrint_type2_y,uint32be> " // MOVE.W   0xFFDF32,D1
    "34 00                          " // MOVE.W   D0,D2
    "36 01                          " // MOVE.W   D1,D3
    "E2 4A                          " // LSR.W    #1,D2
    "E2 4B                          " // LSR.W    #1,D3
    "78 00                          " // MOVEQ    #0x0,D4
    "08 00 00 00                    " // BTST     #0x0,D0
    "67 02                          " // BEQ.S    *+0x4 [0x200E7E]
    "78 04                          " // MOVEQ    #0x4,D4
    "08 01 00 00                    " // BTST     #0x0,D1
    "67 04                          " // BEQ.S    *+0x6 [0x200E88]
    "00 44 00 08                    " // ORI.W    #0x8,D4
    "C6 FC 00 12                    " // MULU.W   #0x12,D3
    "D4 43                          " // ADD.W    D3,D2
    "D4 79 <fontVramOffset,uint32be> " // ADD.W    0xFFDF2C,D2
    "EB 4A                          " // LSL.W    #5,D2
    "3F 02                          " // MOVE.W   D2,-(A7)
    "45 F9 <fontPatternCompositeBuf,uint32be> " // LEA      0x220DF2,A2
    "D4 C2                          " // ADDA.W   D2,A2
    "23 CA <stdPrint_type2_FFDD2E,uint32be> " // MOVE.L   A2,0xFFDD2E
    "CE FC 00 12                    " // MULU.W   #0x12,D7
    "41 F9 <origFontLoadAddr,uint32be> " // LEA      0x20A5A2,A0
    "D1 C7                          " // ADDA.L   D7,A0
    "7E F0                          " // MOVEQ    #-0x10,D7
    "26 7B 40 36                    " // MOVEA.L  (0x36,PC,D4.W),A3
    "4E 93                          " // JSR      (A3)
    "30 1F                          " // MOVE.W   (A7)+,D0
    // this constant differs from type1
    "06 40 A0 00                    " // ADDI.W   #0xA000,D0
    "7E 02                          " // MOVEQ    #0x2,D7
    "4E 40                          " // TRAP     #0x0
    "20 79 <stdPrint_type2_FFDD2E,uint32be> " // MOVEA.L  0xFFDD2E,A0
    "7E 0F                          " // MOVEQ    #0xF,D7
    "2C 98                          " // MOVE.L   (A0)+,(A6)
    "51 CF FF FC                    " // DBF      D7,*-0x2 [0x200ECC]
    "D0 FC 02 00                    " // ADDA.W   #0x200,A0
    "06 40 02 40                    " // ADDI.W   #0x240,D0
    "7E 02                          " // MOVEQ    #0x2,D7
    "4E 40                          " // TRAP     #0x0
    "7E 0F                          " // MOVEQ    #0xF,D7
    "2C 98                          " // MOVE.L   (A0)+,(A6)
    "51 CF FF FC                    " // DBF      D7,*-0x2 [0x200EE0]
    "4C DF 7F FF                    " // MOVEM.L  (A7)+,D0-D7/A0-A6
    "4E 75                          " // RTS
    "<stdPrint_type2_handler0,uint32be> "
    "<stdPrint_type2_handler1,uint32be> "
    "<stdPrint_type2_handler2,uint32be> "
    "<stdPrint_type2_handler3,uint32be> "
    );
  
  generateDlogDelayIncludes(basefile,
    moduleName, definePrefix,
    loadAddr,
    oss);
  generateFontIncludes(basefile,
    moduleName, definePrefix,
    loadAddr,
    oss);
}

void generateStdPrint3Includes(std::string basefile,
    std::string moduleName, std::string definePrefix,
    int loadAddr,
    std::ostream& oss) {
  TBufStream ifs;
  ifs.open(basefile.c_str());
  
  DefinitionMap defMap;
  
  // for battles (SMP*).
  // omits a bunch of code compared to other versions.
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "stdPrint_type3_alt1",
    "48 E7 FF FE                    " // MOVEM.L  D0-D7/A0-A6,-(A7)
    "30 39 <stdPrint_type3_x,uint32be> " // MOVE.W   0x208D18,D0
    "32 39 <stdPrint_type3_y,uint32be> " // MOVE.W   0x208D1A,D1
    "34 00                          " // MOVE.W   D0,D2
    "36 01                          " // MOVE.W   D1,D3
    "E2 4A                          " // LSR.W    #1,D2
    "E2 4B                          " // LSR.W    #1,D3
    "78 00                          " // MOVEQ    #0x0,D4
    "08 00 00 00                    " // BTST     #0x0,D0
    "67 02                          " // BEQ.S    *+0x4 [0x205E5A]
    "78 04                          " // MOVEQ    #0x4,D4
    "08 01 00 00                    " // BTST     #0x0,D1
    "67 04                          " // BEQ.S    *+0x6 [0x205E64]
    "00 44 00 08                    " // ORI.W    #0x8,D4
    // the three variations of this differ only by this one constant
    "C6 FC 00 06                    " // MULU.W   #0x06,D3
    "D4 43                          " // ADD.W    D3,D2
    "D4 79 <fontVramOffset,uint32be> " // ADD.W    0x208D14,D2
    "EB 4A                          " // LSL.W    #5,D2
    "45 F9 <fontPatternCompositeBuf,uint32be> " // LEA      0x208D1E,A2
    "D4 C2                          " // ADDA.W   D2,A2
    "CE FC 00 12                    " // MULU.W   #0x12,D7
    "41 F9 <origFontLoadAddr,uint32be> " // LEA      0x20BBB6,A0
    "D1 C7                          " // ADDA.L   D7,A0
    "7E F0                          " // MOVEQ    #-0x10,D7
    "26 7B 40 0A                    " // MOVEA.L  (0xA,PC,D4.W),A3
    "4E 93                          " // JSR      (A3)
    "4C DF 7F FF                    " // MOVEM.L  (A7)+,D0-D7/A0-A6
    "4E 75                          " // RTS
    "<stdPrint_type3_alt1_handler0,uint32be> "
    "<stdPrint_type3_alt1_handler1,uint32be> "
    "<stdPrint_type3_alt1_handler2,uint32be> "
    "<stdPrint_type3_alt1_handler3,uint32be> "
    );
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "stdPrint_type3_alt2",
    "48 E7 FF FE                    " // MOVEM.L  D0-D7/A0-A6,-(A7)
    "30 39 <*,uint32be> " // MOVE.W   0x208D18,D0
    "32 39 <*,uint32be> " // MOVE.W   0x208D1A,D1
    "34 00                          " // MOVE.W   D0,D2
    "36 01                          " // MOVE.W   D1,D3
    "E2 4A                          " // LSR.W    #1,D2
    "E2 4B                          " // LSR.W    #1,D3
    "78 00                          " // MOVEQ    #0x0,D4
    "08 00 00 00                    " // BTST     #0x0,D0
    "67 02                          " // BEQ.S    *+0x4 [0x205E5A]
    "78 04                          " // MOVEQ    #0x4,D4
    "08 01 00 00                    " // BTST     #0x0,D1
    "67 04                          " // BEQ.S    *+0x6 [0x205E64]
    "00 44 00 08                    " // ORI.W    #0x8,D4
    // the three variations of this differ only by this one constant
    "C6 FC 00 08                    " // MULU.W   #0x08,D3
    "D4 43                          " // ADD.W    D3,D2
    "D4 79 <*,uint32be> " // ADD.W    0x208D14,D2
    "EB 4A                          " // LSL.W    #5,D2
    "45 F9 *  *  *  *               " // LEA      0x208D1E,A2
    "D4 C2                          " // ADDA.W   D2,A2
    "CE FC 00 12                    " // MULU.W   #0x12,D7
    "41 F9 <*,uint32be> " // LEA      0x20BBB6,A0
    "D1 C7                          " // ADDA.L   D7,A0
    "7E F0                          " // MOVEQ    #-0x10,D7
    "26 7B 40 0A                    " // MOVEA.L  (0xA,PC,D4.W),A3
    "4E 93                          " // JSR      (A3)
    "4C DF 7F FF                    " // MOVEM.L  (A7)+,D0-D7/A0-A6
    "4E 75                          " // RTS
    "<stdPrint_type3_alt2_handler0,uint32be> "
    "<stdPrint_type3_alt2_handler1,uint32be> "
    "<stdPrint_type3_alt2_handler2,uint32be> "
    "<stdPrint_type3_alt2_handler3,uint32be> "
    );
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "stdPrint_type3_alt3",
    "48 E7 FF FE                    " // MOVEM.L  D0-D7/A0-A6,-(A7)
    "30 39 <*,uint32be> " // MOVE.W   0x208D18,D0
    "32 39 <*,uint32be> " // MOVE.W   0x208D1A,D1
    "34 00                          " // MOVE.W   D0,D2
    "36 01                          " // MOVE.W   D1,D3
    "E2 4A                          " // LSR.W    #1,D2
    "E2 4B                          " // LSR.W    #1,D3
    "78 00                          " // MOVEQ    #0x0,D4
    "08 00 00 00                    " // BTST     #0x0,D0
    "67 02                          " // BEQ.S    *+0x4 [0x205E5A]
    "78 04                          " // MOVEQ    #0x4,D4
    "08 01 00 00                    " // BTST     #0x0,D1
    "67 04                          " // BEQ.S    *+0x6 [0x205E64]
    "00 44 00 08                    " // ORI.W    #0x8,D4
    // the three variations of this differ only by this one constant
    "C6 FC 00 12                    " // MULU.W   #0x12,D3
    "D4 43                          " // ADD.W    D3,D2
    "D4 79 <*,uint32be> " // ADD.W    0x208D14,D2
    "EB 4A                          " // LSL.W    #5,D2
    "45 F9 *  *  *  *               " // LEA      0x208D1E,A2
    "D4 C2                          " // ADDA.W   D2,A2
    "CE FC 00 12                    " // MULU.W   #0x12,D7
    "41 F9 <*,uint32be> " // LEA      0x20BBB6,A0
    "D1 C7                          " // ADDA.L   D7,A0
    "7E F0                          " // MOVEQ    #-0x10,D7
    "26 7B 40 0A                    " // MOVEA.L  (0xA,PC,D4.W),A3
    "4E 93                          " // JSR      (A3)
    "4C DF 7F FF                    " // MOVEM.L  (A7)+,D0-D7/A0-A6
    "4E 75                          " // RTS
    "<stdPrint_type3_alt3_handler0,uint32be> "
    "<stdPrint_type3_alt3_handler1,uint32be> "
    "<stdPrint_type3_alt3_handler2,uint32be> "
    "<stdPrint_type3_alt3_handler3,uint32be> "
    );
  
  generateDlogDelayIncludes(basefile,
    moduleName, definePrefix,
    loadAddr,
    oss);
  generateFontIncludes(basefile,
    moduleName, definePrefix,
    loadAddr,
    oss);
}

void generateAltPrintIncludes(std::string basefile,
    std::string moduleName, std::string definePrefix,
    int loadAddr,
    std::ostream& oss) {
  TBufStream ifs;
  ifs.open(basefile.c_str());
  
  DefinitionMap defMap;
  
  // for printing text to right-side window of talk mode.
  // basically a copy-paste of type2 with constants changed and
  // some instructions added.
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "altPrint",
    "48 E7 FF FE                    " // MOVEM.L  D0-D7/A0-A6,-(A7)
    "30 39 <altPrint_x,uint32be>    " // MOVE.W   0xFFDF30,D0
    "32 39 <altPrint_y,uint32be>    " // MOVE.W   0xFFDF32,D1
    "34 00                          " // MOVE.W   D0,D2
    "36 01                          " // MOVE.W   D1,D3
    "E2 4A                          " // LSR.W    #1,D2
    "E2 4B                          " // LSR.W    #1,D3
    "78 00                          " // MOVEQ    #0x0,D4
    "08 00 00 00                    " // BTST     #0x0,D0
    "67 02                          " // BEQ.S    *+0x4 [0x202788]
    "78 04                          " // MOVEQ    #0x4,D4
    "08 01 00 00                    " // BTST     #0x0,D1
    "67 04                          " // BEQ.S    *+0x6 [0x202792]
    "00 44 00 08                    " // ORI.W    #0x8,D4
    "C6 FC 00 0E                    " // MULU.W   #0xE,D3
    "D4 43                          " // ADD.W    D3,D2
    "D4 79 <altPrint_FFDF2C,uint32be> " // ADD.W    0xFFDF2C,D2
    "EB 4A                          " // LSL.W    #5,D2
    "3F 02                          " // MOVE.W   D2,-(A7)
    "45 F9 <altPrint_fontPatternCompositeBuf,uint32be> " // LEA      0x21AD6E,A2
    "D4 FC 12 00                    " // ADDA.W   #0x1200,A2
    "D4 C2                          " // ADDA.W   D2,A2
    "23 CA <altPrint_FFDD2E,uint32be> " // MOVE.L   A2,0xFFDD2E
    "CE FC 00 12                    " // MULU.W   #0x12,D7
    "41 F9 <altPrint_origFontLoadAddr,uint32be> " // LEA      0x20C51E,A0
    "D1 C7                          " // ADDA.L   D7,A0
    "7E F0                          " // MOVEQ    #-0x10,D7
    "26 7B 40 36                    " // MOVEA.L  (0x36,PC,D4.W),A3
    "4E 93                          " // JSR      (A3)
    "30 1F                          " // MOVE.W   (A7)+,D0
    "06 40 B2 00                    " // ADDI.W   #0xB200,D0
    "7E 02                          " // MOVEQ    #0x2,D7
    "4E 40                          " // TRAP     #0x0
    "20 79 <altPrint_FFDD2E,uint32be> " // MOVEA.L  0xFFDD2E,A0
    "7E 0F                          " // MOVEQ    #0xF,D7
    "2C 98                          " // MOVE.L   (A0)+,(A6)
    "51 CF FF FC                    " // DBF      D7,*-0x2 [0x2027DA]
    "D0 FC 01 80                    " // ADDA.W   #0x180,A0
    "06 40 01 C0                    " // ADDI.W   #0x1C0,D0
    "7E 02                          " // MOVEQ    #0x2,D7
    "4E 40                          " // TRAP     #0x0
    "7E 0F                          " // MOVEQ    #0xF,D7
    "2C 98                          " // MOVE.L   (A0)+,(A6)
    "51 CF FF FC                    " // DBF      D7,*-0x2 [0x2027EE]
    "4C DF 7F FF                    " // MOVEM.L  (A7)+,D0-D7/A0-A6
    "4E 75                          " // RTS
    "<altPrint_handler0,uint32be> "
    "<altPrint_handler1,uint32be> "
    "<altPrint_handler2,uint32be> "
    "<altPrint_handler3,uint32be> "
    );
}

void generateTalkIncludes(std::string basefile,
    std::string moduleName, std::string definePrefix,
    int loadAddr,
    std::ostream& oss) {
  TBufStream ifs;
  ifs.open(basefile.c_str());
  
  DefinitionMap defMap;
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "updatePcmPlaybackPos",
    "20 39 <pcmPlaybackPos,uint32be> " // MOVE.L   0x205C94,D0
    "04 80 <pcmSampleRateConst,uint32be> " // SUBI.L   #0x83,D0
    "6B 0A                          " // BMI.S    *+0xC [0x200AFC]
    ":updatePcmPlaybackPos_injectionPoint "
    "23 C0 <pcmPlaybackPos,uint32be> " // MOVE.L   D0,0x205C94
    "70 01                          " // MOVEQ    #0x1,D0
    "4E 75                          " // RTS
    ":updatePcmPlaybackPos_returnPoint_stop "
    "72 00                          " // MOVEQ    #0x0,D1
    "7E 02                          " // MOVEQ    #0x2,D7
    "4E 41                          " // TRAP     #0x1
    "42 B9 <pcmPlaybackPos,uint32be> " // CLR.L    0x205C94
    "42 79 <updatePcmPlaybackPos_205C98,uint32be> " // CLR.W    0x205C98
    "70 00                          " // MOVEQ    #0x0,D0
    "4E 75                          " // RTS
    );
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "pcmClipEndWaitLoop",
    "61 00 0A 7A                    " // BSR      *+0xA7C [0x20127E]
    "02 39 00 FD <pcmClipEndWaitLoop_205CD2,uint32be> " // ANDI.B   #0xFD,0x205CD2
    "61 00 07 B0                    " // BSR      *+0x7B2 [0x200FC0]
    "7E 05                          " // MOVEQ    #0x5,D7
    "4E 40                          " // TRAP     #0x0
    ":pcmClipEndWaitLoop_injectionPoint "
    "08 39 00 06 00 FF FB F1        " // BTST     #0x6,0xFFFBF1
    "67 E2                          " // BEQ.S    *-0x1C [0x200802]
    ":pcmClipEndWaitLoop_endPoint "
    );
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "loadInterfaceGrp",
    "41 F9 <loadInterfaceGrp_srcAddr,uint32be> " // LEA      0x205CD4,A0
    "2A BC 40 20 00 03              " // MOVE.L   #0x40200003,(A5)
    "30 3C 03 F7                    " // MOVE.W   #0x3F7,D0
    "2C 98                          " // MOVE.L   (A0)+,(A6)
    "51 C8 FF FC                    " // DBF      D0,*-0x2 [0x201F28]
    "4E 75                          " // RTS
    );
}

void generateCutsceneIncludes(std::string basefile,
    std::string moduleName, std::string definePrefix,
    int loadAddr,
    std::ostream& oss) {
  TBufStream ifs;
  ifs.open(basefile.c_str());
  
  DefinitionMap defMap;
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "finishSpriteTable_type1",
    "20 79 <currentSpriteTableAddr,uint32be> " // MOVEA.L  currentSpriteTableAddr [0x22D6FE],A0
    "42 90                          " // CLR.L    (A0)
    "08 F9 00 03 00 FF FC 02        " // BSET     #0x3,0xFFFC02
    "4E 75                          " // RTS
//    );
//  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
//    "resetSpriteTable",
    ":resetSpriteTable_type1 "
    "23 FC <spriteTableBaseAddr,uint32be> <currentSpriteTableAddr,uint32be> " // MOVE.L   #0x22D4FE,currentSpriteTableAddr [0x22D6FE]
    "42 39 <currentSpriteTableIndex,uint32be> " // CLR.B    currentSpriteTableIndex [0x22D734]
    "4E 75                          " // RTS
    , true
    );
  
  // they couldn't even manage to use the same set of low-level sprite table
  // routines across different cutscenes? seriously?
  // this alternate version (which effectively does the same thing except with
  // more optimized addressing modes and a wasteful full clear of the sprite
  // table memory) is used in V002.
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "resetSpriteTable_type2",
    "41 FA <resetSpriteTable_type2_tableOffset,sint16be> " // LEA      (-0x34EC,PC) [0x202754],A0
    "7E 7F                          " // MOVEQ    #0x7F,D7
    "70 00                          " // MOVEQ    #0x0,D0
    "20 FC 00 00 00 00              " // MOVE.L   #0x0,(A0)+
    "51 CF FF F8                    " // DBF      D7,*-0x6 [0x205C46]
    "23 FC <spriteTableBaseAddr,uint32be> <currentSpriteTableAddr,uint32be> " // MOVE.L   #0x202754,0x202954
    "42 39 <currentSpriteTableIndex,uint32be> " // CLR.B    0x204978
    "4E 75                          " // RTS
    ":finishSpriteTable_type2 "
    "20 7A <finishSpriteTable_type2_currentSpriteTableAddr_offset,uint16be> " // MOVEA.L  (-0x3310,PC) [0x202954],A0
    "42 90                          " // CLR.L    (A0)
    "08 F8 00 03 FC 02              " // BSET     #0x3,0xFC02
    "4E 75                          " // RTS
    , true
    );
  
  // and a THIRD variant for V007!
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "resetSpriteTable_type3",
    "45 F9 <spriteTableBaseAddr,uint32be> " // LEA      0x203D3C,A2
    "23 CA <currentSpriteTableAddr,uint32be> " // MOVE.L   A2,0x203F3C
    "13 FC 00 00 <currentSpriteTableIndex,uint32be> " // MOVE.B   #0x0,0x203F40
    "4E 75                          " // RTS
    ":finishSpriteTable_type3 "
    "20 79 <currentSpriteTableAddr,uint32be> " // MOVEA.L  0x203F3C,A0
    "42 98                          " // CLR.L    (A0)+
    "42 98                          " // CLR.L    (A0)+
    "08 F9 00 03 00 FF FC 02        " // BSET     #0x3,0xFFFC02
    "4E 75                          " // RTS
    , true
    );
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "sceneCdAudioStartSnippet",
    "32 3C <cdAudioTrackNum,uint16be> " // MOVE.W   #0x17,D1
    "34 3C <cdAudioPlaybackMode,uint16be> " // MOVE.W   #0x1,D2
    "7E 0C                          " // MOVEQ    #0xC,D7
    "4E 40                          " // TRAP     #0x0
    ":sceneCdAudioStartSnippet_retPoint "
    // not unique because the DEE2 and DEE3 subprograms for V002 don't
    // start any cd audio
    , true
    );
  
  outputNonUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "sceneResetRoutines",
    "41 FA 00 D0                    " // LEA      (0xD0,PC) [0x208950],A0
    "43 F9 00 FF FB B4              " // LEA      0xFFFBB4,A1
    "30 18                          " // MOVE.W   (A0)+,D0
    "32 C0                          " // MOVE.W   D0,(A1)+
    "52 40                          " // ADDQ.W   #1,D0
    "66 F8                          " // BNE.S    *-0x6 [0x208888]
    );
  
  // V002/DEE2/DEE3 are, as always, "special" (probably outsourced or something)
  // and use their own alternate routines for accomplishing the same things.
  // except actually DEE2 doesn't seem to have this? 0xFFFFFBB4 isn't
  // referenced at all.
  
  outputNonUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "sceneResetRoutines_special",
    "7E 04                          " // MOVEQ    #0x4,D7
    "4E 40                          " // TRAP     #0x0
    "41 FA 01 0C                    " // LEA      (0x10C,PC) [0x204F42],A0
    "43 F9 00 FF FB B4              " // LEA      0xFFFBB4,A1
    "30 18                          " // MOVE.W   (A0)+,D0
    "32 C0                          " // MOVE.W   D0,(A1)+
    "52 40                          " // ADDQ.W   #1,D0
    "66 F8                          " // BNE.S    *-0x6 [0x204E3E]
    , true
    );
  
/*    outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "sceneResetRoutines",
    "41 FA 00 D0                    " // LEA      (0xD0,PC) [0x208950],A0
    "43 F9 00 FF FB B4              " // LEA      0xFFFBB4,A1
    "30 18                          " // MOVE.W   (A0)+,D0
    "32 C0                          " // MOVE.W   D0,(A1)+
    "52 40                          " // ADDQ.W   #1,D0
    "66 F8                          " // BNE.S    *-0x6 [0x208888]
    "23 FC <*,uint32be> 00 FF FB 80  " // MOVE.L   #0x22792A,0xFFFB80
    "23 FC <*,uint32be> 00 FF FB 84  " // MOVE.L   #0x22992A,0xFFFB84
    "23 FC <*,uint32be> 00 FF FB 88  " // MOVE.L   #0x22B92A,0xFFFB88
    "23 FC <*,uint32be> 00 FF FB 8C  " // MOVE.L   #0x22D4FE,0xFFFB8C
    "23 FC <*,uint32be> 00 FF FB 90  " // MOVE.L   #0x22D0AA,0xFFFB90
    "23 FC <*,uint32be> 00 FF FB 94  " // MOVE.L   #0x22D4AE,0xFFFB94
    "23 FC <*,uint32be> 00 FF FB 98  " // MOVE.L   #0xFFD000,0xFFFB98
    "33 FC 08 00 00 FF FB 9C        " // MOVE.W   #0x800,0xFFFB9C
    "33 FC 08 00 00 FF FB 9E        " // MOVE.W   #0x800,0xFFFB9E
    "33 FC 02 80 00 FF FB A0        " // MOVE.W   #0x280,0xFFFBA0
    "33 FC 01 40 00 FF FB A2        " // MOVE.W   #0x140,0xFFFBA2
    "33 FC 00 02 00 FF FB A4        " // MOVE.W   #0x2,0xFFFBA4
    "33 FC 00 02 00 FF FB A6        " // MOVE.W   #0x2,0xFFFBA6
    "33 FC 00 40 00 FF FB A8        " // MOVE.W   #0x40,0xFFFBA8
    "33 FC C0 00 00 FF FB AA        " // MOVE.W   #0xC000,0xFFFBAA
    "33 FC E0 00 00 FF FB AC        " // MOVE.W   #0xE000,0xFFFBAC
    "33 FC B0 00 00 FF FB AE        " // MOVE.W   #0xB000,0xFFFBAE
    "33 FC B8 00 00 FF FB B0        " // MOVE.W   #0xB800,0xFFFBB0
    "33 FC BC 00 00 FF FB B2        " // MOVE.W   #0xBC00,0xFFFBB2
    "42 79 00 FF FB EC              " // CLR.W    0xFFFBEC
    "42 79 00 FF FB EE              " // CLR.W    0xFFFBEE
    "08 F9 00 00 00 FF FC 03        " // BSET     #0x0,0xFFFC03
    "7E 05                          " // MOVEQ    #0x5,D7
    "4E 40                          " // TRAP     #0x0
    "4E 75                          " // RTS
    "80 04                          " // OR.B     D4,D0
    "81 24                          " // OR.B     D0,-(A4)
    "82 30 83 2C                    " // OR.B     (0x2C,A0,D0.W),D1
    "84 07                          " // OR.B     D7,D2
    "85 5C                          " // OR.W     D2,(A4)+
    "86 00                          " // OR.B     D0,D3
    "87 00                          " // SBCD.B   D0,D3
    "88 00                          " // OR.B     D0,D4
    "89 00                          " // SBCD.B   D0,D4
    "8A 00                          " // OR.B     D0,D5
    "8B 00                          " // SBCD.B   D0,D5
    "8C 00                          " // OR.B     D0,D6
    "8D 2F 8E 00                    " // OR.B     D6,(-0x7200,A7)
    "8F 02                          " // SBCD.B   D2,D7
    "90 10                          " // SUB.B    (A0),D0
    "91 00                          " // SUBX.B   D0,D0
    "92 00                          " // SUB.B    D0,D1
    "FF FF                          " // UNRECOGNIZED
    );*/
  
/*  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "doFadeOut",
    "43 F9 00 FF D0 80              " // LEA      0xFFD080,A1
    "30 3C 00 3F                    " // MOVE.W   #0x3F,D0
    "42 59                          " // CLR.W    (A1)+
    "51 C8 FF FC                    " // DBF      D0,*-0x2 [0x2003A0]
    "3F 3C 00 08                    " // MOVE.W   #0x8,-(A7)
    "4E B9 <*,uint32be>             " // JSR      0x208EE8
    "08 F9 00 04 00 FF FC 02        " // BSET     #0x4,0xFFFC02
    "08 F9 00 03 00 FF FC 01        " // BSET     #0x3,0xFFFC01
    "7E 05                          " // MOVEQ    #0x5,D7
    "4E 40                          " // TRAP     #0x0
    "3F 3C 00 01                    " // MOVE.W   #0x1,-(A7)
    "4E B9 <doFadeOut_waitFrame,uint32be> " // JSR      waitFrameWithCancelOption [0x20033A]
    "53 57                          " // SUBQ.W   #1,(A7)
    "66 F6                          " // BNE.S    *-0x8 [0x2003C8]
    "54 4F                          " // ADDQ.W   #2,A7
    "53 57                          " // SUBQ.W   #1,(A7)
    "66 D2                          " // BNE.S    *-0x2C [0x2003AA]
    "54 4F                          " // ADDQ.W   #2,A7
    "4E 75                          " // RTS
    );*/

}

void generateMapProgIncludes(std::string basefile,
    std::string moduleName, std::string definePrefix,
    int loadAddr,
    std::ostream& oss) {
  TBufStream ifs;
  ifs.open(basefile.c_str());
  
  DefinitionMap defMap;
  
/*  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "moveLipUpSnippet",
    ":moveLipUpSnippet_valFuncBase "
    ":moveLipUpSnippet_injectionPoint "
    "61 00 <moveLipUpSnippet_moveUpValidationFunc_offset,sint16be> " // BSR      *+0x2A7C [0xFF7668]
    "66 0C                          " // BNE.S    *+0xE [0xFF4BFE]
    "30 38 E7 74                    " // MOVE.W   0xE774,D0
    "90 78 E4 5C                    " // SUB.W    0xE45C,D0
    "31 C0 E7 74                    " // MOVE.W   D0,0xE774
    "4E 75                          " // RTS
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "moveLipDownSnippet",
    ":moveLipDownSnippet_valFuncBase "
    ":moveLipDownSnippet_injectionPoint "
    "61 00 <moveLipDownSnippet_moveDownValidationFunc_offset,sint16be> " // BSR      *+0x2B04 [0xFF7730]
    "66 12                          " // BNE.S    *+0x14 [0xFF4C44]
    "30 38 E7 74                    " // MOVE.W   0xE774,D0
    "0C 40 00 90                    " // CMPI.W   #0x90,D0
    "6C 08                          " // BGE.S    *+0xA [0xFF4C44]
    "D0 78 E4 5C                    " // ADD.W    0xE45C,D0
    "31 C0 E7 74                    " // MOVE.W   D0,0xE774
    "4E 75                          " // RTS
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "moveLipLeftSnippet",
    ":moveLipLeftSnippet_valFuncBase "
    ":moveLipLeftSnippet_injectionPoint "
    "61 00 <moveLipLeftSnippet_moveLeftValidationFunc_offset,sint16be> " // BSR      *+0x292E [0xFF759C]
    "66 0C                          " // BNE.S    *+0xE [0xFF4C80]
    "30 38 E7 6A                    " // MOVE.W   0xE76A,D0
    "90 78 E4 5C                    " // SUB.W    0xE45C,D0
    "31 C0 E7 6A                    " // MOVE.W   D0,0xE76A
    "4E 75                          " // RTS
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "moveLipRightSnippet",
    ":moveLipRightSnippet_valFuncBase "
    ":moveLipRightSnippet_injectionPoint "
    "61 00 <moveLipRightSnippet_moveRightValidationFunc_offset,sint16be> " // BSR      *+0x281E [0xFF74CA]
    "66 0C                          " // BNE.S    *+0xE [0xFF4CBE]
    "30 38 E7 6A                    " // MOVE.W   0xE76A,D0
    "D0 78 E4 5C                    " // ADD.W    0xE45C,D0
    "31 C0 E7 6A                    " // MOVE.W   D0,0xE76A
    "4E 75                          " // RTS
    );
  
  outputRelativeOffsetDefine_2b(oss, defMap, definePrefix, loadAddr,
    "moveUpValidationFunc",
    "moveLipUpSnippet_valFuncBase",
    "moveLipUpSnippet_moveUpValidationFunc_offset");
  outputRelativeOffsetDefine_2b(oss, defMap, definePrefix, loadAddr,
    "moveDownValidationFunc",
    "moveLipDownSnippet_valFuncBase",
    "moveLipDownSnippet_moveDownValidationFunc_offset");
  outputRelativeOffsetDefine_2b(oss, defMap, definePrefix, loadAddr,
    "moveLeftValidationFunc",
    "moveLipLeftSnippet_valFuncBase",
    "moveLipLeftSnippet_moveLeftValidationFunc_offset");
  outputRelativeOffsetDefine_2b(oss, defMap, definePrefix, loadAddr,
    "moveRightValidationFunc",
    "moveLipRightSnippet_valFuncBase",
    "moveLipRightSnippet_moveRightValidationFunc_offset");*/
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "moveLipUpSnippet",
    ":moveLipUpSnippet_valFuncBase "
    ":moveLipUpSnippet_injectionPoint "
    "61 00 <moveLipUpSnippet_moveUpValidationFunc_offset,sint16be> " // BSR      *+0x108 [0xFF4CC8]
    ":moveLipUpSnippet_branch1_base "
    "67 00 <moveLipUpSnippet_branch1_offset,sint16be> " // BEQ      *+0xFC [0xFF4CC0]
    ":moveLipUpSnippet_callPoint "
    "6B 00 00 FC                    " // BMI      *+0xFE [0xFF4CC6]
    "4A 38 F5 6D                    " // TST.B    0xF56D
    "66 08                          " // BNE.S    *+0xA [0xFF4BDA]
    "61 00 *  *                     " // BSR      *+0x352A [0xFF80FC]
    "67 00 00 E8                    " // BEQ      *+0xEA [0xFF4CC0]
    "30 38 E7 74                    " // MOVE.W   0xE774,D0
    "0C 40 00 54                    " // CMPI.W   #0x54,D0
    "6E 0E                          " // BGT.S    *+0x10 [0xFF4BF2]
    "30 38 E4 60                    " // MOVE.W   0xE460,D0
    "32 38 E4 5C                    " // MOVE.W   0xE45C,D1
    "61 00 *  *                     " // BSR      *+0x2A7C [0xFF7668]
    "66 0C                          " // BNE.S    *+0xE [0xFF4BFE]
    "30 38 E7 74                    " // MOVE.W   0xE774,D0
    "90 78 E4 5C                    " // SUB.W    0xE45C,D0
    "31 C0 E7 74                    " // MOVE.W   D0,0xE774
    "4E 75                          " // RTS
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "moveLipDownSnippet",
//    "61 00 01 6C                    " // BSR      *+0x16E [0xFF4D6E]
//    "67 00 00 BA                    " // BEQ      *+0xBC [0xFF4CC0]
    ":moveLipDownSnippet_valFuncBase "
    ":moveLipDownSnippet_injectionPoint "
    "61 00 <moveLipDownSnippet_moveDownValidationFunc_offset,sint16be> " // BSR      *+0x108 [0xFF4CC8]
    ":moveLipDownSnippet_branch1_base "
    "67 00 <moveLipDownSnippet_branch1_offset,sint16be> " // BEQ      *+0xFC [0xFF4CC0]
    ":moveLipDownSnippet_callPoint "
    "6B 00 00 BC                    " // BMI      *+0xBE [0xFF4CC6]
    "4A 38 F5 6D                    " // TST.B    0xF56D
    "66 08                          " // BNE.S    *+0xA [0xFF4C1A]
    "61 00 *  *                     " // BSR      *+0x3506 [0xFF8118]
    "67 00 00 A8                    " // BEQ      *+0xAA [0xFF4CC0]
    "32 38 E7 74                    " // MOVE.W   0xE774,D1
    "0C 41 00 64                    " // CMPI.W   #0x64,D1
    "6D 0E                          " // BLT.S    *+0x10 [0xFF4C32]
    "30 38 E4 60                    " // MOVE.W   0xE460,D0
    "32 38 E4 5C                    " // MOVE.W   0xE45C,D1
    "61 00 *  *                     " // BSR      *+0x2B04 [0xFF7730]
    "66 12                          " // BNE.S    *+0x14 [0xFF4C44]
    "30 38 E7 74                    " // MOVE.W   0xE774,D0
    "0C 40 00 90                    " // CMPI.W   #0x90,D0
    "6C 08                          " // BGE.S    *+0xA [0xFF4C44]
    "D0 78 E4 5C                    " // ADD.W    0xE45C,D0
    "31 C0 E7 74                    " // MOVE.W   D0,0xE774
    "4E 75                          " // RTS
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "moveLipLeftSnippet",
//    "61 00 01 CC                    " // BSR      *+0x1CE [0xFF4E14]
//    "67 74                          " // BEQ.S    *+0x76 [0xFF4CC0]
    ":moveLipLeftSnippet_valFuncBase "
    ":moveLipLeftSnippet_injectionPoint "
    "61 00 <moveLipLeftSnippet_moveLeftValidationFunc_offset,sint16be> " // BSR      *+0x108 [0xFF4CC8]
    ":moveLipLeftSnippet_branch1_base "
    "67 <moveLipLeftSnippet_branch1_offset,sint8be> " // BEQ      *+0xFC [0xFF4CC0]
    ":moveLipLeftSnippet_callPoint "
    "6B 00 00 78                    " // BMI      *+0x7A [0xFF4CC6]
    "4A 38 F5 6D                    " // TST.B    0xF56D
    "66 06                          " // BNE.S    *+0x8 [0xFF4C5C]
    "61 00 *  *                     " // BSR      *+0x348A [0xFF80E0]
    "67 64                          " // BEQ.S    *+0x66 [0xFF4CC0]
    "30 38 E7 6A                    " // MOVE.W   0xE76A,D0
    "0C 40 00 80                    " // CMPI.W   #0x80,D0
    "6E 0E                          " // BGT.S    *+0x10 [0xFF4C74]
    "30 38 E4 5E                    " // MOVE.W   0xE45E,D0
    "32 38 E4 5C                    " // MOVE.W   0xE45C,D1
    "61 00 *  *                     " // BSR      *+0x292E [0xFF759C]
    "66 0C                          " // BNE.S    *+0xE [0xFF4C80]
    "30 38 E7 6A                    " // MOVE.W   0xE76A,D0
    "90 78 E4 5C                    " // SUB.W    0xE45C,D0
    "31 C0 E7 6A                    " // MOVE.W   D0,0xE76A
    "4E 75                          " // RTS
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "moveLipRightSnippet",
//    "61 00 02 26                    " // BSR      *+0x228 [0xFF4EAA]
//    "67 38                          " // BEQ.S    *+0x3A [0xFF4CC0]
    ":moveLipRightSnippet_valFuncBase "
    ":moveLipRightSnippet_injectionPoint "
    "61 00 <moveLipRightSnippet_moveRightValidationFunc_offset,sint16be> " // BSR      *+0x108 [0xFF4CC8]
    ":moveLipRightSnippet_branch1_base "
    "67 <moveLipRightSnippet_branch1_offset,sint8be> " // BEQ      *+0xFC [0xFF4CC0]
    ":moveLipRightSnippet_callPoint "
    "6B 00 00 3C                    " // BMI      *+0x3E [0xFF4CC6]
    "4A 38 F5 6D                    " // TST.B    0xF56D
    "66 08                          " // BNE.S    *+0xA [0xFF4C9A]
    "61 00 *  *                     " // BSR      *+0x3432 [0xFF80C4]
    "67 00 00 28                    " // BEQ      *+0x2A [0xFF4CC0]
    "30 38 E7 6A                    " // MOVE.W   0xE76A,D0
    "0C 40 00 C0                    " // CMPI.W   #0xC0,D0
    "6D 0E                          " // BLT.S    *+0x10 [0xFF4CB2]
    "30 38 E4 5E                    " // MOVE.W   0xE45E,D0
    "32 38 E4 5C                    " // MOVE.W   0xE45C,D1
    "61 00 *  *                     " // BSR      *+0x281E [0xFF74CA]
    "66 0C                          " // BNE.S    *+0xE [0xFF4CBE]
    "30 38 E7 6A                    " // MOVE.W   0xE76A,D0
    "D0 78 E4 5C                    " // ADD.W    0xE45C,D0
    "31 C0 E7 6A                    " // MOVE.W   D0,0xE76A
    "4E 75                          " // RTS
    );
    
  outputRelativeOffsetDefine_2b(oss, defMap, definePrefix, loadAddr,
    "moveUpValidationFunc",
    "moveLipUpSnippet_valFuncBase",
    "moveLipUpSnippet_moveUpValidationFunc_offset");
  outputRelativeOffsetDefine_2b(oss, defMap, definePrefix, loadAddr,
    "moveUpBranch1Target",
    "moveLipUpSnippet_branch1_base",
    "moveLipUpSnippet_branch1_offset");
  outputRelativeOffsetDefine_2b(oss, defMap, definePrefix, loadAddr,
    "moveDownValidationFunc",
    "moveLipDownSnippet_valFuncBase",
    "moveLipDownSnippet_moveDownValidationFunc_offset");
  outputRelativeOffsetDefine_2b(oss, defMap, definePrefix, loadAddr,
    "moveDownBranch1Target",
    "moveLipDownSnippet_branch1_base",
    "moveLipDownSnippet_branch1_offset");
    
  outputRelativeOffsetDefine_2b(oss, defMap, definePrefix, loadAddr,
    "moveLeftValidationFunc",
    "moveLipLeftSnippet_valFuncBase",
    "moveLipLeftSnippet_moveLeftValidationFunc_offset");
  outputRelativeOffsetDefine_2b(oss, defMap, definePrefix, loadAddr,
    "moveLeftBranch1Target",
    "moveLipLeftSnippet_branch1_base",
    "moveLipLeftSnippet_branch1_offset");
  outputRelativeOffsetDefine_2b(oss, defMap, definePrefix, loadAddr,
    "moveRightValidationFunc",
    "moveLipRightSnippet_valFuncBase",
    "moveLipRightSnippet_moveRightValidationFunc_offset");
  outputRelativeOffsetDefine_2b(oss, defMap, definePrefix, loadAddr,
    "moveRightBranch1Target",
    "moveLipRightSnippet_branch1_base",
    "moveLipRightSnippet_branch1_offset");
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "handlePendingTalkInteraction",
    "30 38 <pendingInteractionId,sint16be> " // MOVE.W   0xE7C6,D0
    "0C 40 FF FF                    " // CMPI.W   #0xFFFF,D0
    "67 5E                          " // BEQ.S    *+0x60 [0xFF8386]
    "53 40                          " // SUBQ.W   #1,D0
    "41 F8 F4 4A                    " // LEA      0xF44A,A0
    "12 30 00 00                    " // MOVE.B   (0x0,A0,D0.W),D1
    "0C 01 00 88                    " // CMPI.B   #0x88,D1
    "67 00 00 4E                    " // BEQ      *+0x50 [0xFF8386]
    "41 F9 <objInteractionHandlerDataBase,uint32be> " // LEA      0x201AA8,A0
    "E5 40                          " // ASL.W    #2,D0
    "20 70 00 00                    " // MOVEA.L  (0x0,A0,D0.W),A0
    "D0 FC 00 0C                    " // ADDA.W   #0xC,A0
    "61 00 00 B6                    " // BSR      *+0xB8 [seekNext8000 [0xFF8402]]
    "61 00 00 B2                    " // BSR      *+0xB4 [seekNext8000 [0xFF8402]]
    "10 10                          " // MOVE.B   (A0),D0
    "54 48                          " // ADDQ.W   #2,A0
    "04 00 00 80                    " // SUBI.B   #0x80,D0
    "67 10                          " // BEQ.S    *+0x12 [0xFF836C]
    "48 80                          " // EXT.W    D0
    "E5 40                          " // ASL.W    #2,D0
    "43 FA 0D 10                    " // LEA      (0xD10,PC) [0xFF9072],A1
    "22 71 00 00                    " // MOVEA.L  (0x0,A1,D0.W),A1
    "4E 91                          " // JSR      (A1)
    "60 E6                          " // BRA.S    *-0x18 [0xFF8352]
    "31 FC FF FF E7 C6              " // MOVE.W   #0xFFFF,0xE7C6
    "30 38 E7 C8                    " // MOVE.W   0xE7C8,D0
    "41 F8 F4 CA                    " // LEA      0xF4CA,A0
    "08 B0 00 07 00 00              " // BCLR     #0x7,(0x0,A0,D0.W)
    "61 00 21 DA                    " // BSR      *+0x21DC [closeMsgWindow? [0xFFA55C]]
    "4E 75                          " // RTS
    "08 F8 00 03 F6 0C              " // BSET     #0x3,0xF60C
    "42 40                          " // CLR.W    D0
    "42 41                          " // CLR.W    D1
    "41 F9 00 FF B8 5E              " // LEA      0xFFB85E,A0
    "61 00 30 BE                    " // BSR      *+0x30C0 [0xFFB456]
    "61 00 0D 22                    " // BSR      *+0xD24 [waitForDialogueButtonPress? [0xFF90BE]]
    "08 B8 00 03 F6 0C              " // BCLR     #0x3,0xF60C
    "61 00 21 B6                    " // BSR      *+0x21B8 [closeMsgWindow? [0xFFA55C]]
    "4E 75                          " // RTS
    );
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "handlePendingLookInteraction",
    "30 38 E7 C6                    " // MOVE.W   0xE7C6,D0
    "0C 40 FF FF                    " // CMPI.W   #0xFFFF,D0
    "67 46                          " // BEQ.S    *+0x48 [0xFF82FE]
    "53 40                          " // SUBQ.W   #1,D0
    "41 F9 <*,uint32be> " // LEA      0x201AA8,A0
    "E5 40                          " // ASL.W    #2,D0
    "20 70 00 00                    " // MOVEA.L  (0x0,A0,D0.W),A0
    "D0 FC 00 0C                    " // ADDA.W   #0xC,A0
    "61 00 01 36                    " // BSR      *+0x138 [seekNext8000 [0xFF8402]]
    "10 10                          " // MOVE.B   (A0),D0
    "54 48                          " // ADDQ.W   #2,A0
    "04 00 00 80                    " // SUBI.B   #0x80,D0
    "67 10                          " // BEQ.S    *+0x12 [0xFF82E8]
    "48 80                          " // EXT.W    D0
    "E5 40                          " // ASL.W    #2,D0
    "43 FA 0D 94                    " // LEA      (0xD94,PC) [0xFF9072],A1
    "22 71 00 00                    " // MOVEA.L  (0x0,A1,D0.W),A1
    "4E 91                          " // JSR      (A1)
    "60 6A                          " // BRA.S    *+0x6C [0xFF8352]
    "31 FC FF FF E7 C6              " // MOVE.W   #0xFFFF,0xE7C6
    "30 38 E7 C8                    " // MOVE.W   0xE7C8,D0
    "41 F8 F4 CA                    " // LEA      0xF4CA,A0
    "08 B0 00 07 00 00              " // BCLR     #0x7,(0x0,A0,D0.W)
    "4E 75                          " // RTS
    "08 F8 00 03 F6 0C              " // BSET     #0x3,0xF60C
    "42 40                          " // CLR.W    D0
    "42 41                          " // CLR.W    D1
    "41 F9 00 FF B8 5E              " // LEA      0xFFB85E,A0
    "61 00 31 46                    " // BSR      *+0x3148 [0xFFB456]
    "61 00 0D AA                    " // BSR      *+0xDAC [waitForDialogueButtonPress? [0xFF90BE]]
    "08 B8 00 03 F6 0C              " // BCLR     #0x3,0xF60C
    "4E 75                          " // RTS
    );
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "seekNext8000",
    "30 18                          " // MOVE.W   (A0)+,D0
    "0C 40 80 00                    " // CMPI.W   #0x8000,D0
    "66 F8                          " // BNE.S    *-0x6 [seekNext8000 [0xFF8402]]
    "4E 75                          " // RTS
    );
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "handleOverworldCButtonPressSnippet",
    "48 E7 FF FE                    " // MOVEM.L  D0-D7/A0-A6,-(A7)
    "30 3C 00 02                    " // MOVE.W   #0x2,D0
    "7E 04                          " // MOVEQ    #0x4,D7
    "4E 43                          " // TRAP     #0x3
    "4C DF 7F FF                    " // MOVEM.L  (A7)+,D0-D7/A0-A6
    "61 00 5C 32                    " // BSR      *+0x5C34 [openMsgWindow? [0xFFA622]]
    "61 00 39 2A                    " // BSR      *+0x392C [handlePendingTalkInteraction [0xFF831E]]
    "70 00                          " // MOVEQ    #0x0,D0
    ":handleOverworldCButtonPressSnippet_loadLipPortrait_base "
    "61 00 <handleOverworldCButtonPressSnippet_loadLipPortrait_offset,sint16be> " // BSR      *+0x574A [loadLipPortrait? [0xFFA142]]
    ":handleOverworldCButtonPressSnippet_endRoutine_base "
    "61 00 <handleOverworldCButtonPressSnippet_endRoutine_offset,sint16be> " // BSR      *+0x5796 [0xFFA192]
    );
  
  outputRelativeOffsetDefine_2b(oss, defMap, definePrefix, loadAddr,
    "loadLipPortrait",
    "handleOverworldCButtonPressSnippet_loadLipPortrait_base",
    "handleOverworldCButtonPressSnippet_loadLipPortrait_offset");
  outputRelativeOffsetDefine_2b(oss, defMap, definePrefix, loadAddr,
    "handleOverworldCButtonPressSnippet_endRoutine",
    "handleOverworldCButtonPressSnippet_endRoutine_base",
    "handleOverworldCButtonPressSnippet_endRoutine_offset");
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "openMsgWindow",
    "2F 08                          " // MOVE.L   A0,-(A7)
    "08 38 00 01 E5 B0              " // BTST     #0x1,0xE5B0
    "66 00 00 56                    " // BNE      *+0x58 [0xFFA682]
    "08 F8 00 01 E5 B0              " // BSET     #0x1,0xE5B0
    "41 FA 02 C2                    " // LEA      (0x2C2,PC) [0xFFA8F8],A0
    "43 F8 D1 94                    " // LEA      0xD194,A1
    "7E 09                          " // MOVEQ    #0x9,D7
    "7C 13                          " // MOVEQ    #0x13,D6
    "24 49                          " // MOVEA.L  A1,A2
    "34 D8                          " // MOVE.W   (A0)+,(A2)+
    "51 CE FF FC                    " // DBF      D6,*-0x2 [0xFFA642]
    "D2 FC 00 80                    " // ADDA.W   #0x80,A1
    "51 CF FF F0                    " // DBF      D7,*-0xE [0xFFA63E]
    "21 FC 11 11 11 11 DF 3A        " // MOVE.L   #0x11111111,0xDF3A
    "21 FC FF FF FF FF DF 36        " // MOVE.L   #0xFFFFFFFFFFFFFFFF,0xDF36
    "61 00 09 E0                    " // BSR      *+0x9E2 [0xFFB042]
    "61 00 9B AC                    " // BSR      *-0x6452 [0xFF4212]
    "61 00 FB B8                    " // BSR      *-0x446 [0xFFA222]
    "08 F8 00 02 FC 02              " // BSET     #0x2,0xFC02
    "08 B8 00 01 E7 66              " // BCLR     #0x1,0xE766
    "11 FC 00 00 F6 03              " // MOVE.B   #0x0,0xF603
    "61 00 A4 4E                    " // BSR      *-0x5BB0 [0xFF4ACE]
    "20 5F                          " // MOVEA.L  (A7)+,A0
    "4E 75                          " // RTS
    );
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "closeMsgWindow",
    "2F 08                          " // MOVE.L   A0,-(A7)
    "08 B8 00 01 E5 B0              " // BCLR     #0x1,0xE5B0
    "41 F9 00 23 7D 50              " // LEA      0x237D50,A0
    "2A BC 60 00 00 01              " // MOVE.L   #0x60000001,(A5)
    "30 3C 04 57                    " // MOVE.W   #0x457,D0
    "2C 98                          " // MOVE.L   (A0)+,(A6)
    "51 C8 FF FC                    " // DBF      D0,*-0x2 [0xFFA574]
    "41 FA 01 EC                    " // LEA      (0x1EC,PC) [0xFFA768],A0
    "43 F8 D1 94                    " // LEA      0xD194,A1
    "7E 09                          " // MOVEQ    #0x9,D7
    "7C 13                          " // MOVEQ    #0x13,D6
    "24 49                          " // MOVEA.L  A1,A2
    "34 D8                          " // MOVE.W   (A0)+,(A2)+
    "51 CE FF FC                    " // DBF      D6,*-0x2 [0xFFA588]
    "D2 FC 00 80                    " // ADDA.W   #0x80,A1
    "51 CF FF F0                    " // DBF      D7,*-0xE [0xFFA584]
    "41 F9 00 23 8E B0              " // LEA      0x238EB0,A0
    "43 F8 D2 16                    " // LEA      0xD216,A1
    "7E 07                          " // MOVEQ    #0x7,D7
    "7C 11                          " // MOVEQ    #0x11,D6
    "24 49                          " // MOVEA.L  A1,A2
    "34 D8                          " // MOVE.W   (A0)+,(A2)+
    "51 CE FF FC                    " // DBF      D6,*-0x2 [0xFFA5A6]
    "D2 FC 00 80                    " // ADDA.W   #0x80,A1
    "51 CF FF F0                    " // DBF      D7,*-0xE [0xFFA5A2]
    "30 38 F8 1E                    " // MOVE.W   0xF81E,D0
    "52 40                          " // ADDQ.W   #1,D0
    "41 F8 D2 26                    " // LEA      0xD226,A0
    "61 00 01 0E                    " // BSR      *+0x110 [0xFFA6CE]
    "30 38 F8 32                    " // MOVE.W   0xF832,D0
    "41 F8 D3 20                    " // LEA      0xD320,A0
    "61 00 00 F4                    " // BSR      *+0xF6 [0xFFA6C0]
    "30 38 F8 36                    " // MOVE.W   0xF836,D0
    "41 F8 D4 20                    " // LEA      0xD420,A0
    "61 00 00 E8                    " // BSR      *+0xEA [0xFFA6C0]
    "41 F8 D5 24                    " // LEA      0xD524,A0
    "61 00 01 3E                    " // BSR      *+0x140 [0xFFA71E]
    "30 38 F8 2E                    " // MOVE.W   0xF82E,D0
    "41 F8 D3 30                    " // LEA      0xD330,A0
    "61 00 00 D4                    " // BSR      *+0xD6 [0xFFA6C0]
    "30 38 F8 2A                    " // MOVE.W   0xF82A,D0
    "41 F8 D4 30                    " // LEA      0xD430,A0
    "61 00 00 C8                    " // BSR      *+0xCA [0xFFA6C0]
    "30 38 F8 2C                    " // MOVE.W   0xF82C,D0
    "41 F8 D5 30                    " // LEA      0xD530,A0
    "61 00 00 BC                    " // BSR      *+0xBE [0xFFA6C0]
    "41 F8 D2 2E                    " // LEA      0xD22E,A0
    "61 00 01 34                    " // BSR      *+0x136 [0xFFA740]
    "08 F8 00 02 FC 02              " // BSET     #0x2,0xFC02
    "08 F8 00 03 FC 01              " // BSET     #0x3,0xFC01
    "7E 05                          " // MOVEQ    #0x5,D7
    "4E 40                          " // TRAP     #0x0
    "20 5F                          " // MOVEA.L  (A7)+,A0
    "4E 75                          " // RTS
    );
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "loadSecondaryPortraitGrp",
    "48 E7 80 80                    " // MOVEM.L  D0/A0,-(A7)
    "41 F9 <loadSecondaryPortraitGrp_indexPtr,uint32be> " // LEA      0x202DB4,A0
    "E9 40                          " // ASL.W    #4,D0
    "22 70 00 00                    " // MOVEA.L  (0x0,A0,D0.W),A1
    "20 49                          " // MOVEA.L  A1,A0
    "43 F9 00 21 60 00              " // LEA      0x216000,A1
    "30 3C 10 00                    " // MOVE.W   #0x1000,D0
    "61 00 A3 88                    " // BSR      *-0x5C76 [copyPramToLocal? [0xFF44E8]]
    "43 F9 00 21 60 00              " // LEA      0x216000,A1
    "41 F9 00 20 40 00              " // LEA      0x204000,A0
    "61 00 0E 36                    " // BSR      *+0xE38 [decmpGrp? [0xFFAFA6]]
    "7E 05                          " // MOVEQ    #0x5,D7
    "4E 40                          " // TRAP     #0x0
    "41 F9 00 20 40 00              " // LEA      0x204000,A0
    "2A BC 7E 00 00 01              " // MOVE.L   #0x7E000001,(A5)
    "30 3C 03 FF                    " // MOVE.W   #0x3FF,D0
    "2C 98                          " // MOVE.L   (A0)+,(A6)
    "51 C8 FF FC                    " // DBF      D0,*-0x2 [0xFFA186]
    "4C DF 01 01                    " // MOVEM.L  (A7)+,D0/A0
    "4E 75                          " // RTS
    );
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "loadSecondaryPortraitTilemap",
    "48 E7 80 80                    " // MOVEM.L  D0/A0,-(A7)
    "41 F9 <loadSecondaryPortraitTilemap_indexPtr,uint32be> " // LEA      0x202DB4,A0
    "E9 40                          " // ASL.W    #4,D0
    "20 70 00 04                    " // MOVEA.L  (0x4,A0,D0.W),A0
    "43 F9 00 21 60 00              " // LEA      0x216000,A1
    "30 3C 00 80                    " // MOVE.W   #0x80,D0
    "61 00 A3 3A                    " // BSR      *-0x5CC4 [copyPramToLocal? [0xFF44E8]]
    "41 F9 00 21 60 00              " // LEA      0x216000,A0
    "43 F8 D2 3E                    " // LEA      0xD23E,A1
    "3C 3C 00 07                    " // MOVE.W   #0x7,D6
    "7E 03                          " // MOVEQ    #0x3,D7
    "22 D8                          " // MOVE.L   (A0)+,(A1)+
    "51 CF FF FC                    " // DBF      D7,*-0x2 [0xFFA1C0]
    "D2 FC 00 70                    " // ADDA.W   #0x70,A1
    "51 CE FF F2                    " // DBF      D6,*-0xC [0xFFA1BE]
    "08 F8 00 02 FC 02              " // BSET     #0x2,0xFC02
    "08 F8 00 03 FC 01              " // BSET     #0x3,0xFC01
    "7E 05                          " // MOVEQ    #0x5,D7
    "4E 40                          " // TRAP     #0x0
    "4C DF 01 01                    " // MOVEM.L  (A7)+,D0/A0
    "4E 75                          " // RTS
    );
}



void generateEpTitleIncludes(std::string basefile,
    std::string moduleName, std::string definePrefix,
    int loadAddr,
    std::ostream& oss) {
  TBufStream ifs;
  ifs.open(basefile.c_str());
  
  DefinitionMap defMap;
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "loadEpTitleGrp",
    ":loadEpTitleGrp_overwriteTarget "
    "41 F9 <loadEpTitleGrp_origSrcAddr,uint32be> " // LEA      0x220458,A0
    "2A BC 40 00 00 00              " // MOVE.L   #0x40000000,(A5)
    "30 3C 18 0F                    " // MOVE.W   #0x180F,D0
    "2C 98                          " // MOVE.L   (A0)+,(A6)
    "51 C8 FF FC                    " // DBF      D0,*-0x2 [0x200196]
    "4E 75                          " // RTS
    );
  
  outputUniqueRoutineDefine(ifs, oss, defMap, definePrefix, loadAddr,
    "loadEpTitleTilemap",
    ":loadEpTitleTilemap_overwriteTarget "
    "41 F9 <loadEpTitleTilemap_origSrcAddr,uint32be> " // LEA      0x226498,A0
    "43 F9 <loadEpTitleTilemap_dstAddr,uint32be> " // LEA      0x208584,A1
    "30 3C 03 FF                    " // MOVE.W   #0x3FF,D0
    "32 D8                          " // MOVE.W   (A0)+,(A1)+
    "51 C8 FF FC                    " // DBF      D0,*-0x2 [0x2001AE]
    "00 39 00 01 00 FF FC 02        " // ORI.B    #0x1,0xFFFC02
    "43 F9 <*,uint32be> " // LEA      0x20A584,A1
    "30 3C 03 FF                    " // MOVE.W   #0x3FF,D0
    "42 59                          " // CLR.W    (A1)+
    "51 C8 FF FC                    " // DBF      D0,*-0x2 [0x2001C6]
    "00 39 00 02 00 FF FC 02        " // ORI.B    #0x2,0xFFFC02
    "4E 75                          " // RTS
    );
}


int main(int argc, char* argv[]) {
  if (argc < 1) {
    cout << "Silky Lip (MCD) assembly include generator" << endl;
    cout << "Usage: " << argv[0] << ""
      << endl;
    return 0;
  }
  
  {
    FileList files;
    readFileList("rsrc_raw/file_lists/containing_stdprint1.txt", files);
    
    std::ostringstream oss;
    for (const auto& item: files) {
      std::string filename = std::string("disc/files/")
        + item
        + ".";
      std::string bankName = item + "_";
//      for (auto& c: bankName) c = tolower(c);
      
//      int loadAddr = 0x200000;
//      if ((item[0] == 'P') && (item[1] == '0')) {
//        loadAddr = 0xFFFF4000;
//      }
      int loadAddr = SlipMsgConsts::getFileLoadAddr(item);
      
//      std::cerr << filename << std::endl;
      generateStdPrint1Includes(filename,
        bankName, bankName,
        loadAddr,
        oss);
    }
    
    std::string outFileName = std::string("asm/gen/") + "printing.inc";
    
    TBufStream ofs;
    ofs.writeString(oss.str());
    TFileManip::createDirectoryForFile(outFileName);
    ofs.save(outFileName.c_str());
  }
  
  {
    FileList files;
    readFileList("rsrc_raw/file_lists/containing_stdprint2.txt", files);
    
    std::ostringstream oss;
    for (const auto& item: files) {
      std::string filename = std::string("disc/files/")
        + item
        + ".";
      std::string bankName = item + "_";
//      for (auto& c: bankName) c = tolower(c);
      
      int loadAddr = SlipMsgConsts::getFileLoadAddr(item);
      
//      std::cerr << filename << std::endl;
      generateStdPrint2Includes(filename,
        bankName, bankName,
        loadAddr,
        oss);
      generateAltPrintIncludes(filename,
        bankName, bankName,
        loadAddr,
        oss);
    }
    
    std::string outFileName = std::string("asm/gen/") + "printing2.inc";
    
    TBufStream ofs;
    ofs.writeString(oss.str());
    TFileManip::createDirectoryForFile(outFileName);
    ofs.save(outFileName.c_str());
  }
  
  {
    FileList files;
    readFileList("rsrc_raw/file_lists/containing_stdprint3.txt", files);
    
    std::ostringstream oss;
    for (const auto& item: files) {
      std::string filename = std::string("disc/files/")
        + item
        + ".";
      std::string bankName = item + "_";
//      for (auto& c: bankName) c = tolower(c);
      
      int loadAddr = SlipMsgConsts::getFileLoadAddr(item);
      
//      std::cerr << filename << std::endl;
      generateStdPrint3Includes(filename,
        bankName, bankName,
        loadAddr,
        oss);
    }
    
    std::string outFileName = std::string("asm/gen/") + "printing3.inc";
    
    TBufStream ofs;
    ofs.writeString(oss.str());
    TFileManip::createDirectoryForFile(outFileName);
    ofs.save(outFileName.c_str());
  }
  
  {
    FileList files;
    readFileList("rsrc_raw/file_lists/talk_files.txt", files);
    
    std::ostringstream oss;
    for (const auto& item: files) {
      std::string filename = std::string("disc/files/")
        + item
        + ".";
      std::string bankName = item + "_";
      
      int loadAddr = SlipMsgConsts::getFileLoadAddr(item);
      
//      std::cerr << filename << std::endl;
      generateTalkIncludes(filename,
        bankName, bankName,
        loadAddr,
        oss);
    }
    
    std::string outFileName = std::string("asm/gen/") + "talk.inc";
    
    TBufStream ofs;
    ofs.writeString(oss.str());
    TFileManip::createDirectoryForFile(outFileName);
    ofs.save(outFileName.c_str());
  }
  
  {
    FileList files;
    readFileList("rsrc_raw/file_lists/cutscenes.txt", files);
    
    std::ostringstream oss;
    for (const auto& item: files) {
      std::string filename = std::string("disc/files/")
        + item
        + ".";
      std::string bankName = item + "_";
      
      int loadAddr = SlipMsgConsts::getFileLoadAddr(item);
      
      std::cerr << filename << std::endl;
      generateCutsceneIncludes(filename,
        bankName, bankName,
        loadAddr,
        oss);
    }
    
    std::string outFileName = std::string("asm/gen/") + "cutscenes.inc";
    
    TBufStream ofs;
    ofs.writeString(oss.str());
    TFileManip::createDirectoryForFile(outFileName);
    ofs.save(outFileName.c_str());
  }
  
  {
    FileList files;
    readFileList("rsrc_raw/file_lists/map_progs.txt", files);
    
    std::ostringstream oss;
    for (const auto& item: files) {
      std::string filename = std::string("disc/files/")
        + item
        + ".";
      std::string bankName = item + "_";
      
      int loadAddr = SlipMsgConsts::getFileLoadAddr(item);
      
      std::cerr << filename << std::endl;
      generateMapProgIncludes(filename,
        bankName, bankName,
        loadAddr,
        oss);
    }
    
    std::string outFileName = std::string("asm/gen/") + "mapprog.inc";
    
    TBufStream ofs;
    ofs.writeString(oss.str());
    TFileManip::createDirectoryForFile(outFileName);
    ofs.save(outFileName.c_str());
  }
  
  {
    FileList files;
    readFileList("rsrc_raw/file_lists/eptitles.txt", files);
    
    std::ostringstream oss;
    for (const auto& item: files) {
      std::string filename = std::string("disc/files/")
        + item
        + ".";
      std::string bankName = item + "_";
      
      int loadAddr = SlipMsgConsts::getFileLoadAddr(item);
      
      std::cerr << filename << std::endl;
      generateEpTitleIncludes(filename,
        bankName, bankName,
        loadAddr,
        oss);
    }
    
    std::string outFileName = std::string("asm/gen/") + "eptitle.inc";
    
    TBufStream ofs;
    ofs.writeString(oss.str());
    TFileManip::createDirectoryForFile(outFileName);
    ofs.save(outFileName.c_str());
  }
  
  {
    std::ostringstream oss;
    
    // TEMP?
    // the font area by itself should be enough space for anything we need
    // to do in a file with existing text
    {
      FileList files;
//      readFileList("rsrc_raw/file_lists/talk_files.txt", files);
      readFileList("rsrc_raw/file_lists/need_wordram_eof.txt", files);
      
      for (const auto& item: files) {
        std::string filename = std::string("disc/files/")
          + item
          + ".";
        std::string bankName = item + "_";
        
        int loadAddr = SlipMsgConsts::getFileLoadAddr(item);
        
        TBufStream ifs;
        ifs.open(filename.c_str());
        int remaining = 0x40000 - ifs.size();
        
        oss << "  OPEN_FILE F_" << item << std::endl;
        oss << "  MAKE_FREESPACE fs_" << item << "_eof,"
          << (loadAddr + ifs.size()) << ","
          << remaining << std::endl;
        oss << std::endl;
      }
    }
    
    std::string outFileName = std::string("asm/gen/") + "eof_freespace.inc";
    
    TBufStream ofs;
    ofs.writeString(oss.str());
    TFileManip::createDirectoryForFile(outFileName);
    ofs.save(outFileName.c_str());
  }
}
