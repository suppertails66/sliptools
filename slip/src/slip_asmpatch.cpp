#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TStringConversion.h"
#include "util/TParse.h"
#include <vector>
#include <map>
#include <string>
#include <iostream>

using namespace std;
using namespace BlackT;

const static bool logMessagesOn = false;

string as2bHex(int num) {
  string str = TStringConversion::intToString(num,
                  TStringConversion::baseHex).substr(2, string::npos);
  while (str.size() < 2) str = string("0") + str;
  
//  return "<$" + str + ">";
  return str;
}

string as2bHexPrefix(int num) {
  return "$" + as2bHex(num) + "";
}

struct LabelEntry {
  std::string label;
  unsigned int addr;
};

typedef std::map<unsigned int, std::vector<LabelEntry> > LabelEntryCollection;

enum SymFileEntryType {
  SymFile_none = 0,
  SymFile_overwriteSectionStart,
  SymFile_outputSectionStart,
  SymFile_ignoreSectionStart,
  SymFile_ends
};

struct SymFileEntry {
  std::string rawLabel;
  std::string name;
  unsigned int binOffset;
  unsigned int loadAddr;
  SymFileEntryType type;
  
  std::string targetFileName;
  
  unsigned int overwriteFilePos;
  unsigned int maxSize;
};

struct SectionEntry {
  SymFileEntry startEntry;
  SymFileEntry endEntry;
};

typedef std::map<std::string, SectionEntry> SectionMap;
typedef std::map<std::string, std::vector<SectionEntry> > FileOpListMap;

std::string readEncodedFilenameString(TStream& ifs) {
  std::string result;
  
  while (!ifs.eof()) {
    if (TParse::checkChar(ifs, '?')) {
      ifs.get();
      if (TParse::checkChar(ifs, '?')) {
        ifs.get();
        break;
      }
      else if (TParse::checkChar(ifs, 's')) {
        result += "/";
        ifs.get();
      }
      else if (TParse::checkChar(ifs, 'p')) {
        result += ".";
        ifs.get();
      }
    }
    else {
      result += ifs.get();
    }
  }
  
  return result;
}

