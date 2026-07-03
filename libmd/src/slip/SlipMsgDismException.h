#ifndef SLIPMSGDISMEXCEPTION_H
#define SLIPMSGDISMEXCEPTION_H


#include "exception/TException.h"
#include <exception>
#include <string>

namespace Md {


class SlipMsgDismException : public BlackT::TException {
public:
  
  SlipMsgDismException();
  
  SlipMsgDismException(const char* nameOfSourceFile__,
                              int lineNum__,
                              const std::string& source__);
  
  SlipMsgDismException(const char* nameOfSourceFile__,
                              int lineNum__,
                              const std::string& source__,
                              const std::string& problem__);
  
  std::string problem() const;
  
protected:
  
  std::string problem_;
  
};


}


#endif
