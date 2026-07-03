#pragma once


#include "util/TByte.h"
#include "util/TGraphic.h"
#include "util/TStream.h"
#include "md/MdPalette.h"

namespace Md {


class MdSpriteId {
public:
  const static int size = 8;
  
  MdSpriteId();
  
//  void read(const char* data);
//  void write(char* data) const;
  void read(BlackT::TStream& ifs);
  void write(BlackT::TStream& ofs) const;
  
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
  int y;
  int height;
  int width;
  int link;
  bool priority;
  int palette;
  bool vFlip;
  bool hFlip;
  int pattern;
  int x;
  
protected:
  
};


}

