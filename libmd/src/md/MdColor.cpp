#include "md/MdColor.h"
#include "util/ByteConversion.h"

using namespace std;
using namespace BlackT;

namespace Md {


const double constexpr MdColor::colorConvFactor((double)255/(double)7);

MdColor::MdColor()
  : r(0), g(0), b(0) { }

MdColor::MdColor(int rawCol)
  : r(0), g(0), b(0) {
  fromRawColor(rawCol);
}

bool MdColor::operator==(const MdColor& other) const {
  if ((this->r == other.r)
      && (this->g == other.g)
      && (this->b == other.b)) return true;
  return false;
}

bool MdColor::operator!=(const MdColor& other) const {
  return !(*this == other);
}

int MdColor::rawColor() const {
  return (r << 1) | (g << 5) | (b << 9);
}

TColor MdColor::toColor() const {
//    return TColor(r << 5, g << 5, b << 5,
//                  !(r && g && b)
//                    ? TColor::fullAlphaTransparency
//                    : TColor::fullAlphaOpacity);
//  return TColor(r << 5, g << 5, b << 5,
//                TColor::fullAlphaOpacity);
  return TColor((double)r * colorConvFactor, (double)g * colorConvFactor, (double)b * colorConvFactor,
                TColor::fullAlphaOpacity);
}

void MdColor::fromRawColor(int rawCol) {
  r = (rawCol & 0x000E) >> 1;
  g = (rawCol & 0x00E0) >> 5;
  b = (rawCol & 0x0E00) >> 9;
}

void MdColor::fromTColor(BlackT::TColor tColor) {
  r = tColor.r() >> 5;
  g = tColor.g() >> 5;
  b = tColor.b() >> 5;
}
  
void MdColor::read(BlackT::TStream& ifs) {
  fromRawColor(ifs.readu16be());
}

void MdColor::write(BlackT::TStream& ofs) const {
  ofs.writeu16be(rawColor());
}



}
