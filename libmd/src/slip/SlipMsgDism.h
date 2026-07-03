#pragma once


#include "slip/SlipSubString.h"
#include "slip/SlipMsgConsts.h"
#include "util/TStream.h"
#include "util/TThingyTable.h"
#include <string>
#include <vector>
#include <map>

namespace Md {


class SlipMsgDismEntry {
public:
//  SlipMsgDismEntry();
  
  enum Type {
    type_none,
    type_string,
    type_op,
    type_null,
    type_literalString
  };
  
  Type type;
  std::string content;
  int opNum;
  
  std::string getStringForm(const BlackT::TThingyTable& table,
      bool doScriptConversion = true,
      SlipMsgConsts::Font font = SlipMsgConsts::font_12x16,
      SlipMsgConsts::ShortKanaType shortKanaType
        = SlipMsgConsts::shortKanaType_hiragana,
      const BlackT::TThingyTable* table_1bsjis_hiragana = NULL,
      const BlackT::TThingyTable* table_1bsjis_katakana = NULL,
      const BlackT::TThingyTable* table_2bsjis_hiraganaToKatakana = NULL,
      const BlackT::TThingyTable* table_2bsjis_katakanaToHiragana = NULL) const;
  
protected:
  static BlackT::TThingyTable::MatchResult hiraganaToKatakana(
    BlackT::TStream& ifs,
    const BlackT::TThingyTable* table_2bsjis_hiraganaToKatakana);
};

typedef std::vector<SlipMsgDismEntry> SlipMsgDismEntryCollection;

class SlipMsgDism {
public:
  SlipMsgDism();
  
  enum DismMode {
    dismMode_full,
    dismMode_raw
  };
  
  enum MsgTypeMode {
    msgTypeMode_check,
    msgTypeMode_noCheck
  };
  
  enum MenuTypeMode {
    menuTypeMode_params,
    menuTypeMode_noParams
  };
  
//  void save(BlackT::TStream& ofs) const;
//  void load(BlackT::TStream& ifs);
  
  void dism(BlackT::TStream& ifs,
            const BlackT::TThingyTable& table);
  
  bool hasStringContent() const;
  void stripInitialNonStringContent();
  
  std::string getStringForm(const BlackT::TThingyTable& table,
                            bool noAutoLinebreak = true);
  
  SlipSubStringCollection getSplitStringForm(
    const BlackT::TThingyTable& table);
  
  int msgType;
  int msgTypeArg;
  int msgStartOffset;
  int msgContentStartOffset;
  int msgFirstStringStartOffset;
  int msgEndOffset;
  SlipMsgDismEntryCollection entries;
  
  bool doScriptConversion;
  SlipMsgConsts::Mode scriptMode;
  SlipMsgConsts::Font font;
  SlipMsgConsts::ShortKanaType shortKanaType;
  bool prepOp07Activated;
  SlipMsgConsts::Font oldFont;
  
  // lower case and katakana text
/*  const BlackT::TThingyTable* frontTable;
  // upper case and hiragana text
  const BlackT::TThingyTable* backTable;
  bool* usingFrontPage;*/
  
  const BlackT::TThingyTable* table_main;
/*  const BlackT::TThingyTable* table_12x16_raw;
  const BlackT::TThingyTable* table_8x8_raw;
  const BlackT::TThingyTable* table_8x16_raw;
  const BlackT::TThingyTable* table_12x16_prep;
  const BlackT::TThingyTable* table_8x8_prep;
  const BlackT::TThingyTable* table_8x16_prep;
  const BlackT::TThingyTable* table_1bsjis_hiragana;
  const BlackT::TThingyTable* table_1bsjis_katakana;
  const BlackT::TThingyTable* table_2bsjis_hiraganaToKatakana;
  const BlackT::TThingyTable* table_2bsjis_katakanaToHiragana;*/
protected:
  bool tryStringRead(BlackT::TStream& ifs,
                     const BlackT::TThingyTable& table,
                     std::string& dst);
  
  void generateNextSubStrings(
    const SlipMsgDismEntryCollection& input,
    SlipMsgDismEntryCollection::const_iterator& it,
    const BlackT::TThingyTable& table,
    SlipSubStringCollection& dst,
    int& lineNum,
    int& portraitNum);
  static void outputLinebreaks(SlipSubString& dst,
    const BlackT::TThingyTable& table, int count);
  static std::string getHexByte(BlackT::TStream& ifs);
  
  typedef std::vector<std::string> SymbolList;
  typedef std::vector<SymbolList> SymbolListSequence;
  
  // convert a disassembled literal sequence to encoded symbols
  static void reverseDismLiteralString(
    const std::string& src, const BlackT::TThingyTable& table,
    SymbolList& dstSymbolList);
  static void splitSymbolList(
    const SymbolList& src, std::string splitSym,
    SymbolListSequence& dst);
  static bool containsSymbol(
    const SymbolList& src, std::string sym);
  static bool containsNonWhitespace(
    const SymbolList& src, const BlackT::TThingyTable& table);
  
//  static void splitNametag(
//    const SymbolList& src, const BlackT::TThingyTable& table,
//    SymbolListSequence& dst, std::string splitSym, int tagSizeLimit = 8);

  const BlackT::TThingyTable* getTargetTable() const;
  void updateFontStateForOp(int opNum);
  void resetFontState();
};


}
