#include "slip/SlipScriptGenStream.h"
#include "slip/SlipTranslationSheet.h"
#include "slip/SlipMsgConsts.h"
#include "util/TBufStream.h"
#include "util/TIfstream.h"
#include "util/TOfstream.h"
#include "util/TGraphic.h"
#include "util/TStringConversion.h"
#include "util/TPngConversion.h"
#include "util/TCsv.h"
#include "util/TSoundFile.h"
#include "util/TFileManip.h"
#include "util/TFreeSpace.h"
#include <string>
#include <iostream>
#include <fstream>

using namespace std;
using namespace BlackT;
using namespace Md;

TThingyTable tableStd;

std::string getNumStr(int num) {
  std::string str = TStringConversion::intToString(num);
  while (str.size() < 2) str = string("0") + str;
  return str;
}

std::string getHexByteNumStr(int num) {
  std::string str = TStringConversion::intToString(num,
    TStringConversion::baseHex).substr(2, string::npos);
  while (str.size() < 2) str = string("0") + str;
  return string("$") + str;
}

std::string getHexWordNumStr(int num) {
  std::string str = TStringConversion::intToString(num,
    TStringConversion::baseHex).substr(2, string::npos);
  while (str.size() < 4) str = string("0") + str;
  return string("$") + str;
}

void addGenericString(TStream& src, int offset, SlipScriptGenStream& dst,
                    TThingyTable& table,
                    std::string name = "") {
  src.seek(offset);
  dst.addGenericString(src, table, name);
}

void addGenericSeqStrings(TStream& src, int offset, int count,
                    SlipScriptGenStream& dst,
                    TThingyTable& table,
                    std::string name = "") {
  src.seek(offset);
  for (int i = 0; i < count; i++) {
//    std::cerr << i << std::endl;
    dst.addGenericString(src, table, name);
  }
}

void addStringTable(TBufStream& ifs, int startPos, int endPos,
    std::string idPrefix,
    SlipScriptGenStream& dst) {
  ifs.seek(startPos);
  while (ifs.tell() < endPos) {
    dst.addScriptString(ifs, tableStd,
      idPrefix
      + TStringConversion::intToString(ifs.tell(),
        TStringConversion::baseHex));
  }
}

void addMap(int mapId, SlipScriptGenStream& dst) {
//  std::cout << "dumping map " << mapId << std::endl;
  
  std::string idStr = SlipMsgConsts::getMapIdString(mapId);
  std::string eventFileBase = std::string("E") + idStr;

  std::cout << "dumping map " << mapId << " (" << eventFileBase << ")" << std::endl;
  
  dst.addSetChapter(std::string("map_") + idStr + "_event",
    std::string("Map ") + idStr + " event text");
  
  dst.addSetRegion(eventFileBase);
  
  TBufStream eventIfs;
  eventIfs.open((std::string("disc/files/") + eventFileBase + ".").c_str());
  
  {
//    dst.addSetPage(std::string("map_") + idStr + "_event",
//      std::string("Map ") + idStr + " event text");
    
    eventIfs.seek(0x2A);
    int strTablePtr = eventIfs.readu32be();
    int strTableOffset = strTablePtr - 0x200000;
    if ((strTableOffset < 0) || (strTableOffset >= eventIfs.size())) {
      throw TGenericException(T_SRCANDLINE,
                              "addMap()",
                              "bad event string table pointer");
    }
    
    eventIfs.seek(strTableOffset);
    int indexEnd = 0xFFFFFF;
    int lastStringStart = 0;
    while (eventIfs.tell() < indexEnd) {
      int next = eventIfs.readu32be() - 0x200000;
      if (next < 0) {
        throw TGenericException(T_SRCANDLINE,
                                "addMap()",
                                "bad entry in event string table index");
      }
      
      if (next < indexEnd) indexEnd = next;
      if (next > lastStringStart) lastStringStart = next;
    }
    
    while (eventIfs.tell() <= lastStringStart) {
//      std::cerr << std::hex << eventIfs.tell() << std::endl;
      dst.addScriptString(eventIfs, tableStd,
        eventFileBase + "_str_"
        + TStringConversion::intToString(eventIfs.tell(),
          TStringConversion::baseHex));
    }
  }
}

