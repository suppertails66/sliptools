#include "slip/SlipMsgConstsRaw.h"
#include "slip/SlipMsgDismException.h"
#include "util/TStringConversion.h"
#include "util/TBufStream.h"
#include "util/TParse.h"
#include <iostream>

using namespace BlackT;

namespace Md {


int SlipMsgConstsRaw::getOpArgsSize(int opcode) {
//  if ((opcode < opcodeBase) || (opcode >= opcodeRangeEnd)) {
  if (!isOp(opcode)) {
    throw SlipMsgDismException(T_SRCANDLINE,
                                "SlipMsgConstsRaw::getOpArgsSize()",
                                std::string("invalid opcode: ")
                                  + TStringConversion::intToString(opcode,
                                      TStringConversion::baseHex));
  }

  switch (opcode) {
  case transOp_setFont:
    return 1;
    break;
  default:
    return 0;
    break;
  }
}

int SlipMsgConstsRaw::numDismPreOpLinebreaks(int opcode) {
  if (!isOp(opcode)) {
    throw SlipMsgDismException(T_SRCANDLINE,
                                "SlipMsgConstsRaw::getOpArgsSize()",
                                std::string("invalid opcode: ")
                                  + TStringConversion::intToString(opcode,
                                      TStringConversion::baseHex));
  }
  
  switch (opcode) {
  default:
    return 0;
    break;
  }
}

int SlipMsgConstsRaw::numDismPostOpLinebreaks(int opcode) {
  if (!isOp(opcode)) {
    throw SlipMsgDismException(T_SRCANDLINE,
                                "SlipMsgConstsRaw::getOpArgsSize()",
                                std::string("invalid opcode: ")
                                  + TStringConversion::intToString(opcode,
                                      TStringConversion::baseHex));
  }
  
  switch (opcode) {
  case opcode_br:
  case transOp_br4px:
    return 1;
    break;
  case opcode_wait:
  case transOp_wait:
    return 2;
    break;
  default:
    return 0;
    break;
  }
}

bool SlipMsgConstsRaw::isOp(int opcode) {
  // FIXME: these are of course valid ascii symbols, so this probably breaks
  // something somewhere. most likely a lot of things.
  if ((opcode == opcode_wait) || (opcode == opcode_space4px)) return true;
  if ((opcode == transOp_setFont_std)
      || (opcode == transOp_setFont_stdItalic)
      || (opcode == transOp_setFont_stdNarrow)) return true;
  if ((opcode >= opcodeBase) && (opcode < opcodeRangeEnd)) return true;
  
  return false;
}

bool SlipMsgConstsRaw::isInlineableOp(int opcode) {
  switch (opcode) {
  case opcode_br:
    return true;
  case opcode_wait:
  case transOp_wait:
    return true;
  case opcode_space4px:
  case transOp_br4px:
    return true;
  // HACK: a 0x09 is found in some invalid strings (see e.g. E002_str_0x1180)
  // that seem to have been included by mistake.
  // mark as inlineable so these aren't used to split strings (we don't want
  // to included the 0x09 in the output automatically).
  case 0x09:
    return true;
  default:
    return false;
    break;
  }
}


}
