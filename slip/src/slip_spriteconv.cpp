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
#include "md/MdSpriteId.h"
#include <iostream>
#include <string>

using namespace std;
using namespace BlackT;
using namespace Md;

int main(int argc, char* argv[]) {
  if (argc < 3) {
    cout << "Mega Drive sprite list -> Silky Lip sprite obj converter" << endl;
    cout << "Usage: " << argv[0] << " <infile> <outfile>" << endl;
    
    return 0;
  }
  
  std::string inFileName(argv[1]);
  std::string outFileName(argv[2]);
  
  TBufStream ifs;
  ifs.open(inFileName.c_str());
  
  TBufStream ofs;
  
  /*
  ; x-pos
  0x00208E6A: 0xD059                              ADD.W    (A1)+,D0
  ; y-pos
  0x00208E6C: 0xD259                              ADD.W    (A1)+,D1
  ; size + dummy link
  0x00208E6E: 0x3619                              MOVE.W   (A1)+,D3
  ; check end-of-list flag
  0x00208E70: 0x0883 0x000F                       BCLR     #0xF,D3
  0x00208E74: 0x40E7                              MOVE     SR,-(A7)
    ; flags
    0x00208E76: 0x3419                              MOVE.W   (A1)+,D2
    0x00208E78: 0x6116                              BSR.S    *+0x18 [0x208E90]
  0x00208E7A: 0x44DF                              MOVE     (A7)+,CCR
  0x00208E7C: 0x4C9F 0x0003                       MOVEM.W  (A7)+,D0-D1
  ; done when bit 0x8000 of size + dummy link set
  */
  
  while (!ifs.eof()) {
//    MdSpriteId sprite;
//    sprite.read(ifs);
    int y = ifs.readu16be();
    int size = ifs.readu16be();
    int flags = ifs.readu16be();
    int x = ifs.readu16be();
    
    bool isLast = ifs.eof();
    
    ofs.writeu16be(x);
    ofs.writeu16be(y);
    ofs.writeu16be(size | (isLast ? 0x8000 : 0));
    ofs.writeu16be(flags);
  }
  
  ofs.save(outFileName.c_str());
  
  return 0;
}
