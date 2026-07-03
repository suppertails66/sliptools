#include "slip/SlipMsgConsts.h"
#include "slip/SlipMsgConstsRaw.h"
#include "slip/SlipMsgDismException.h"
#include "util/TStringConversion.h"
#include "util/TBufStream.h"
#include "util/TParse.h"
#include "exception/TGenericException.h"
#include <iostream>

using namespace BlackT;

namespace Md {


int SlipMsgConsts::getOpArgsSize(Mode mode, int opcode) {
  switch (mode) {
  case mode_raw:
    return SlipMsgConstsRaw::getOpArgsSize(opcode);
    break;
//  case mode_prep:
//    return SlipMsgConstsPrep::getOpArgsSize(opcode);
//    break;
  case mode_scene:
    // HACK: we just need this so slip_scriptbuild's dictionary compressor
    // can handle linebreaks correctly, so always return 0
    return 0;
    break;
  default:
    throw SlipMsgDismException(T_SRCANDLINE,
                                "SlipMsgConsts::getOpArgsSize()",
                                std::string("invalid mode: ")
                                  + TStringConversion::intToString(mode,
                                      TStringConversion::baseHex));
    break;
  }
}

int SlipMsgConsts::numDismPreOpLinebreaks(Mode mode, int opcode) {
  switch (mode) {
  case mode_raw:
    return SlipMsgConstsRaw::numDismPreOpLinebreaks(opcode);
    break;
  default:
    throw SlipMsgDismException(T_SRCANDLINE,
                                "SlipMsgConsts::numDismPreOpLinebreaks()",
                                std::string("invalid mode: ")
                                  + TStringConversion::intToString(mode,
                                      TStringConversion::baseHex));
    break;
  }
}

int SlipMsgConsts::numDismPostOpLinebreaks(Mode mode, int opcode) {
  switch (mode) {
  case mode_raw:
    return SlipMsgConstsRaw::numDismPostOpLinebreaks(opcode);
    break;
  default:
    throw SlipMsgDismException(T_SRCANDLINE,
                                "SlipMsgConsts::numDismPostOpLinebreaks()",
                                std::string("invalid mode: ")
                                  + TStringConversion::intToString(mode,
                                      TStringConversion::baseHex));
    break;
  }
}

bool SlipMsgConsts::isOp(Mode mode, int opcode) {
  switch (mode) {
  case mode_raw:
    return SlipMsgConstsRaw::isOp(opcode);
    break;
  case mode_scene:
    // HACK
    return (opcode < 0x20);
    break;
  default:
    throw SlipMsgDismException(T_SRCANDLINE,
                                "SlipMsgConsts::isOp()",
                                std::string("invalid mode: ")
                                  + TStringConversion::intToString(mode,
                                      TStringConversion::baseHex));
    break;
  }
}

bool SlipMsgConsts::isInlineableOp(Mode mode, int opcode) {
  switch (mode) {
  case mode_raw:
    return SlipMsgConstsRaw::isInlineableOp(opcode);
    break;
  default:
    throw SlipMsgDismException(T_SRCANDLINE,
                                "SlipMsgConsts::isInlineableOp()",
                                std::string("invalid mode: ")
                                  + TStringConversion::intToString(mode,
                                      TStringConversion::baseHex));
    break;
  }
}

SlipMsgConsts::Mode SlipMsgConsts::modeNameToValue(std::string name) {
  if (name.compare("raw") == 0) return mode_raw;
  else if (name.compare("scene") == 0) return mode_scene;
  else {
    throw TGenericException(T_SRCANDLINE,
                            "SlipMsgConsts::modeNameToValue()",
                            std::string("Invalid mode name: ")
                              + name);
  }
  
  return mode_raw;
}

/*std::vector<int> SlipMsgConsts::getSceneBlockIds() {
  int temp[] = {
    0x20, 0x23, 0x25, 0x27, 0x28, 0x2A, 0x2E, 0x31, 0x34,0x37, 0x3A, 0x3F, 0x40,
    0x41, 0x44, 0x47, 0x49, 0x4A
    };
  return std::vector<int>(
    temp, temp + (sizeof(temp) / sizeof(int))
    );
}

std::vector<int> SlipMsgConsts::getSceneRsrcBlockIds() {
  int temp[] = {
    0x21, 0x22, 0x26, 0x29, 0x2B, 0x2C, 0x2D, 0x2F, 0x30, 0x32, 0x33, 0x35,
    0x36, 0x38, 0x39, 0x3C, 0x3D, 0x3E, 0x42, 0x43, 0x45, 0x46, 0x48
    };
  return std::vector<int>(
    temp, temp + (sizeof(temp) / sizeof(int))
    );
}*/

int SlipMsgConsts::getFileLoadAddr(std::string name) {
  int result = 0x200000;
  
  // TODO: anything else that matters
  if (name.compare("BIOS") == 0) {
    result = 0xFFFF0600;
  }
  else if ((name[0] == 'P')
          || (name.compare("TITL") == 0)) {
    result = 0xFFFF4000;
  }
  else if ((name[0] == 'M')) {
    result = 0x18000;
  }
/*  else {
    throw TGenericException(T_SRCANDLINE,
                            "SlipMsgConsts::getFileLoadAddr()",
                            std::string("Unknown filename: ")
                            + name);
  }*/
  
  return result;
}

std::string SlipMsgConsts::getMapIdString(int index) {
  std::string result = TStringConversion::intToString(index);
  while (result.size() < 3) result = std::string("0") + result;
  return result;
}

std::string SlipMsgConsts::getTalkIdString(int index) {
  std::string result = TStringConversion::intToString(index + 1);
  while (result.size() < 3) result = std::string("0") + result;
  return result;
}




}
