#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TStringConversion.h"
#include "util/TOpt.h"
#include "util/TParse.h"
#include "exception/TGenericException.h"
#include <vector>
#include <string>
#include <sstream>
#include <iostream>
#include <iomanip>
#include <ctime>

using namespace std;
using namespace BlackT;

std::string getNumStr(int num) {
  std::string str = TStringConversion::intToString(num);
  while (str.size() < 2) str = string("0") + str;
  return str;
}

std::string getHexWordNumStr(int num) {
  std::string str = TStringConversion::intToString(num,
    TStringConversion::baseHex).substr(2, string::npos);
  while (str.size() < 4) str = string("0") + str;
  return string("$") + str;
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



struct DismLine {
  long int addr;
  std::vector<int> bytes;
  std::string dismStr;
};

bool readDismLine(std::string line, DismLine& dst) {
//  std::cerr << line << std::endl;
  TBufStream ifs;
  ifs.writeString(line);
  ifs.seek(0);
  
  TParse::skipSpace(ifs);
  if (ifs.eof() || (ifs.peek() == ';')) return false;
  dst.addr = (long unsigned int)TParse::matchInt(ifs);
  TParse::matchChar(ifs, ':');
  
  TParse::skipSpace(ifs);
  // we're now at the raw op listing section.
  // this will consist of one to five 16-bit integers,
  // padded to 36 characters with spaces.
  {
    int rawSize = 36;
    if (ifs.remaining() < rawSize) rawSize = ifs.remaining();
    TBufStream numIfs;
    numIfs.writeFrom(ifs, rawSize);
    numIfs.seek(0);
    
/*    while (!numIfs.eof()) {
      std::cout << numIfs.get();
    }
    std::cout << std::endl;
    numIfs.seek(0);*/
    
    while (!numIfs.eof()) {
      TParse::skipSpace(numIfs);
      if (numIfs.eof()) break;
      int next = TParse::matchInt(numIfs);
      dst.bytes.push_back((next & 0xFF00) >> 8);
      dst.bytes.push_back((next & 0x00FF));
    }
  }
  
/*  int pos = ifs.tell();
  while (!ifs.eof()) {
    std::cout << ifs.get();
  }
  std::cout << std::endl;
  ifs.seek(pos);*/
  
  while (!ifs.eof()) dst.dismStr.push_back(ifs.get());
  
  return true;
}

int main(int argc, char* argv[]) {
  if (argc < 2) {
    std::cout << "Search string generator (Mega Drive)" << std::endl;
    std::cout << "Usage: " << argv[0] << " <infile> [args]" << std::endl;
    std::cout << "Arguments:" << std::endl;
    std::cout << "  -s    Set starting address of target code block" << std::endl;
    std::cout << "  -f    Set ending address of target code block" << std::endl;
    std::cout << "Input file should be a disassembly generated with 68KD."
      << std::endl;
    return 0;
  }
  
  std::string inFileName = argv[1];
  
  int codeStartPos = 0;
  int codeEndPos = -1;
  
  TOpt::readNumericOpt(argc, argv, "-s", &codeStartPos);
  TOpt::readNumericOpt(argc, argv, "-f", &codeEndPos);
  
  std::vector<DismLine> lines;
  TBufStream ifs;
  ifs.open(inFileName.c_str());
  while (!ifs.eof()) {
    std::string line;
    ifs.getLine(line);
    if (line.empty()) continue;
    
    DismLine dismLine;
    bool success = readDismLine(line, dismLine);
    if (success) lines.push_back(dismLine);
  }
  
  for (const auto& item: lines) {
    if (item.addr < codeStartPos) continue;
    if ((codeEndPos != -1) && (item.addr >= codeEndPos)) break;
    
//    std::cout << std::hex << item.addr;
//    std::cout << " ";
    
    std::cout << "    \"";
    for (const auto& b: item.bytes) {
      std::cout << as1bHex(b) << " ";
    }
    // pad to max length with spaces
    for (int i = 0; i < (10 - item.bytes.size()); i++) {
      std::cout << "   ";
    }
    std::cout << " \"";
    
    std::cout << " // " << item.dismStr;
    
//    std::cout << " ; ";
//    for (const auto& b: item.bytes) {
//      std::cout << as1bHex(b) << " ";
//    }
    std::cout << std::endl;
  }
}
