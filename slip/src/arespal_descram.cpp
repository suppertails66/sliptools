#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TStringConversion.h"
#include "exception/TGenericException.h"
#include <vector>
#include <string>
#include <iostream>

using namespace std;
using namespace BlackT;

int main(int argc, char* argv[]) {
  if (argc < 3) {
    cout << "Ares-format palette descrambler" << endl;
    cout << "Usage: " << argv[0] << " <infile> <outfile>" << endl;
    return 0;
  }
  
  std::string infileName(argv[1]);
  std::string outfileName(argv[2]);
  
  TBufStream ifs;
  ifs.open(infileName.c_str());
  
  while (!ifs.eof()) {
    int val = ifs.readu16be();
    ifs.seekoff(-2);
    int r = (val & 0x7);
    int g = (val & (0x7 << 3)) >> 3;
    int b = (val & (0x7 << 6)) >> 6;
    
    int output = (r << 1) | (g << 5) | (b << 9);
    ifs.writeu16be(output);
  }
  
  ifs.save(outfileName.c_str());
  
  return 0;
}
