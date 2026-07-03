#pragma once


#include "util/TStream.h"
#include "util/TByte.h"
#include "util/SignednessType.h"
#include "util/EndiannessType.h"
#include <string>
#include <vector>
#include <unordered_map>

namespace BlackT {


struct TStringSearchAdvResult {
  struct Variable {
    enum Type {
      type_int
    };
    
    Type type;
    int valueInt;
    
    bool operator==(const Variable& other) const;
    bool operator!=(const Variable& other) const;
  };
  
  struct Label {
    int value;
  };
  
  int offset;
  int size;
  std::unordered_map<std::string, Variable> variables;
  std::unordered_map<std::string, Label> labels;
  
  int getVarInt(std::string name) const;
  int getLabel(std::string name) const;
};

typedef std::vector<TStringSearchAdvResult> TStringSearchAdvResultList;

struct TStringSearchAdvToken {
public:
  enum Type {
    type_literal,
    type_star,
    type_intVar,
    type_label
  };
  
  TStringSearchAdvToken();
  
  Type type;
  TByte value;
  // for capturing variables
  std::string name;
  int size;
  SignednessTypes::SignednessType sign;
  EndiannessTypes::EndiannessType endianness;
  
  bool operator==(const TStringSearchAdvToken& other) const;
  bool operator!=(const TStringSearchAdvToken& other) const;
  
  void parseVarSpec(std::string spec);
};

typedef std::vector<TStringSearchAdvToken> TStringSearchAdvTokenList;

class TStringSearchAdv {
public:
  // returns a list of matches for the specified search string,
  // starting at the current position in ifs
  static TStringSearchAdvResultList search(TStream& ifs, std::string searchStr);
  
  static TStringSearchAdvResult searchForUnique(
    TStream& ifs, std::string searchStr);
  
  static TStringSearchAdvResultList searchFullStream(
    TStream& ifs, std::string searchStr);
  
  static TStringSearchAdvResult searchFullStreamForUnique(
    TStream& ifs, std::string searchStr);
  
  // returns true if the content at the current position in ifs
  // matches the specified search string
  static bool checkString(
    TStream& ifs, std::string searchStr,
    TStringSearchAdvResult& pendingResult);
  
  // returns true if either of the given search strings is a
  // "matching subset" of the other (i.e. if a search for the
  // shorter string will also match any instance of the longer)
  static bool areMatchingSubsets(
    std::string searchStrA, std::string searchStrB);
  
protected:
  static TStringSearchAdvTokenList getSearchList(std::string searchStr);
  
  static bool check(TStream& ifs, const TStringSearchAdvTokenList& tokenList,
            TStringSearchAdvResult& pendingResult);
  
};


};