void addMapProg(int mapId, SlipScriptGenStream& dst) {
  std::string idStr = SlipMsgConsts::getMapIdString(mapId);
  std::string progFileBase = std::string("P") + idStr;

  std::cout << "dumping map " << mapId << " prog (" << progFileBase << ")" << std::endl;
  
  dst.addSetChapter(std::string("map_") + idStr + "_prog",
    std::string("Map ") + idStr + " prog text");
  
  dst.addSetRegion(progFileBase);
  
  TBufStream progIfs;
  progIfs.open((std::string("disc/files/") + progFileBase + ".").c_str());
  
  {
//    dst.addSetPage(std::string("map_") + idStr + "_prog_items",
//      std::string("Map ") + idStr + " item names");
    dst.addComment(std::string("Map ") + idStr + " item names");
    
    progIfs.seek(0x6B2A);
    while (progIfs.tell() < 0x6B6B) {
      dst.addScriptString(progIfs, tableStd,
        progFileBase + "_str_"
        + TStringConversion::intToString(progIfs.tell(),
          TStringConversion::baseHex));
      // skip item id?
      progIfs.readu8();
      progIfs.readu16be();
    }
  }
  
  {
//    dst.addSetPage(std::string("map_") + idStr + "_prog_item_desc",
//      std::string("Map ") + idStr + " item descriptions");
    dst.addComment(std::string("Map ") + idStr + " item descriptions");
    
    progIfs.seek(0x6B7C);
    while (progIfs.tell() < 0x6DFB) {
      dst.addScriptString(progIfs, tableStd,
        progFileBase + "_str_"
        + TStringConversion::intToString(progIfs.tell(),
          TStringConversion::baseHex));
    }
  }
  
  {
//    dst.addSetPage(std::string("map_") + idStr + "_prog_spell",
//      std::string("Map ") + idStr + " spell names");
    dst.addComment(std::string("Map ") + idStr + " spell names");
    
    progIfs.seek(0x6E24);
    while (progIfs.tell() < 0x6E8F) {
      dst.addScriptString(progIfs, tableStd,
        progFileBase + "_str_"
        + TStringConversion::intToString(progIfs.tell(),
          TStringConversion::baseHex));
      // skip
      progIfs.readu32be();
    }
  }
  
  {
//    dst.addSetPage(std::string("map_") + idStr + "_prog_system",
//      std::string("Map ") + idStr + " system messages");
    dst.addComment(std::string("Map ") + idStr + " system messages");
    
    progIfs.seek(0x7836);
    while (progIfs.tell() < 0x7A6E) {
      while (progIfs.peek() == 0) progIfs.get();
      dst.addScriptString(progIfs, tableStd,
        progFileBase + "_str_"
        + TStringConversion::intToString(progIfs.tell(),
          TStringConversion::baseHex));
    }
  }
  
  {
//    dst.addSetPage(std::string("map_") + idStr + "_prog_hint",
//      std::string("Map ") + idStr + " hint messages");
    dst.addComment(std::string("Map ") + idStr + " hint messages");
    
    progIfs.seek(0x7B6E);
    while (progIfs.tell() < 0x8633) {
      dst.addScriptString(progIfs, tableStd,
        progFileBase + "_str_"
        + TStringConversion::intToString(progIfs.tell(),
          TStringConversion::baseHex));
    }
  }
}

void addTalk(int talkId, SlipScriptGenStream& dst) {
  std::string idStr = SlipMsgConsts::getTalkIdString(talkId);
  std::string talkFileBase = std::string("T") + idStr;
  
  // screw it, this is just going to be trouble
  ++talkId;
  
  std::cout << "dumping talk " << talkId << " (" << talkFileBase << ")" << std::endl;
  
  TBufStream talkIfs;
  talkIfs.open((std::string("disc/files/") + talkFileBase + ".").c_str());
  
  dst.addSetChapter(std::string("talk_") + idStr,
    std::string("Talk ") + idStr + " text");
  
  dst.addSetRegion(talkFileBase);
  
//  dst.addSetPage(std::string("talk_") + idStr + "_dlog",
//    std::string("Talk ") + idStr + " dialogue");
  dst.addComment(std::string("Talk ") + idStr + " dialogue");
  
  talkIfs.seek(0x1362);
  int strDataStartOffset = talkIfs.readu32be() - 0x200000;
  talkIfs.seek(0xBAE);
  int strDataEndOffset = talkIfs.reads16be() + 0xBAE;
  
  // manual corrections where the initial talkscript is not in the typical format
  if (talkId == 19+1) { // T020
    strDataStartOffset = 0x14A0;
  }
  else if (talkId == 36+1) { // T037
    strDataStartOffset = 0x14B6;
  }
  else if (talkId == 71) {
    strDataStartOffset = 0x14A0;
  }
  else if (talkId == 77+1) { // T078
    strDataStartOffset = 0x146A;
  }
  else if (talkId == 83+1) { // T084
    strDataStartOffset = 0x14C6;
  }
  
//  std::cerr << std::hex << strDataStartOffset << " " << strDataEndOffset << std::endl;
  
  talkIfs.seek(strDataStartOffset);
    
  while (talkIfs.tell() < strDataEndOffset) {
//    std::cerr << std::hex << talkIfs.tell() << std::endl;
    dst.addScriptString(talkIfs, tableStd,
      talkFileBase + "_str_"
      + TStringConversion::intToString(talkIfs.tell(),
        TStringConversion::baseHex));
  }
  
//  dst.addSetPage(std::string("talk_") + idStr + "_system",
//    std::string("Talk ") + idStr + " system text");
  dst.addComment(std::string("Talk ") + idStr + " system text");
  
  talkIfs.seek(0x700);
  while (talkIfs.tell() < 0x776) {
//    std::cerr << std::hex << talkIfs.tell() << std::endl;
    dst.addScriptString(talkIfs, tableStd,
      talkFileBase + "_str_"
      + TStringConversion::intToString(talkIfs.tell(),
        TStringConversion::baseHex));
  }
}



