#include "slip/SlipMsgDismException.h"

using namespace BlackT;

namespace Md {


SlipMsgDismException::SlipMsgDismException()
  : TException() { };

SlipMsgDismException::SlipMsgDismException(
    const char* nameOfSourceFile__,
    int lineNum__,
    const std::string& source__)
  : TException(nameOfSourceFile__,
               lineNum__,
               source__) { };

SlipMsgDismException::SlipMsgDismException(
    const char* nameOfSourceFile__,
    int lineNum__,
    const std::string& source__,
    const std::string& problem__)
  : TException(nameOfSourceFile__,
               lineNum__,
               source__),
    problem_(problem__) { };

std::string SlipMsgDismException::problem() const {
  return problem_;
}


} 
