#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TStringConversion.h"
#include "util/TThingyTable.h"
#include "util/TStringSearch.h"
#include "util/TStringSearchAdv.h"
#include "util/TFileManip.h"
#include "slip/SlipMsgConsts.h"
#include <cmath>
#include <vector>
#include <string>
#include <iostream>

using namespace std;
using namespace BlackT;
using namespace Md;

#define PI 3.14159265359

/*string as2bHex(int num) {
  string str = TStringConversion::intToString(num,
                  TStringConversion::baseHex).substr(2, string::npos);
  while (str.size() < 2) str = string("0") + str;
  
//  return "<$" + str + ">";
  return str;
}

string as2bHexPrefix(int num) {
  return "$" + as2bHex(num) + "";
}*/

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

void binToDcw(TStream& ifs, std::ostream& ofs) {
  int constsPerLine = 8;
  
  while (true) {
    if (ifs.eof()) break;
    
    ofs << "    dc.w ";
    
    for (int i = 0; i < constsPerLine; i++) {
      if (ifs.eof()) break;
      
//      TByte next = ifs.get();
      int next = ifs.readu16be();
      ofs << as2bHexPrefix(next);
      if (!ifs.eof() && (i != constsPerLine - 1)) ofs << ",";
    }
    
    ofs << std::endl;
  }
}

static int spriteStateNum = 1;
void dumpSpriteStates(TBufStream& ifs, int start, int end) {
  std::cout << "  OP01_titleSparkle_spriteState" << spriteStateNum << ":" << std::endl;
  
  ifs.seek(start);
  while (ifs.tell() < end) {
    TBufStream temp;
    temp.writeFrom(ifs, 8);
    temp.seek(0);
    
    binToDcw(temp, std::cout);
  }
  
  std::cout << "    incbin \"out/rsrc/title_logo_sprites.bin\"" << std::endl;
  
  std::cout << std::endl;
  ++spriteStateNum;
}

int main(int argc, char* argv[]) {
/*  TBufStream ifs;
  ifs.open("disc/files/BIOS.");
//  BlackT::TStringSearchAdvResultList searchResults
//    = TStringSearchAdv::searchFullStream(ifs,
//        std::string(
//          "48 E7 01 00 20 39 00 FF FC F2 "
//          "E5 88 D0 B9 00 FF FC F2 53 80 23 C0 00 FF FC F2 4C DF 00 80"
//        )
//      );
//  BlackT::TStringSearchAdvResultList searchResults
//    = TStringSearchAdv::searchFullStream(ifs,
//        std::string(
//          "48 E7 01 00 20 39 <testName,uint32be> "
//          "E5 88 D0 B9 <testName,uint32be> 53 80 23 C0 <testName,uint32be> 4C DF 00 80"
//        )
//      );
  BlackT::TStringSearchAdvResultList searchResults
    = TStringSearchAdv::searchFullStream(ifs,
        std::string(
          "48 A7 "
          ":testLabel "
          "C0 00 "
        )
      );
  std::cout << searchResults.size() << " results" << std::endl;
  for (const auto& result: searchResults) {
    std::cout << std::hex << result.offset << std::endl;
    std::cout << "  Variables: " << std::endl;
    for (const auto& item: result.variables) {
      std::cout << "    " << item.first << ": " << item.second.valueInt
        << std::endl;
    }
    std::cout << "  Labels: " << std::endl;
    for (const auto& item: result.labels) {
      std::cout << "    " << item.first << ": " << item.second.value
        << std::endl;
    }
  }*/
  
/*  TFileManip::FileInfoCollection fileList;
  TFileManip::getDirectoryListing("disc/files", fileList);
  
  std::map<std::string, TFileInfo> sorted;
  for (const auto& item: fileList) {
    sorted[item.name()] = item;
//    std::cout << item.name() << std::endl;
  }
  
  for (const auto& item: sorted) {
//    std::cout << item.second.name() << std::endl;
    if (item.second.name().back() != '.') continue;
    
    std::string nameSym = std::string("")
      + item.second.name().substr(0, item.second.name().size() - 1);
    
    std::string output;
    for (const auto& c: item.second.name()) {
      if (c == '.') {
        output += "?p";
      }
      else {
        output += c;
      }
    }
    
    std::cout << "  REGISTER_FILE F_" << nameSym
      << ","
      << "files?s" << output
      << ","
      << TStringConversion::intToString(SlipMsgConsts::getFileLoadAddr(nameSym),
          TStringConversion::baseHex)
      << std::endl;
    
  }*/
  
/*  TBufStream ifs;
  ifs.open("disc/files/OP01.");
  
  dumpSpriteStates(ifs, 0x256E, 0x2596);
  dumpSpriteStates(ifs, 0x2636, 0x2666);
  dumpSpriteStates(ifs, 0x202706 - 0x200000, 0x273E);
  dumpSpriteStates(ifs, 0x2027DE - 0x200000, 0x2816);
  dumpSpriteStates(ifs, 0x2028B6 - 0x200000, 0x28EE);
  dumpSpriteStates(ifs, 0x20298E - 0x200000, 0x29C6);
  dumpSpriteStates(ifs, 0x202A66 - 0x200000, 0x2A9E);
  dumpSpriteStates(ifs, 0x202B3E - 0x200000, 0x2B6E);
  dumpSpriteStates(ifs, 0x202C0E - 0x200000, 0x2C3E);
  dumpSpriteStates(ifs, 0x202CDE - 0x200000, 0x2D0E);
  dumpSpriteStates(ifs, 0x202DAE - 0x200000, 0x2DDE);
  dumpSpriteStates(ifs, 0x202E7E - 0x200000, 0x2EAE);
  dumpSpriteStates(ifs, 0x202F4E - 0x200000, 0x2F7E);
  dumpSpriteStates(ifs, 0x20301E - 0x200000, 0x304E);
  dumpSpriteStates(ifs, 0x2030EE - 0x200000, 0x311E);
  dumpSpriteStates(ifs, 0x2031BE - 0x200000, 0x31EE);
  dumpSpriteStates(ifs, 0x20328E - 0x200000, 0x32BE);
  dumpSpriteStates(ifs, 0x20335E - 0x200000, 0x338E);
  dumpSpriteStates(ifs, 0x20342E - 0x200000, 0x345E);
  dumpSpriteStates(ifs, 0x2034FE - 0x200000, 0x352E);
  dumpSpriteStates(ifs, 0x2035CE - 0x200000, 0x35FE);
  dumpSpriteStates(ifs, 0x20369E - 0x200000, 0x36CE);
  dumpSpriteStates(ifs, 0x20376E - 0x200000, 0x379E);
  dumpSpriteStates(ifs, 0x20383E - 0x200000, 0x386E);
  dumpSpriteStates(ifs, 0x20390E - 0x200000, 0x393E);*/
  
  TBufStream ofs;
  for (int i = 0; i < 256; i++) {
    double value = (((double)PI * (double)2) / 256) * i;
    value = std::sin(value);
//    std::cerr << value << std::endl;
    int intVal = (value * 0x7FFF);
//    int intVal = (double)0xFFFF * std::sin(value);
    ofs.writes16be(intVal);
  }
  ofs.seek(0);
  binToDcw(ofs, std::cout);
  
  return 0;
}