int main(int argc, char* argv[]) {
  TFileManip::createDirectory("script/orig");
  TFileManip::createDirectory("rsrc_raw/orig");
  TFileManip::createDirectory("rsrc_raw/orig/maps");
  
  tableStd.readUtf8("table/orig/slip.tbl");
  
  SlipTranslationSheet sheetAll;
  SlipScriptGenStream streamAll;
  
  streamAll.addAddFont("std", "slip.tbl");
  streamAll.addAddFont("std_italic", "slip.tbl");
  streamAll.addAddFont("std_narrow", "slip.tbl");
  streamAll.addAddFont("scene", "slip_scene.tbl");
  streamAll.addAddFont("mini", "slip_mini.tbl");
  streamAll.addAddFont("cred", "slip_mini.tbl");
  
  streamAll.addSetFont("std");
  streamAll.addSetSize(144, 4);
  
  //=============================================
  // LOAD
  //=============================================
  
  streamAll.addSetBook("load", "LOAD text");
  streamAll.addSetMetaRegion("load");
  streamAll.addSetRegion("LOAD");
  
  {
//    streamAll.addSetChapter("LOAD_table1", "LOAD: string table 1");
    
    TBufStream ifs;
    ifs.open("disc/files/LOAD.");
    addStringTable(ifs, 0xFE8, 0x1125, "LOAD_str_", streamAll);
    // digit conversion table
    for (int i = 0; i < 10; i++) {
      addStringTable(ifs, 0x18E8 + (i * 4), 0x18E8 + (i * 4) + 3, "LOAD_str_", streamAll);
    }
  }
  
  //=============================================
  // CLAS
  //=============================================
  
  streamAll.addSetBook("clas", "CLAS text");
  streamAll.addSetMetaRegion("clas");
  streamAll.addSetRegion("CLAS");
  
  {
//    streamAll.addSetChapter("CLAS_table1", "CLAS: string table 1");
    
    TBufStream ifs;
    ifs.open("disc/files/CLAS.");
    addStringTable(ifs, 0x54A, 0x5B0, "CLAS_str_", streamAll);
    addStringTable(ifs, 0x66A, 0xD91, "CLAS_str_", streamAll);
    // digit conversion table
    for (int i = 0; i < 10; i++) {
      addStringTable(ifs, 0x1572 + (i * 4), 0x1572 + (i * 4) + 3, "CLAS_str_", streamAll);
    }
  }
  
  //=============================================
  // ROOM
  //=============================================
  
  streamAll.addSetBook("room", "ROOM text");
  streamAll.addSetMetaRegion("room");
  streamAll.addSetRegion("ROOM");
  
  {
//    streamAll.addSetChapter("ROOM_table1", "ROOM: string table 1");
    
    TBufStream ifs;
    ifs.open("disc/files/ROOM.");
    addStringTable(ifs, 0x54A, 0x5B0, "ROOM_str_", streamAll);
    addStringTable(ifs, 0x1358, 0x18B1, "ROOM_str_", streamAll);
    addStringTable(ifs, 0x18CA, 0x1900, "ROOM_str_", streamAll);
    // digit conversion table
    for (int i = 0; i < 10; i++) {
      addStringTable(ifs, 0x20E0 + (i * 4), 0x20E0 + (i * 4) + 3, "ROOM_str_", streamAll);
    }
  }
  
  //=============================================
  // maps
  //=============================================
  
  streamAll.addSetBook("maps", "Map text");
  streamAll.addSetMetaRegion("maps");
  
  streamAll.addGenericLine("#SETMODE(\"raw\")");
  
  for (int i = 0; i < SlipMsgConsts::numMaps; i++) {
    addMap(i, streamAll);
  }
  
  for (int i = 0; i < SlipMsgConsts::numMaps; i++) {
    addMapProg(i, streamAll);
  }
  
  //=============================================
  // talks
  //=============================================
  
  streamAll.addSetBook("talk", "Talk text");
  streamAll.addSetMetaRegion("talk");
  
//  streamAll.addGenericLine("#SETMODE(\"raw\")");
  streamAll.addSetFont("std");
  
  for (int i = 0; i < SlipMsgConsts::numTalks; i++) {
    addTalk(i, streamAll);
  }
  
  //=============================================
  // battles
  //=============================================
  
  streamAll.addSetBook("battle", "Battle text");
  streamAll.addSetMetaRegion("battle");
  
  {
    streamAll.addSetChapter("battle_SMP0", "Battle text: SMP0");
    streamAll.addSetRegion("SMP0");
    
    TBufStream ifs;
    ifs.open("disc/files/SMP0.");
    addStringTable(ifs, 0xAD7A, 0xB4B5, "SMP0_str_", streamAll);
  }
  
  {
    streamAll.addSetChapter("battle_smp1", "Battle text: SMP1");
    streamAll.addSetRegion("SMP1");
    
    TBufStream ifs;
    ifs.open("disc/files/SMP1.");
    addStringTable(ifs, 0xEBB4, 0xF290, "SMP1_str_", streamAll);
  }
  
  {
    streamAll.addSetChapter("battle_smp2", "Battle text: SMP2");
    streamAll.addSetRegion("SMP2");
    
    TBufStream ifs;
    ifs.open("disc/files/SMP2.");
    addStringTable(ifs, 0xC566, 0xCA91, "SMP2_str_", streamAll);
  }
  
  {
    streamAll.addSetChapter("battle_smp3", "Battle text: SMP3");
    streamAll.addSetRegion("SMP3");
    
    TBufStream ifs;
    ifs.open("disc/files/SMP3.");
    addStringTable(ifs, 0x1D6A, 0x1D82, "SMP3_str_", streamAll);
    addStringTable(ifs, 0x7ABC, 0x7E14, "SMP3_str_", streamAll);
  }
  
  // additional strings for translation
  
  {
    streamAll.addSetChapter("battle_new", "Battle text: New for translation");
//    streamAll.addSetRegion("battle_new");
    
    streamAll.addSetPage("battle_new_spellabbrev", "Battle text: Spell names for menu");
    streamAll.addSetRegion("battle_new_spellabbrev");
    streamAll.addSetSize(60, 1);
    streamAll.addSetFailOnBoxOverflow(true);
    streamAll.addPlaceholderStringSet(std::string("battle_spellabbrev")
      , 32, false);
    
    streamAll.addSetPage("battle_new_misc", "Battle text: New misc");
    streamAll.addSetRegion("battle_new_misc");
    streamAll.addSetSize(144, 4);
    
    streamAll.addPlaceholderStringSet(std::string("battle_exclamation")
      , 1, false);
    streamAll.addPlaceholderStringSet(std::string("battle_clearline")
      , 1, false);
    streamAll.addPlaceholderStringSet(std::string("battle_castNoChar")
      , 1, false);
  }
  
  // reset to normal params
  streamAll.addSetFont("std");
  streamAll.addSetSize(144, 4);
  streamAll.addSetFailOnBoxOverflow(false);
  
  //=============================================
  // subtitle placeholders
  //=============================================
  
  streamAll.addSetBook("subtitle", "Subtitles");
  streamAll.addSetMetaRegion("subtitle");
  
//  streamAll.addSetSize(224, 2);
//  streamAll.addSetSize(240, 2);
//  streamAll.addGenericLine("#SETFAILONBOXOVERFLOW(1)");
  streamAll.addSetFailOnBoxOverflow(true);
  streamAll.addSetFont("scene");
  
  streamAll.addSetChapter(std::string("subtitle-scene"),
    std::string("Scene subtitles"));
  
  streamAll.addSetSize(240, 4);
  
  streamAll.addSetPage(std::string("subtitle-op02"),
    std::string("Opening subtitles"));
  streamAll.addSetRegion(std::string("op02"));
  streamAll.addSetRegionProp("uncompressible", "1");
  streamAll.addPlaceholderStringSet(std::string("op02-sub")
    , 64, true);
    
  for (int i = 0; i < 9; i++) {
    std::string name = std::string("v00")
      + TStringConversion::intToString(i);
    
    streamAll.addSetPage(std::string("subtitle-") + name,
      std::string("Scene subtitles: ") + name);
    streamAll.addSetRegion(std::string(name));
    streamAll.addSetRegionProp("uncompressible", "1");
    streamAll.addPlaceholderStringSet(std::string(name) + "-sub"
      , 64, true);
  }
  
  //=============================================
  // ed credits
  //=============================================
  
  streamAll.addSetBook("ed_credits", "ED credits");
  streamAll.addSetMetaRegion("ed_credits");
  streamAll.addSetRegion("ed_credits");
  
  streamAll.addSetFailOnBoxOverflow(false);
  streamAll.addSetFont("cred");
  
  streamAll.addSetSize(-1, -1);
  
  for (int i = 0; i < 30; i++) {
    std::string str;
    
    switch (i) {
    // page 0
    case 0: str = "メインプログラム"; break;
    case 1: str = "大竹智"; break;
    // page 1
    case 2: str = "ビジュアルプログラム"; break;
    case 3: str = "佐野浩章"; break;
    case 4: str = "バトルプログラム"; break;
    case 5: str = "陶山博明"; break;
    // page 2
    case 6: str = "キャラクターデザイン"; break;
    case 7: str = "木下崇"; break;
    case 8: str = "サブキャラクターデザイン"; break;
    case 9: str = "斉藤公明"; break;
    // page 3
    case 10: str = "背景グラフィックデザイン"; break;
    case 11: str = "三和重夫"; break;
    case 12: str = "画面設計デザイン"; break;
    case 13: str = "原弘幸"; break;
    // page 4
    case 14: str = "グラフィックデザイン"; break;
    case 15: str = "川和千鶴"; break;
    case 16: str = "協力　牙一族"; break;
    case 17: str = ""; break;
    // page 5
    case 18: str = "サウンドプロデュース"; break;
    case 19: str = "梅津貴陽"; break;
    // page 6
    case 20: str = "プロデュース　小川史生"; break;
    case 21: str = ""; break;
    case 22: str = "原作"; break;
    case 23: str = "監督"; break;
    case 24: str = "遠藤正二郎"; break;
    // page 7
    case 25: str = "制作　ＲＩＯＴ日本テレネット"; break;
    case 26: str = ""; break;
    case 27: str = ""; break;
    case 28: str = ""; break;
    case 29: str = ""; break;
    default:
      break;
    }
    
//    if (!str.empty()) {
      std::string id = std::string("ed_credits-")
        + TStringConversion::intToString(i);
      std::map<std::string, std::string> propertyMap;
      propertyMap["noTerminator"] = "1";
      streamAll.addString(str, 0, 0, id, propertyMap);
//    }
  }
  
  //=============================================
  // credits
  //=============================================
  
  streamAll.addSetBook("credits", "Credits");
  streamAll.addSetMetaRegion("credits");
  streamAll.addSetRegion("credits");
  
  streamAll.addSetFailOnBoxOverflow(false);
  streamAll.addSetFont("mini");
  
//  streamAll.addSetChapter(std::string("subtitle-scene"),
//    std::string("Scene subtitles"));
  
  streamAll.addSetSize(240, -1);
  
  for (int i = 0; i < 260; i++) {
    std::string str;
    
    switch (i) {
    // page 0
    case 0: str = "キャラクターデザイン"; break;
    case 1: str = "木下❝パスワード５（笑）❞崇"; break;
    case 2: str = "仕事中のＢＧＭ 布袋寅泰　ミニストリー"; break;
    case 3: str = "ジグジグ・スパトニック　ＢＯ０ＷＹ"; break;
    case 4: str = "ジーザス・ジョーンズ デッド・ケネディーズ"; break;
    case 5: str = "ビアフラwithノーミンズノー　ｅｔｃ・・・"; break;
    case 6: str = ""; break;
    case 7: str = ""; break;
    case 8: str = ""; break;
    case 9: str = ""; break;
    // page 1
    case 10: str = "流れのプログラマ"; break;
    case 11: str = "大竹リップ♡"; break;
    case 12: str = ""; break;
    case 13: str = ""; break;
    case 14: str = ""; break;
    case 15: str = ""; break;
    case 16: str = ""; break;
    case 17: str = ""; break;
    case 18: str = ""; break;
    case 19: str = ""; break;
    // page 2
    case 20: str = "おたすけマン"; break;
    case 21: str = "ＦｏＺｏえもん"; break;
    case 22: str = "あそび人"; break;
    case 23: str = "ＳＹＭ"; break;
    case 24: str = "オムタ モモコブラIIスペシャル"; break;
    case 25: str = "（ドアは静かに）"; break;
    case 26: str = ""; break;
    case 27: str = ""; break;
    case 28: str = ""; break;
    case 29: str = ""; break;
    // page 3
    case 30: str = "ＨＡＮＡＫＵＳＯ"; break;
    case 31: str = "シュビビビ"; break;
    case 32: str = "王様"; break;
    case 33: str = "ＫＩＮＧ　Ｈａｒａ"; break;
    case 34: str = "Ｍａｇｉｃｉａｎ　ｏｆ　Ｄｏｔ（自称）"; break;
    case 35: str = "Ｐａｐｉａｋｉ．ｓ．Ｒｉｃｅ"; break;
    case 36: str = ""; break;
    case 37: str = ""; break;
    case 38: str = ""; break;
    case 39: str = ""; break;
    // page 4
    case 40: str = "牙一族１号"; break;
    case 41: str = "Ｏマシーン改"; break;
    case 42: str = "牙一族２号"; break;
    case 43: str = "Ｂ犬ペロリン"; break;
    case 44: str = "牙一族１３号"; break;
    case 45: str = "Ｇフィンガー 目ピキ"; break;
    case 46: str = ""; break;
    case 47: str = ""; break;
    case 48: str = ""; break;
    case 49: str = ""; break;
    // page 5
    case 50: str = "グラフィックデザイン協力"; break;
    case 51: str = "大友美智男"; break;
    case 52: str = "牧　由尚"; break;
    case 53: str = "川和千鶴"; break;
    case 54: str = ""; break;
    case 55: str = ""; break;
    case 56: str = ""; break;
    case 57: str = ""; break;
    case 58: str = ""; break;
    case 59: str = ""; break;
    // page 6
    case 60: str = "キャスト"; break;
    case 61: str = ""; break;
    case 62: str = ""; break;
    case 63: str = ""; break;
    case 64: str = ""; break;
    case 65: str = ""; break;
    case 66: str = ""; break;
    case 67: str = ""; break;
    case 68: str = ""; break;
    case 69: str = ""; break;
    // page 7
    case 70: str = "リップ（大竹リップ）"; break;
    case 71: str = "山本百合子"; break;
    case 72: str = "イザベラ"; break;
    case 73: str = "久川綾"; break;
    case 74: str = "寺岡茶子"; break;
    case 75: str = "高山みなみ"; break;
    case 76: str = ""; break;
    case 77: str = ""; break;
    case 78: str = ""; break;
    case 79: str = ""; break;
    // page 8
    case 80: str = "シェイク"; break;
    case 81: str = "篠原恵美"; break;
    case 82: str = "ドメ大竹"; break;
    case 83: str = "若本規夫"; break;
    case 84: str = "ケチャ"; break;
    case 85: str = "屋良有作"; break;
    case 86: str = ""; break;
    case 87: str = ""; break;
    case 88: str = ""; break;
    case 89: str = ""; break;
    // page 9
    case 90: str = "ハゲタンク"; break;
    case 91: str = "龍田直樹"; break;
    case 92: str = "サル"; break;
    case 93: str = "柏倉つとむ"; break;
    case 94: str = "奈良枝善次郎"; break;
    case 95: str = "小林清志"; break;
    case 96: str = ""; break;
    case 97: str = ""; break;
    case 98: str = ""; break;
    case 99: str = ""; break;
    // page 10
    case 100: str = "相原詩美"; break;
    case 101: str = "萩森順子"; break;
    case 102: str = "小高くるみ"; break;
    case 103: str = "鈴木砂織"; break;
    case 104: str = ""; break;
    case 105: str = ""; break;
    case 106: str = ""; break;
    case 107: str = ""; break;
    case 108: str = ""; break;
    case 109: str = ""; break;
    // page 11
    case 110: str = "ダンテ"; break;
    case 111: str = "大倉正章"; break;
    case 112: str = "ラヴァー"; break;
    case 113: str = "鶴ひろみ"; break;
    case 114: str = ""; break;
    case 115: str = ""; break;
    case 116: str = ""; break;
    case 117: str = ""; break;
    case 118: str = ""; break;
    case 119: str = ""; break;
    // page 12
    case 120: str = "寺岡東"; break;
    case 121: str = "掛川裕彦"; break;
    case 122: str = "寺岡美美"; break;
    case 123: str = "江森浩子"; break;
    case 124: str = ""; break;
    case 125: str = ""; break;
    case 126: str = ""; break;
    case 127: str = ""; break;
    case 128: str = ""; break;
    case 129: str = ""; break;
    // page 13
    case 130: str = "サウンドプロデュース"; break;
    case 131: str = "梅津貴陽"; break;
    case 132: str = "技術監修"; break;
    case 133: str = "山本雅康"; break;
    case 134: str = "音響制作"; break;
    case 135: str = "株式会社Ａ＆Ｋ"; break;
    case 136: str = "湯浅稔"; break;
    case 137: str = ""; break;
    case 138: str = ""; break;
    case 139: str = ""; break;
    // page 14
    case 140: str = "『魔法の少女シルキーリップのうた』"; break;
    case 141: str = "『しあわせをありがとう』"; break;
    case 142: str = "作曲"; break;
    case 143: str = "小川史生"; break;
    case 144: str = "作詞"; break;
    case 145: str = "遠藤正二郎"; break;
    case 146: str = "編曲"; break;
    case 147: str = "三吉敏彦"; break;
    case 148: str = ""; break;
    case 149: str = ""; break;
    // page 15
    case 150: str = "宣伝担当"; break;
    case 151: str = "三浦智子"; break;
    case 152: str = "吉岡孝夫"; break;
    case 153: str = "三浦遊馬"; break;
    case 154: str = "鈴木正芳"; break;
    case 155: str = ""; break;
    case 156: str = ""; break;
    case 157: str = ""; break;
    case 158: str = ""; break;
    case 159: str = ""; break;
    // page 16
    case 160: str = "マニュアル制作"; break;
    case 161: str = "大野勝久"; break;
    case 162: str = "株式会社ワークハウス"; break;
    case 163: str = ""; break;
    case 164: str = ""; break;
    case 165: str = ""; break;
    case 166: str = ""; break;
    case 167: str = ""; break;
    case 168: str = ""; break;
    case 169: str = ""; break;
    // page 17
    case 170: str = "制作協力"; break;
    case 171: str = "（株）青二プロダクション"; break;
    case 172: str = "古市利雄"; break;
    case 173: str = ""; break;
    case 174: str = ""; break;
    case 175: str = ""; break;
    case 176: str = ""; break;
    case 177: str = ""; break;
    case 178: str = ""; break;
    case 179: str = ""; break;
    // page 18
    case 180: str = "制作協力"; break;
    case 181: str = "福島次郎"; break;
    case 182: str = "福島和行"; break;
    case 183: str = "福島雄二"; break;
    case 184: str = "阿部好延"; break;
    case 185: str = ""; break;
    case 186: str = ""; break;
    case 187: str = ""; break;
    case 188: str = ""; break;
    case 189: str = ""; break;
    // page 19
    case 190: str = "制作監修"; break;
    case 191: str = "福島孝"; break;
    case 192: str = ""; break;
    case 193: str = ""; break;
    case 194: str = ""; break;
    case 195: str = ""; break;
    case 196: str = ""; break;
    case 197: str = ""; break;
    case 198: str = ""; break;
    case 199: str = ""; break;
    // page 20
    case 200: str = "キャラクターデザイン協力"; break;
    case 201: str = "岩田隆樹"; break;
    case 202: str = "人見英一郎"; break;
    case 203: str = ""; break;
    case 204: str = ""; break;
    case 205: str = ""; break;
    case 206: str = ""; break;
    case 207: str = ""; break;
    case 208: str = ""; break;
    case 209: str = ""; break;
    // page 21
    case 210: str = "プロデュース"; break;
    case 211: str = "小川史生"; break;
    case 212: str = ""; break;
    case 213: str = ""; break;
    case 214: str = ""; break;
    case 215: str = ""; break;
    case 216: str = ""; break;
    case 217: str = ""; break;
    case 218: str = ""; break;
    case 219: str = ""; break;
    // page 22
    case 220: str = "原作"; break;
    case 221: str = "監督"; break;
    case 222: str = "遠藤正二郎"; break;
    case 223: str = ""; break;
    case 224: str = ""; break;
    case 225: str = ""; break;
    case 226: str = ""; break;
    case 227: str = ""; break;
    case 228: str = ""; break;
    case 229: str = ""; break;
    // page 23
    case 230: str = "制作・発売"; break;
    case 231: str = "日本テレネット"; break;
    case 232: str = ""; break;
    case 233: str = ""; break;
    case 234: str = ""; break;
    case 235: str = ""; break;
    case 236: str = ""; break;
    case 237: str = ""; break;
    case 238: str = ""; break;
    case 239: str = ""; break;
    // page 24
    case 240: str = ""; break;
    case 241: str = ""; break;
    case 242: str = ""; break;
    case 243: str = ""; break;
    case 244: str = ""; break;
    case 245: str = ""; break;
    case 246: str = ""; break;
    case 247: str = ""; break;
    case 248: str = ""; break;
    case 249: str = ""; break;
    // page 25
    case 250: str = ""; break;
    case 251: str = ""; break;
    case 252: str = ""; break;
    case 253: str = ""; break;
    case 254: str = ""; break;
    case 255: str = ""; break;
    case 256: str = ""; break;
    case 257: str = ""; break;
    case 258: str = ""; break;
    case 259: str = ""; break;
/*    case 0: str = ""; break;
    case 1: str = ""; break;
    case 2: str = ""; break;
    case 3: str = ""; break;
    case 4: str = ""; break;
    case 5: str = ""; break;
    case 6: str = ""; break;
    case 7: str = ""; break;
    case 8: str = ""; break;
    case 9: str = ""; break;*/
    default:
      
      break;
    }
    
//    if (!str.empty()) {
      std::string id = std::string("credits-")
        + TStringConversion::intToString(i);
      std::map<std::string, std::string> propertyMap;
      propertyMap["noTerminator"] = "1";
      streamAll.addString(str, 0, 0, id, propertyMap);
//    }
  }
  
  //=============================================
  // new strings
  //=============================================
  
  streamAll.addSetBook("new", "New strings for translation");
  streamAll.addSetMetaRegion("new");
  streamAll.addSetFailOnBoxOverflow(false);
  
  //=====
  // city map
  //=====
  
  streamAll.addSetChapter("new_citymap", "City map strings");
  streamAll.addSetRegion("new_citymap");
  streamAll.addSetFont("std");
  streamAll.addSetSize(144, 4);
  
  streamAll.addComment("Name of new spell that activates map");
  streamAll.addPlaceholderString(std::string("new_citymap_spellname"));
  
  streamAll.addComment("Failure message if map can't be opened in current area");
  streamAll.addPlaceholderString(std::string("new_citymap_openfail"));
  
  streamAll.addComment("Initial message shown when map is opened");
  streamAll.addPlaceholderString(std::string("new_citymap_initialopen"));
  
  streamAll.addComment("Map location labels");
  streamAll.addPlaceholderStringSet(std::string("new_citymap_arealabel"), 20);
  
  //=====
  // additional menu options
  //=====
  
  streamAll.addSetChapter("new_options", "Options menu strings");
  streamAll.addSetRegion("new_options");
  streamAll.addSetFont("std");
  streamAll.addSetSize(144, 4);
  
  streamAll.addComment("Text speed setting label");
  streamAll.addPlaceholderString(std::string("new_options_textspeed_name"));
  
  streamAll.addComment("Text speed option: slow");
  streamAll.addPlaceholderString(std::string("new_options_textspeed_slow"));
  streamAll.addComment("Text speed option: normal");
  streamAll.addPlaceholderString(std::string("new_options_textspeed_normal"));
  streamAll.addComment("Text speed option: fast");
  streamAll.addPlaceholderString(std::string("new_options_textspeed_fast"));
  streamAll.addComment("Text speed option: instant");
  streamAll.addPlaceholderString(std::string("new_options_textspeed_instant"));
  
  streamAll.addComment("Additional walk speed setting: fast");
  streamAll.addPlaceholderString(std::string("new_options_walkspeed_fast"));
  
  //=====
  // additional interface messages
  //=====
  
  streamAll.addSetChapter("new_interface", "Interface strings");
  streamAll.addSetRegion("new_interface");
  streamAll.addSetFont("std");
  streamAll.addSetSize(144, 4);
  
  streamAll.addComment("Error message for using 'look' on something with no handler");
  streamAll.addPlaceholderString(std::string("new_interface_lookfail"));
  
  streamAll.addPlaceholderString(std::string("new_interface_lookfail2"));
  
  //=============================================
  // export sheets
  //=============================================
  
  {
    std::ofstream ofs;
    ofs.open("script/orig/spec.txt");
    streamAll.exportToSheet(sheetAll, ofs, "dlog");
    sheetAll.exportCsv("script/orig/script.csv");
  }
  
  
  return 0;
}
