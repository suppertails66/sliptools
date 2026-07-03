#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TBufStream.h"
#include "util/TFileManip.h"
#include "util/TStringConversion.h"
#include "util/TGraphic.h"
#include "util/TPngConversion.h"
#include "util/TOpt.h"
#include "util/TArray.h"
#include "util/TByte.h"
#include "util/TFileManip.h"
#include <iostream>
#include <string>

using namespace std;
using namespace BlackT;

int patternsPerRow = 16;

int fontPatternW = 12;
int fontPatternH = 16;

int main(int argc, char* argv[]) {
  if (argc < 3) {
    cout << "1bpp raw font dumper" << endl;
    cout << "Usage: " << argv[0] << " <infile> <outfile> [options]" << endl;
    
    cout << "Options: " << endl;
    cout << "  -s   " << "Set starting offset" << endl;
    cout << "  -r   " << "Set patterns per row" << endl;
    cout << "  -n   " << "Set number of patterns" << endl;
//    cout << "  -p   " << "Set palette line" << endl;
    
    return 0;
  }
  
  char* infile = argv[1];
  char* outfile = argv[2];
  
  int startOffset = 0;
  TOpt::readNumericOpt(argc, argv, "-s", &startOffset);
  
  int numPatterns = -1;
  TOpt::readNumericOpt(argc, argv, "-n", &numPatterns);
  
  TBufStream ifs;
  ifs.open(infile);
  ifs.seek(startOffset);
  
  if (numPatterns == -1) {
    numPatterns = (ifs.size() - startOffset)
      / (fontPatternW * fontPatternH / 8);
  }
  int outputW = patternsPerRow * fontPatternW;
  int outputH = (numPatterns / patternsPerRow) * fontPatternH;
  // deal with edge case
  if ((numPatterns % patternsPerRow) != 0) outputH += fontPatternH;
  
  TGraphic dst;
  dst.resize(outputW, outputH);
  dst.clearTransparent();
  
//  int pos = startOffset;
  int x = 0;
  int y = 0;
  for (int i = 0; i < numPatterns; i++) {
//    PcePattern pattern;
//    pattern.read(ifs);
    
    // 1bpp pixel packing of 12x12 characters:
    // every 3 bytes contains 2 rows, with a total of 18 bytes per character
    for (int j = 0; j < 6; j++) {
      int rowPair = ifs.readInt(3, EndiannessTypes::big, SignednessTypes::nosign);
      int row1 = (rowPair >> 12) & 0xFFF;
      int row2 = rowPair & 0xFFF;
      int yOffset = (j * 2);
      
      for (int k = 0; k < 12; k++) {
        if ((row1 & 0x0800) != 0) {
          dst.setPixel(x + k, y + yOffset + 0, TColor(255, 255, 255));
        }
        if ((row2 & 0x0800) != 0) {
          dst.setPixel(x + k, y + yOffset + 1, TColor(255, 255, 255));
        }
        row1 <<= 1;
        row2 <<= 1;
      }
    }
    
//    pattern.toGraphic(dst, x, y, NULL, true);
    
    x += fontPatternW;
    if (((x / fontPatternW) % patternsPerRow) == 0) {
      x = 0;
      y += fontPatternH;
    }
  }
  
  TPngConversion::graphicToRGBAPng(string(outfile), dst);
  
  return 0;
}