int main(int argc, char* argv[]) {
  if (argc < 4) {
    std::cout << "ASM patching tool for Motorola 68K" << std::endl;
    std::cout << "Usage: " << argv[0] << " <binary> <symfile> <outdir>"
      << std::endl;
    return 0;
  }
  
  std::string binaryFileName(argv[1]);
  std::string symFileName(argv[2]);
  std::string outDirBaseName(argv[3]);
  
  TBufStream ifs;
  ifs.open(symFileName.c_str());
  
  // skip header
  ifs.seekoff(8);
  
  SectionMap sections;
  FileOpListMap fileOpLists;
  LabelEntryCollection labels;
  
  while (!ifs.eof()) {
    SymFileEntry entry;
    entry.type = SymFile_none;
    entry.loadAddr = ifs.readu32le();
    entry.binOffset = ifs.readu32le();
    
    ifs.seekoff(1);
    
    int nameLen = ifs.readu8();
    ifs.readFixedLenString(entry.rawLabel, nameLen);
    
    LabelEntry label;
    label.label = entry.rawLabel;
    label.addr = entry.loadAddr;
//    labels.push_back(label);
    labels[label.addr].push_back(label);
    
    TBufStream temp;
    temp.writeString(entry.rawLabel);
    temp.seek(0);
    std::string nameStart = TParse::getUntilChars(temp, "_");
    
    if (nameStart.compare("SECTION") == 0) {
      entry.name = TParse::getUntilChars(temp, "?");
      TParse::matchChar(temp, '?');
      TParse::matchChar(temp, '_');
      
      bool ignore = false;
      std::string sectionTypeStr = TParse::getUntilChars(temp, "_");
      if (sectionTypeStr.compare("OVERWRITE") == 0) {
        entry.type = SymFile_overwriteSectionStart;
      }
      else if (sectionTypeStr.compare("OUTPUT") == 0) {
        entry.type = SymFile_outputSectionStart;
      }
      else if (sectionTypeStr.compare("IGNORE") == 0) {
//        ignore = true;
        entry.type = SymFile_ignoreSectionStart;
      }
      else {
        std::cerr << "Error: Unknown section type \""
          << sectionTypeStr << "\"" << std::endl;
        return 1;
      }
      
      entry.targetFileName = readEncodedFilenameString(temp);
      
      std::string fileDstOffsetStr = TParse::getUntilChars(temp, "_");
      entry.overwriteFilePos = TStringConversion::stringToInt(
        std::string("0x") + fileDstOffsetStr);
      
      entry.maxSize = -1;
      while (!temp.eof()) {
        std::string cmd = TParse::getUntilChars(temp, "_");
        if (cmd.compare("SIZE") == 0) {
          std::string sizeStr = TParse::getUntilChars(temp, "_");
          entry.maxSize = TStringConversion::stringToInt(
            std::string("0x") + sizeStr);
        }
        else {
          std::cerr << "Unknown section subcommand: " << cmd << std::endl;
        }
      }
      
//      if (ignore) {
//        std::cerr << "ignore: " << entry.name << std::endl;
//      }
//      else {
//        std::cerr << "not ignore: " << entry.name << std::endl;
        sections[entry.name].startEntry = entry;
//      }
    }
    else if (nameStart.compare("ENDS") == 0) {
      entry.name = TParse::getUntilChars(temp, "?");
      TParse::matchChar(temp, '?');
      
//      auto findIt = sections.find(entry.name);
//      if (findIt != sections.end()) {
        sections[entry.name].endEntry = entry;
//      }
      
//      std::cout << "found section end: " << sections[entry.name].endEntry.name << std::endl;
    }
  }
  
  for (int i = 0; i < 2; i++) {
    for (auto& it: sections) {
      if (it.second.startEntry.name.empty()) {
        std::cerr << "Error: Section \"" << it.first
          << "\" not started" << std::endl;
        return 1;
      }
      else if (it.second.endEntry.name.empty()) {
        std::cerr << "Error: Section \"" << it.first
          << "\" not terminated" << std::endl;
        return 1;
      }
      
//      std::cout << "section: " << it.second.startEntry.name << " ***** " << it.second.endEntry.name << std::endl;
      
      // prioritize output sections before overwrite, so that an output section
      // can be overwritten
      if ((i == 1) && (it.second.startEntry.type == SymFile_overwriteSectionStart)) {
        fileOpLists[it.second.startEntry.targetFileName].push_back(
          it.second);
      }
      else if ((i == 0) && (it.second.startEntry.type == SymFile_outputSectionStart)) {
        fileOpLists[it.second.startEntry.targetFileName].push_back(
          it.second);
      }
      else if (it.second.startEntry.type == SymFile_ignoreSectionStart) {
        
      }
    }
  }
  
  TBufStream binIfs;
  binIfs.open(binaryFileName.c_str());
  
  for (auto& it: fileOpLists) {
    std::string outFileName = outDirBaseName + it.first;
    TBufStream ofs;
    ofs.open(outFileName.c_str());
    
    if (logMessagesOn)
      std::cout << "File \"" << outFileName << "\"" << std::endl;
    
    for (auto& jt: it.second) {
      int fileSize = jt.endEntry.binOffset - jt.startEntry.binOffset;
      
      if (logMessagesOn) {
        std::cout << "  Section \"" << jt.startEntry.name << "\"" << std::endl;
//        std::cout << "    end: \"" << jt.endEntry.name << "\"" << std::endl;
        if (jt.startEntry.type == SymFile_overwriteSectionStart)
          std::cout << "    OVERWRITE" << std::endl;
        else if (jt.startEntry.type == SymFile_outputSectionStart)
          std::cout << "    OUTPUT" << std::endl;
        std::cout << "    Binary src: " << TStringConversion::intToString(
          jt.startEntry.binOffset, TStringConversion::baseHex)
          << std::endl;
        std::cout << "    File dst: " << TStringConversion::intToString(
          jt.startEntry.overwriteFilePos, TStringConversion::baseHex)
          << std::endl;
        std::cout << "    Size: " << TStringConversion::intToString(
          fileSize, TStringConversion::baseHex)
          << std::endl;
        if (jt.startEntry.maxSize != -1) {
          std::cout << "    Max size: " << TStringConversion::intToString(
            jt.startEntry.maxSize, TStringConversion::baseHex)
            << std::endl;
        }
      }
      
      if (fileSize < 0) {
        std::cerr << "Error: Section \"" << jt.startEntry.name
          << "\" has bad filesize" << std::endl;
        return 1;
      }
      
      if ((jt.startEntry.maxSize != -1)
          && (fileSize > jt.startEntry.maxSize)) {
        std::cerr << "Error: Section \"" << jt.startEntry.name
          << "\" exceeds allocated space by "
          << TStringConversion::intToString(
          fileSize - jt.startEntry.maxSize, TStringConversion::baseHex)
          << " bytes" << std::endl;
        return 1;
      }
      
      binIfs.seek(jt.startEntry.binOffset);
      
      // for an output section, destroy current "file".
      // only the first subsection actually gets the "output" tag,
      // so subsequent subsections are overwrites and add to it
      // (assuming the user correctly configured the orgs?)
      if (jt.startEntry.type == SymFile_outputSectionStart) {
        ofs = TBufStream();
      }
      else {
        ofs.seek(jt.startEntry.overwriteFilePos);
      }
      
      ofs.writeFrom(binIfs, fileSize);
    }
    
    ofs.save(outFileName.c_str());
  }
  
  if (logMessagesOn) {
    std::cout << "Label list:" << std::endl;
    for (auto& it: labels) {
      for (auto& jt: it.second) {
        LabelEntry& label = jt;
        std::cout << "  " << label.label << std::endl
          << "    -> "
          << TStringConversion::intToString(
              label.addr, TStringConversion::baseHex)
          << std::endl;
      }
    }
  }
  
  return 0;
}
