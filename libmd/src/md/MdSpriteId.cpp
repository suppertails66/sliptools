#include "md/MdSpriteId.h"
#include "util/ByteConversion.h"
#include "util/TStringConversion.h"

using namespace BlackT;

namespace Md {


MdSpriteId::MdSpriteId()
  : y(0),
    height(0),
    width(0),
    link(0),
    priority(false),
    palette(0),
    vFlip(false),
    hFlip(false),
    pattern(0),
    x(0) { }
    
  /* Sprite Attribute Table
 ----------------------

 All sprite data is stored in a region of VRAM called sprite attribute table.
 The table is 640 bytes in size. Each 8-byte entry has the following format:

 Index + 0  :   ------yy yyyyyyyy
 Index + 2  :   ----hhvv
 Index + 3  :   -lllllll
 Index + 4  :   pccvhnnn nnnnnnnn
 Index + 6  :   ------xx xxxxxxxx

 y = Vertical coordinate of sprite
 h = Horizontal size in cells (00b=1 cell, 11b=4 cells)
 v = Vertical size in cells (00b=1 cell, 11b=4 cells)
 l = Link field
 p = Priority
 c = Color palette
 v = Vertical flip
 h = Horizontal flip
 n = Sprite pattern start index
 x = Horizontal coordinate of sprite*/

void MdSpriteId::read(BlackT::TStream& ifs) {
  y = ifs.readu16be() & 0x3FF;
  
  int sizeInfo = ifs.readu8();
  width = (sizeInfo & 0x0C) >> 2;
  height = (sizeInfo & 0x03);
  
  link = ifs.readu8() & 0x7F;
  
  int flags = ifs.readu16be();
  priority = (flags & 0x8000) != 0;
  palette = (flags & 0x6000) >> 13;
  vFlip = (flags & 0x1000) != 0;
  hFlip = (flags & 0x0800) != 0;
  pattern = (flags & 0x07FF);
  
  x = ifs.readu16be() & 0x3FF;
}

void MdSpriteId::write(BlackT::TStream& ofs) const {
  ofs.writeu16be(y);
  
  int sizeInfo = 0;
  sizeInfo |= (width << 2);
  sizeInfo |= (height);
  ofs.writeu8(sizeInfo);
  
  ofs.writeu8(link);
  
  int flags = 0;
  if (priority) flags |= 0x8000;
  flags |= (palette << 13);
  if (vFlip) flags |= 0x1000;
  if (hFlip) flags |= 0x0800;
  flags |= pattern;
  ofs.writeu16be(flags);
  
  ofs.writeu16be(x);
}


}
