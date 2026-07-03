#include "util/TStringSearchAdv.h"
#include "util/TStringConversion.h"
#include "util/TParse.h"
#include "util/TBufStream.h"
#include "exception/TGenericException.h"
#include <cctype>
#include <sstream>
#include <iostream>

namespace BlackT {


bool TStringSearchAdvResult::Variable::operator==(const Variable& other) const {
  if (type != other.type) return false;
  if ((type == type_int) && (valueInt != other.valueInt)) return false;
  
  return true;
}

bool TStringSearchAdvResult::Variable::operator!=(const Variable& other) const {
  return !(*this == other);
}

int TStringSearchAdvResult::getVarInt(std::string name) const {
  const Variable& result = variables.at(name);
  // TODO: should verify type here
  return result.valueInt;
}

int TStringSearchAdvResult::getLabel(std::string name) const {
  const Label& result = labels.at(name);
  return result.value;
}

TStringSearchAdvToken::TStringSearchAdvToken()
  : type(type_literal),
    value(0),
    name(""),
    size(1),
    sign(SignednessTypes::nosign),
    endianness(EndiannessTypes::big) { }
  
bool TStringSearchAdvToken::operator==(
    const TStringSearchAdvToken& other) const {
  if (this->type != other.type) return false;
  if ((this->type == type_literal)
      && (this->value != other.value))
    return false;
  if (this->type == type_intVar) {
    if ((name.compare(other.name) != 0)
        || (sign != other.sign)
        || (endianness != other.endianness)
        || (size != other.size)) {
      return false;
    }
  }
  
  return true;
}

bool TStringSearchAdvToken::operator!=(
    const TStringSearchAdvToken& other) const {
  return !(*this == other);
}

void TStringSearchAdvToken::parseVarSpec(std::string spec) {
  TBufStream ifs;
  ifs.writeString(spec);
  ifs.seek(0);
  
  // format:
  // <name,typeId> (no spaces allowed at any point)
  // typeId may be:
  // integer types:
  //   sint8
  //   sint16
  //   sint24
  //   sint32
  //   uint8
  //   uint16
  //   uint24
  //   uint32
  //   - any of the above may be followed by "be" or "le" to set endianness
  
  // TODO: this won't be adequate if non-integer types are added
  
  type = type_intVar;
  
  TParse::matchChar(ifs, '<');
  
  name = TParse::getUntilChars(ifs, ",");
//  TParse::matchChar(ifs, ',');
  
  if (TParse::checkChar(ifs, 's')) {
    TParse::matchChar(ifs, 's');
    sign = SignednessTypes::sign;
  }
  else if (TParse::checkChar(ifs, 'u')) {
    TParse::matchChar(ifs, 'u');
    sign = SignednessTypes::nosign;
  }
  else {
    throw TGenericException(T_SRCANDLINE,
                            "TStringSearchAdvToken::parseVarSpec()",
                            std::string("Invalid sign specifier: ")
                            + ifs.peek());
  }
  
  TParse::matchChar(ifs, 'i');
  TParse::matchChar(ifs, 'n');
  TParse::matchChar(ifs, 't');
  
//  if (TParse::checkChar(ifs, '>')) return;
  
  int sz = TParse::matchInt(ifs);
  switch (sz) {
  case 8:
  case 16:
  case 24:
  case 32:
    size = sz/8;
    break;
  default:
    throw TGenericException(T_SRCANDLINE,
                            "TStringSearchAdvToken::parseVarSpec()",
                            std::string("Invalid length specifier: ")
                            + TStringConversion::intToString(sz));
    break;
  }
  
  if (TParse::checkChar(ifs, '>')) return;
  
  if (TParse::checkChar(ifs, 'b')) {
    TParse::matchChar(ifs, 'b');
    TParse::matchChar(ifs, 'e');
    endianness = EndiannessTypes::big;
  }
  else if (TParse::checkChar(ifs, 'l')) {
    TParse::matchChar(ifs, 'l');
    TParse::matchChar(ifs, 'e');
    endianness = EndiannessTypes::little;
  }
  else {
    throw TGenericException(T_SRCANDLINE,
                            "TStringSearchAdvToken::parseVarSpec()",
                            std::string("Invalid endianness specifier"));
  }
  
  TParse::matchChar(ifs, '>');
}

TStringSearchAdvResultList TStringSearchAdv
    ::search(TStream& ifs, std::string searchStr) {
  TStringSearchAdvTokenList searchList
    = getSearchList(searchStr);
  
  TStringSearchAdvResultList results;
  
  while (!ifs.eof()) {
    int pos = ifs.tell();
    
    TStringSearchAdvResult result;
    if (check(ifs, searchList, result)) {
      result.offset = pos;
      result.size = ifs.tell() - pos;
      results.push_back(result);
    }
    
    ifs.seek(pos + 1);
  }
  
  return results;
}

TStringSearchAdvResult TStringSearchAdv
    ::searchForUnique(TStream& ifs, std::string searchStr) {
  TStringSearchAdvResultList results = search(ifs, searchStr);
  
  if (results.size() != 1) {
    throw TGenericException(T_SRCANDLINE,
                            "TStringSearchAdv::searchForUnique()",
                            "Did unique search with non-unique result");
  }
  
  return results[0];
}

TStringSearchAdvTokenList TStringSearchAdv
    ::getSearchList(std::string searchStr) {
  std::istringstream iss;
  iss.str(searchStr);
  
  TStringSearchAdvTokenList results;
  
  while (iss.good()) {
    std::string next;
    iss >> next;
    
    if (next.empty()) break;
    bool isAllWhitespace = true;
    for (unsigned int i = 0; i < next.size(); i++) {
      if (!isspace(next[i])) {
        isAllWhitespace = false;
        break;
      }
    }
    if (isAllWhitespace) break;
    
    if (next.compare("*") == 0) {
      TStringSearchAdvToken token;
      token.type = TStringSearchAdvToken::type_star;
      results.push_back(token);
      
//      std::cerr << "*" << std::endl;
    }
    // variable capture sequence
    else if (next[0] == '<') {
      TStringSearchAdvToken token;
      token.parseVarSpec(next);
      results.push_back(token);
    }
    // label
    else if (next[0] == ':') {
      TStringSearchAdvToken token;
      token.type = TStringSearchAdvToken::type_label;
      token.name = next.substr(1, std::string::npos);
      results.push_back(token);
    }
    // literal
    else {
      TStringSearchAdvToken token;
      token.type = TStringSearchAdvToken::type_literal;
      next = std::string("0x") + next;
      token.value = TStringConversion::stringToInt(next);
      results.push_back(token);
      
//      std::cerr << std::hex << (int)token.value << std::endl;
    }
  }
  
  return results;
}

bool TStringSearchAdv
    ::check(TStream& ifs, const TStringSearchAdvTokenList& tokenList,
            TStringSearchAdvResult& pendingResult) {
  if (ifs.remaining() < tokenList.size()) return false;
  
  for (TStringSearchAdvTokenList::const_iterator it = tokenList.cbegin();
       it != tokenList.cend();
       ++it) {
    switch (it->type) {
    case TStringSearchAdvToken::type_literal:
      if ((TByte)ifs.get() != it->value) return false;
      break;
    case TStringSearchAdvToken::type_star:
      ifs.get();
      break;
    case TStringSearchAdvToken::type_intVar:
    {
      if (ifs.remaining() < it->size) return false;
      int value = ifs.readInt(it->size, it->endianness, it->sign);
      TStringSearchAdvResult::Variable var;
      var.type = TStringSearchAdvResult::Variable::type_int;
      var.valueInt = value;
      
      // variables with the same name MUST match each other in all instances.
      // if they do not, this is considered a mismatch.
      // as an exception, the name "*" is special: it indicates an "anonymous"
      // variable whose value is parsed but ignored (mainly for notational
      // convenience).
      if (it->name.compare("*") != 0) {
        auto findIt = pendingResult.variables.find(it->name);
        if (findIt != pendingResult.variables.end()) {
          if (findIt->second != var) {
/*            throw TGenericException(T_SRCANDLINE,
                                    "TStringSearchAdv::check()",
                                    std::string("Variable mismatch: ")
                                    + "not all instances of variable '"
                                    + it->name
                                    + "' have identical values");*/
            return false;
          }
        }
        else {
          pendingResult.variables[it->name] = var;
        }
      }
      
    }
      break;
    case TStringSearchAdvToken::type_label:
    {
      TStringSearchAdvResult::Label label;
      label.value = ifs.tell();
      
      {
        auto findIt = pendingResult.labels.find(it->name);
        if (findIt != pendingResult.labels.end()) {
          throw TGenericException(T_SRCANDLINE,
                                  "TStringSearchAdv::check()",
                                  std::string("Multiply defined label: ")
                                  + it->name);
        }
      }
        
      pendingResult.labels[it->name] = label;
    }
      break;
    default:
      throw TGenericException(T_SRCANDLINE,
                              "TStringSearchAdv::check()",
                              "Unknown token type");
      break;
    }
  }
  
  return true;
}

TStringSearchAdvResultList TStringSearchAdv::searchFullStream(
    TStream& ifs, std::string searchStr) {
  ifs.seek(0);
  return search(ifs, searchStr);
}

TStringSearchAdvResult TStringSearchAdv::searchFullStreamForUnique(
    TStream& ifs, std::string searchStr) {
  ifs.seek(0);
  return searchForUnique(ifs, searchStr);
}

bool TStringSearchAdv::checkString(
    TStream& ifs, std::string searchStr,
    TStringSearchAdvResult& pendingResult) {
  TStringSearchAdvTokenList searchList
    = getSearchList(searchStr);
  return check(ifs, searchList, pendingResult);
}

bool TStringSearchAdv::areMatchingSubsets(
    std::string searchStrA, std::string searchStrB) {
  TStringSearchAdvTokenList searchListA = getSearchList(searchStrA);
  TStringSearchAdvTokenList searchListB = getSearchList(searchStrB);
  
  int searchLen = (searchListA.size() < searchListB.size())
    ? searchListA.size()
    : searchListB.size();
  for (int i = 0; i < searchLen; i++) {
    if ((searchListA[i].type == TStringSearchAdvToken::type_star)
        || (searchListB[i].type == TStringSearchAdvToken::type_star))
      continue;
    
    if (searchListA[i] != searchListB[i]) return false;
  }
  
  return true;
}


};
