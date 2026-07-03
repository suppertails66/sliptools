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
#include "md/MdPattern.h"
#include "md/MdPalette.h"
#include "md/MdPaletteLine.h"
#include <iostream>
#include <string>

using namespace std;
using namespace BlackT;
using namespace Md;

int main(int argc, char* argv[]) {
  if (argc < 3) {
    cout << "Mega Drive-format raw graphics undumper" << endl;
    cout << "Usage: " << argv[0]
      << " <infile> <outfile> [options]" << endl;
    
    cout << "Options: " << endl;
//    cout << "  -s   " << "Set starting offset" << endl;
    cout << "  -r   " << "Set patterns per row" << endl;
    cout << "  -p   " << "Set palette line" << endl;
    cout << "  -n   " << "Set number of patterns" << endl;
    cout << "  --notrans   " << "Disable transparency" << endl;
    
    return 0;
  }
  
  char* infile = argv[1];
  char* outfile = argv[2];
  
//  int startOffset = 0;
//  TOpt::readNumericOpt(argc, argv, "-s", &startOffset);
  
  bool noTransparency = TOpt::hasFlag(argc, argv, "--notrans");
  
  MdPaletteLine palLine;
  bool hasPalLine = false;
  char* palOpt = TOpt::getOpt(argc, argv, "-p");
  if (palOpt != NULL) {
    TBufStream ifs;
    ifs.open(palOpt);
    palLine.read(ifs);
    
    hasPalLine = true;
  }
  
//  TIfstream ifs(infile, ios_base::binary);

  TGraphic grp;
  TPngConversion::RGBAPngToGraphic(string(infile), grp);

  int numPatterns = (grp.w() / MdPattern::w) * (grp.h() / MdPattern::h);
  TOpt::readNumericOpt(argc, argv, "-n", &numPatterns);
  
  int patternsPerRow = grp.w() / MdPattern::w;
  TOpt::readNumericOpt(argc, argv, "-r", &patternsPerRow);
  
//  int numPatterns = (ifs.size() - startOffset)
//    / MdPattern::size;
//  int outputW = patternsPerRow * MdPattern::w;
//  int outputH = (numPatterns / patternsPerRow) * MdPattern::h;
//  // deal with edge case
//  if ((numPatterns % patternsPerRow) != 0) outputH += MdPattern::h;

  TBufStream ofs;
  
//  int pos = startOffset;
  int x = 0;
  int y = 0;
  for (int i = 0; i < numPatterns; i++) {
    MdPattern pattern;
//    pattern.read(ifs);
    
    if (hasPalLine) {
      pattern.fromColorGraphic(grp, palLine, x, y);
//      pattern.fromGraphic(grp, x, y, &palLine, !noTransparency);
    }
    else {
      pattern.fromGrayscaleGraphic(grp, x, y);
//      pattern.fromGraphic(grp, x, y, NULL, !noTransparency);
    }
    
    pattern.write(ofs);
    
    x += MdPattern::w;
    if (((x / MdPattern::w) % patternsPerRow) == 0) {
      x = 0;
      y += MdPattern::h;
    }
  }
  
  ofs.save(outfile);
  
  return 0;
}
