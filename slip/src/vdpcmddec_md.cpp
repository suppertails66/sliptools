#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TBufStream.h"
#include "util/TStringConversion.h"
#include "util/TOpt.h"
#include <iostream>
#include <string>

using namespace std;
using namespace BlackT;
//using namespace Md;

int main(int argc, char* argv[]) {
  if (argc < 2) {
    cout << "Mega Drive-format VDP command decoder" << endl;
    cout << "Usage: " << argv[0]
      << " <command>" << endl;
    
//    cout << "Options: " << endl;
//    cout << "  -r   " << "Set patterns per row" << endl;
    
    return 0;
  }
  
  int input = TStringConversion::stringToInt(std::string(argv[1]));
  
  int cd = ((input & 0xC0000000) >> 30) | ((input & 0x000000F0) >> 2);
  int a = ((input & 0x3FFF0000) >> 16) | ((input & 0x00000003) << 14);
  int cdMain = cd & 0x1F;
  
  std::string cdType = "";
  switch (cdMain) {
  case 0:
    cdType = "VRAM read";
    break;
  case 1:
    cdType = "VRAM write";
    break;
  case 3:
    cdType = "CRAM write";
    break;
  case 4:
    cdType = "VSRAM read";
    break;
  case 5:
    cdType = "VSRAM write";
    break;
  case 8:
    cdType = "CRAM read";
    break;
  case 12:
    cdType = "VRAM read 8-bit";
    break;
  default:
    std::cerr << "Error: invalid CD value "
      << TStringConversion::intToString(cd, TStringConversion::baseHex)
      << std::endl;
    return 1;
    break;
  }
  
  if ((cd & 0x20) != 0) {
    cdType += " (DMA)";
  }
  
  std::cout << "CD:   "
    << TStringConversion::intToString(cd, TStringConversion::baseHex)
    << " = "
    << cdType
    << std::endl;
  std::cout << "Addr: "
    << TStringConversion::intToString(a, TStringConversion::baseHex)
    << std::endl;
  
  return 0;
}
