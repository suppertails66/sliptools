#include "slip/SlipSubString.h"
#include "slip/SlipMsgConsts.h"
#include "util/TStringConversion.h"
#include "util/TBufStream.h"
#include "util/TParse.h"
#include "util/TSjis.h"
#include "exception/TGenericException.h"
#include <iostream>

using namespace BlackT;

namespace Md {


SlipSubString::SlipSubString()
  : visible(false),
    portrait(-1) { }


}
