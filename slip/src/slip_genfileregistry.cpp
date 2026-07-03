#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TStringConversion.h"
#include "util/TThingyTable.h"
#include "util/TStringSearch.h"
#include "util/TStringSearchAdv.h"
#include "util/TFileManip.h"
#include "slip/SlipMsgConsts.h"
#include <vector>
#include <string>
#include <iostream>

using namespace std;
using namespace BlackT;
using namespace Md;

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

int main(int argc, char* argv[]) {
  TFileManip::FileInfoCollection fileList;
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
    
  }
  
  return 0;
}
