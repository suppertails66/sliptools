#pragma once


#include "util/TStream.h"
#include <string>
#include <vector>
#include <map>

namespace Md {


class SlipMsgConstsRaw {
public:
  const static int opcodeBase = 0x00;
  const static int opcodeRangeEnd = 0x20;
  
  // cf. game_82_bank71
  
  // no params
  const static int opcode_end = 0x00;
  const static int opcode_br = 0x0D;
  // only apply to non-system text
  const static int opcode_wait = 0x40;
  const static int opcode_space4px = 0x5F;
  const static int transOp_wait = 0x0B;
  const static int transOp_br4px = 0x0C;
  const static int transOp_overwriteMode = 0x0E;
  const static int transOp_resetX = 0x0F;
  const static int transOp_setFont = 0x10;
  const static int transOp_setFont_std = 0x1000;
  const static int transOp_setFont_stdItalic = 0x1001;
  const static int transOp_setFont_stdNarrow = 0x1002;
  
  static int getOpArgsSize(int opcode);
  static int numDismPreOpLinebreaks(int opcode);
  static int numDismPostOpLinebreaks(int opcode);
  static bool isOp(int opcode);
  static bool isInlineableOp(int opcode);
protected:
  
};


}
