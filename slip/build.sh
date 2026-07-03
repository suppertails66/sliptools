set -o errexit

echo "*******************************************************************************"
echo "Updating build information..."
echo "*******************************************************************************"

buildStartTime=$(date)

# build counter for tracking just how many builds this goes through
if [ ! -e "build_counter.txt" ]; then
  printf "0" > "build_counter.txt"
fi

lastBuildNum=$(cat "build_counter.txt")
currentBuildNum=$((lastBuildNum + 1))
printf "$currentBuildNum" > "build_counter.txt"


if [ ! -e "build_log.txt" ]; then
  > "build_log.txt"
else
  printf "\\n\\n" >> "build_log.txt"
fi
printf "Build $currentBuildNum\\n  Started:   $buildStartTime" >> "build_log.txt"


# set target bios region for output (default: jp)
targetUsBios=0
if [ "$TARGETBIOS" == "" ]; then
  :
elif [ "$TARGETBIOS" == "jp" ]; then
  :
elif [ "$TARGETBIOS" == "us" ]; then
  targetUsBios=1
else
  echo "Unknown BIOS target string: $TARGETBIOS"
  exit 1
fi

if [ "$targetUsBios" == "0" ]; then
  if [ ! -e "rsrc_raw/ip/jp.bin" ]; then
    echo "Error: Initial program for JP Mega-CD BIOS missing. Please copy the 342 bytes found at offset 0x200 of the ISO data track (2048-bytes-per-sector format) of any Japan-region Mega-CD game to the file 'rsrc_raw/ip/jp.bin' and try again."
    exit 1
  fi
else
  if [ ! -e "rsrc_raw/ip/us.bin" ]; then
    echo "Error: Initial program for US Sega CD BIOS missing. Please copy the 1412 bytes found at offset 0x200 of the ISO data track (2048-bytes-per-sector format) of any USA-region Sega CD game to the file 'rsrc_raw/ip/us.bin' and try again."
    exit 1
  fi
fi

# prerendering baked-in text for graphics is pretty slow due partly to
# imagemagick being kind of slow to being with and partly due to lazily
# saving the intermediate files to disk and reading them back in over and over,
# so set this to a nonzero value to turn it off for faster build times
# when testing.
textRendersOff=0

echo "*******************************************************************************"
echo "Setting up environment..."
echo "*******************************************************************************"

LOCALEID=$1

if [ "$1" = "" ]; then
#   echo "Usage: build.sh <region>"
#   echo "Regions: en"
# #   echo "Platforms: native"
#   exit 0;
  LOCALEID="en"
fi

BASE_PWD=$PWD
PATH=".:$PATH"
# INROM="slip_01.iso"
# OUTROM="slip_build_01.iso"
ASSEMBLERDIR="./clownasm"
ASM68K="./clownasm/clownassembler"
DISCASTER="../discaster/discaster"

function remapPalette() {
  oldFile=$1
  palFile=$2
  newFile=$3
  
  convert "$oldFile" -dither None -remap "$palFile" PNG32:$newFile
}

function remapPaletteOverwrite() {
  newFile=$1
  palFile=$2
  
  remapPalette $newFile $palFile $newFile
}

mkdir -p out

echo "********************************************************************************"
echo "Building project tools..."
echo "********************************************************************************"

make blackt
make libmd
make

#if [ ! -f $ASM68K ]; then
  
  echo "********************************************************************************"
  echo "Building assembler..."
  echo "********************************************************************************"
  
  cd $ASSEMBLERDIR
    make assemblers
  cd $BASE_PWD
  
#fi

echo "*******************************************************************************"
echo "Copying game files..."
echo "*******************************************************************************"

#rm -r -f out/files
#if [ ! -e out/files ]; then
  mkdir -p out/files
  cp -r disc/files/* out/files
  
  mkdir -p out/gen
  cp -r disc/gen/* out/gen
  
  # TODO?
#   mkdir -p out/base
#   cp -r base/* out/base
#fi

mkdir -p out/rsrc_raw
cp -r rsrc_raw/* out/rsrc_raw

rm -rf "out/rsrc"
cp -r "rsrc/${LOCALEID}" "out/rsrc"

echo "*******************************************************************************"
echo "Setting up pseudo-files..."
echo "*******************************************************************************"

#=====================
# set up "pseudo-files" for loaders and such
#=====================

rm -rf out/files_pseudo
mkdir -p out/files_pseudo

datsnip "out/gen/sysarea.bin" 0x0 0x100 "out/files_pseudo/sysarea_sysid"
datsnip "out/gen/sysarea.bin" 0x100 0x100 "out/files_pseudo/sysarea_discid"
datsnip "out/gen/sysarea.bin" 0x356 0x4AA "out/files_pseudo/sysarea_mcpu"
datsnip "out/gen/sysarea.bin" 0x800 0x7000 "out/files_pseudo/sysarea_scpu"

echo "*******************************************************************************"
echo "Building font..."
echo "*******************************************************************************"

mkdir -p out/font

slip_fontbuild "out/font/" "${LOCALEID}"

echo "*******************************************************************************"
echo "Building script..."
echo "*******************************************************************************"

mkdir -p out/scripttxt
mkdir -p out/scriptwrap
mkdir -p out/script

slip_scriptimport "$LOCALEID"

slip_scriptwrap "out/scripttxt/spec.txt" "out/scriptwrap/spec.txt" "$LOCALEID"

slip_scriptbuild "out/scriptwrap/" "out/script/" "$LOCALEID"

echo "*******************************************************************************"
echo "Building graphics..."
echo "*******************************************************************************"

mkdir -p out/grp
mkdir -p out/maps

tempFontFile="out/.fontrender_temp"
tempFontImg="out/.fontrender_temp_img.png"

function renderString() {
  fontPath=$1
  outFile=$2
  text=$3
  
  printf "$text" > $tempFontFile
  
  slip_fontrender "$fontPath/" "$tempFontFile" "$fontPath/table.tbl" "$outFile"
  
  # TEST
#   convert "$1.png"\
#     \( -size 1000x1000 xc:black \) -geometry +0+0 -compose DstOver -composite\
#     PNG32:$1.png
}

function renderStringAt() {
  fontPath=$1
  outFile=$2
  xPos=$3
  yPos=$4
  text=$5
  
  renderString $fontPath $tempFontImg "$text"
  
  fontPath=$1
  outFile=$2
  xPos=$3
  yPos=$4
  text=$5
  
  convert $outFile\
    \( $tempFontImg \) -geometry +$xPos+$yPos -compose Over -composite\
    PNG32:$outFile
}

function renderPremadeString() {
  fontPath=$1
  unmappingTable=$2
  outFile=$3
  src=$4
  
  slip_fontrender "$fontPath/" "$src" "$fontPath/table.tbl" "$outFile" --unmap "$unmappingTable"
}

function renderPremadeStringAt() {
  fontPath=$1
  unmappingTable=$2
  outFile=$3
  xPos=$4
  yPos=$5
  src=$6
  
  renderPremadeString $fontPath "$unmappingTable" $tempFontImg "$src"
  
  fontPath=$1
  unmappingTable=$2
  outFile=$3
  xPos=$4
  yPos=$5
  src=$6
  
  convert $outFile\
    \( $tempFontImg \) -geometry +$xPos+$yPos -compose Over -composite\
    PNG32:$outFile
}

#=====
# title
#=====

spritebuild_md "out/rsrc/title_logo.png" "out/rsrc/title_logo.txt" "rsrc_raw/pal/title.pal" "out/rsrc/title_logo_grp.bin"
slip_spriteconv "out/rsrc/title_logo_sprites.bin" "out/rsrc/title_logo_sprites.bin"
slip_spriteconv "out/rsrc/title_pressstart_1_sprites.bin" "out/rsrc/title_pressstart_1_sprites.bin"
slip_spriteconv "out/rsrc/title_pressstart_2_sprites.bin" "out/rsrc/title_pressstart_2_sprites.bin"

> "asm/gen/OP01_cmp.inc"
for file in out/rsrc/title_logo_grp.bin; do
  nameBase=$(basename $file .bin)
  fileSize=$(stat --printf="%s" $file)
  echo "OP01_${nameBase}_decmpSize equ ${fileSize}" >> "asm/gen/OP01_cmp.inc"
  ruxlz_cmp "$file" "$file"
done

#=====
# opening
#=====

spritebuild_md "out/rsrc/op_logo.png" "out/rsrc/op_logo.txt" "rsrc_raw/pal/op_logo.pal" "out/rsrc/op_logo_grp.bin"
slip_spriteconv "out/rsrc/op_logo_sprites.bin" "out/rsrc/op_logo_sprites.bin"

#=====
# in-game hud
#=====

spritebuild_md "out/rsrc/ingame_item.png" "out/rsrc/ingame_item.txt" "rsrc_raw/pal/ingame_statwin_mod.pal" "out/rsrc/ingame_item_grp.bin"

#=====
# battle hud
#=====

spritebuild_md "out/rsrc/battle_buttons.png" "out/rsrc/battle_buttons.txt" "rsrc_raw/pal/battle.pal" "out/rsrc/battle_buttons_grp.bin"

#=====
# credits
#=====

renderPremadeCreditsString_globalYOffset=0
function renderPremadeCreditsString() {
  dst=$1
#   unmappingTable=$2
  xPos=$2
#   yPos=$3
  lineNum=$3
  src=$4
  yOffset=$5
  
  if [ "$yOffset" == "" ]; then
    yOffset=0
  fi
  
  xPos=$(( ($xPos+8) ))
  yPos=$(( ($lineNum*12)+3+($yOffset)+($renderPremadeCreditsString_globalYOffset) ))
  
  renderPremadeStringAt "font/${LOCALEID}/mini" "table/${LOCALEID}/slip_mini.tbl" "$dst" "$xPos" "$yPos" "$src"
}

function renderPremadeCreditsString_setGlobalYOffset() {
  renderPremadeCreditsString_globalYOffset=$1
}

for i in `seq 0 23`; do
  cp "out/rsrc/credits_template.png" "out/rsrc/credits_$i.png"
done

if [ "$textRendersOff" ==  "0" ]; then

  renderPremadeCreditsString "out/rsrc/credits_0.png"\
    0 0 "out/script/credits/credits-0.bin"
  renderPremadeCreditsString "out/rsrc/credits_0.png"\
    0 1 "out/script/credits/credits-1.bin"
  renderPremadeCreditsString "out/rsrc/credits_0.png"\
    0 2 "out/script/credits/credits-2.bin"
  renderPremadeCreditsString "out/rsrc/credits_0.png"\
    0 3 "out/script/credits/credits-3.bin"
  renderPremadeCreditsString "out/rsrc/credits_0.png"\
    0 4 "out/script/credits/credits-4.bin"
  renderPremadeCreditsString "out/rsrc/credits_0.png"\
    0 5 "out/script/credits/credits-5.bin"

  renderPremadeCreditsString_setGlobalYOffset -6
  
  renderPremadeCreditsString "out/rsrc/credits_1.png"\
    0 2 "out/script/credits/credits-10.bin"
  renderPremadeCreditsString "out/rsrc/credits_1.png"\
    0 4 "out/script/credits/credits-11.bin"

  renderPremadeCreditsString_setGlobalYOffset 0

  renderPremadeCreditsString "out/rsrc/credits_2.png"\
    40 0 "out/script/credits/credits-20.bin"
  renderPremadeCreditsString "out/rsrc/credits_2.png"\
    136 0 "out/script/credits/credits-21.bin"
  renderPremadeCreditsString "out/rsrc/credits_2.png"\
    40 2 "out/script/credits/credits-22.bin"
  renderPremadeCreditsString "out/rsrc/credits_2.png"\
    136 2 "out/script/credits/credits-23.bin"
  renderPremadeCreditsString "out/rsrc/credits_2.png"\
    40 4 "out/script/credits/credits-24.bin"
  renderPremadeCreditsString "out/rsrc/credits_2.png"\
    40 5 "out/script/credits/credits-25.bin"

  renderPremadeCreditsString "out/rsrc/credits_3.png"\
    32 0 "out/script/credits/credits-30.bin"
  renderPremadeCreditsString "out/rsrc/credits_3.png"\
    156 0 "out/script/credits/credits-31.bin"
  renderPremadeCreditsString "out/rsrc/credits_3.png"\
    32 2 "out/script/credits/credits-32.bin"
  renderPremadeCreditsString "out/rsrc/credits_3.png"\
    80 2 "out/script/credits/credits-33.bin"
  renderPremadeCreditsString "out/rsrc/credits_3.png"\
    32 4 "out/script/credits/credits-34.bin"
  renderPremadeCreditsString "out/rsrc/credits_3.png"\
    32 5 "out/script/credits/credits-35.bin"

  renderPremadeCreditsString "out/rsrc/credits_4.png"\
    32 0 "out/script/credits/credits-40.bin" 8
  renderPremadeCreditsString "out/rsrc/credits_4.png"\
    136 0 "out/script/credits/credits-41.bin" 8
  renderPremadeCreditsString "out/rsrc/credits_4.png"\
    32 2 "out/script/credits/credits-42.bin" 8
  renderPremadeCreditsString "out/rsrc/credits_4.png"\
    136 2 "out/script/credits/credits-43.bin" 8
  renderPremadeCreditsString "out/rsrc/credits_4.png"\
    32 4 "out/script/credits/credits-44.bin" 8
  renderPremadeCreditsString "out/rsrc/credits_4.png"\
    136 4 "out/script/credits/credits-45.bin" 8

  renderPremadeCreditsString_setGlobalYOffset -6

  renderPremadeCreditsString "out/rsrc/credits_5.png"\
    0 1 "out/script/credits/credits-50.bin"
  renderPremadeCreditsString "out/rsrc/credits_5.png"\
    80 3 "out/script/credits/credits-51.bin"
  renderPremadeCreditsString "out/rsrc/credits_5.png"\
    80 4 "out/script/credits/credits-52.bin"
  renderPremadeCreditsString "out/rsrc/credits_5.png"\
    80 5 "out/script/credits/credits-53.bin"

  renderPremadeCreditsString "out/rsrc/credits_6.png"\
    0 3 "out/script/credits/credits-60.bin"

  renderPremadeCreditsString "out/rsrc/credits_7.png"\
    0 1 "out/script/credits/credits-70.bin"
  renderPremadeCreditsString "out/rsrc/credits_7.png"\
    128 1 "out/script/credits/credits-71.bin"
  renderPremadeCreditsString "out/rsrc/credits_7.png"\
    0 3 "out/script/credits/credits-72.bin"
  renderPremadeCreditsString "out/rsrc/credits_7.png"\
    128 3 "out/script/credits/credits-73.bin"
  renderPremadeCreditsString "out/rsrc/credits_7.png"\
    0 5 "out/script/credits/credits-74.bin"
  renderPremadeCreditsString "out/rsrc/credits_7.png"\
    128 5 "out/script/credits/credits-75.bin"

  renderPremadeCreditsString "out/rsrc/credits_8.png"\
    0 1 "out/script/credits/credits-80.bin"
  renderPremadeCreditsString "out/rsrc/credits_8.png"\
    128 1 "out/script/credits/credits-81.bin"
  renderPremadeCreditsString "out/rsrc/credits_8.png"\
    0 3 "out/script/credits/credits-82.bin"
  renderPremadeCreditsString "out/rsrc/credits_8.png"\
    128 3 "out/script/credits/credits-83.bin"
  renderPremadeCreditsString "out/rsrc/credits_8.png"\
    0 5 "out/script/credits/credits-84.bin"
  renderPremadeCreditsString "out/rsrc/credits_8.png"\
    128 5 "out/script/credits/credits-85.bin"

  renderPremadeCreditsString "out/rsrc/credits_9.png"\
    0 1 "out/script/credits/credits-90.bin"
  renderPremadeCreditsString "out/rsrc/credits_9.png"\
    128 1 "out/script/credits/credits-91.bin"
  renderPremadeCreditsString "out/rsrc/credits_9.png"\
    0 3 "out/script/credits/credits-92.bin"
  renderPremadeCreditsString "out/rsrc/credits_9.png"\
    128 3 "out/script/credits/credits-93.bin"
  renderPremadeCreditsString "out/rsrc/credits_9.png"\
    0 5 "out/script/credits/credits-94.bin"
  renderPremadeCreditsString "out/rsrc/credits_9.png"\
    128 5 "out/script/credits/credits-95.bin"

  renderPremadeCreditsString "out/rsrc/credits_10.png"\
    0 2 "out/script/credits/credits-100.bin"
  renderPremadeCreditsString "out/rsrc/credits_10.png"\
    128 2 "out/script/credits/credits-101.bin"
  renderPremadeCreditsString "out/rsrc/credits_10.png"\
    0 4 "out/script/credits/credits-102.bin"
  renderPremadeCreditsString "out/rsrc/credits_10.png"\
    128 4 "out/script/credits/credits-103.bin"

  renderPremadeCreditsString "out/rsrc/credits_11.png"\
    0 2 "out/script/credits/credits-110.bin"
  renderPremadeCreditsString "out/rsrc/credits_11.png"\
    128 2 "out/script/credits/credits-111.bin"
  renderPremadeCreditsString "out/rsrc/credits_11.png"\
    0 4 "out/script/credits/credits-112.bin"
  renderPremadeCreditsString "out/rsrc/credits_11.png"\
    128 4 "out/script/credits/credits-113.bin"

  renderPremadeCreditsString "out/rsrc/credits_12.png"\
    0 2 "out/script/credits/credits-120.bin"
  renderPremadeCreditsString "out/rsrc/credits_12.png"\
    128 2 "out/script/credits/credits-121.bin"
  renderPremadeCreditsString "out/rsrc/credits_12.png"\
    0 4 "out/script/credits/credits-122.bin"
  renderPremadeCreditsString "out/rsrc/credits_12.png"\
    128 4 "out/script/credits/credits-123.bin"

  renderPremadeCreditsString_setGlobalYOffset 0

  renderPremadeCreditsString "out/rsrc/credits_13.png"\
    8 0 "out/script/credits/credits-130.bin"
  renderPremadeCreditsString "out/rsrc/credits_13.png"\
    128 0 "out/script/credits/credits-131.bin"
  renderPremadeCreditsString "out/rsrc/credits_13.png"\
    8 2 "out/script/credits/credits-132.bin"
  renderPremadeCreditsString "out/rsrc/credits_13.png"\
    128 2 "out/script/credits/credits-133.bin"
  renderPremadeCreditsString "out/rsrc/credits_13.png"\
    8 4 "out/script/credits/credits-134.bin"
  renderPremadeCreditsString "out/rsrc/credits_13.png"\
    128 4 "out/script/credits/credits-135.bin"
  renderPremadeCreditsString "out/rsrc/credits_13.png"\
    128 5 "out/script/credits/credits-136.bin"

  renderPremadeCreditsString "out/rsrc/credits_14.png"\
    0 0 "out/script/credits/credits-140.bin"
  renderPremadeCreditsString "out/rsrc/credits_14.png"\
    0 1 "out/script/credits/credits-141.bin"
  renderPremadeCreditsString "out/rsrc/credits_14.png"\
    16 3 "out/script/credits/credits-142.bin"
  renderPremadeCreditsString "out/rsrc/credits_14.png"\
    120 3 "out/script/credits/credits-143.bin"
  renderPremadeCreditsString "out/rsrc/credits_14.png"\
    16 4 "out/script/credits/credits-144.bin"
  renderPremadeCreditsString "out/rsrc/credits_14.png"\
    120 4 "out/script/credits/credits-145.bin"
  renderPremadeCreditsString "out/rsrc/credits_14.png"\
    16 5 "out/script/credits/credits-146.bin"
  renderPremadeCreditsString "out/rsrc/credits_14.png"\
    120 5 "out/script/credits/credits-147.bin"

  renderPremadeCreditsString "out/rsrc/credits_15.png"\
    24 1 "out/script/credits/credits-150.bin"
  renderPremadeCreditsString "out/rsrc/credits_15.png"\
    104 1 "out/script/credits/credits-151.bin"
  renderPremadeCreditsString "out/rsrc/credits_15.png"\
    104 2 "out/script/credits/credits-152.bin"
  renderPremadeCreditsString "out/rsrc/credits_15.png"\
    104 3 "out/script/credits/credits-153.bin"
  renderPremadeCreditsString "out/rsrc/credits_15.png"\
    104 4 "out/script/credits/credits-154.bin"

  renderPremadeCreditsString_setGlobalYOffset -6

  renderPremadeCreditsString "out/rsrc/credits_16.png"\
    8 2 "out/script/credits/credits-160.bin"
  renderPremadeCreditsString "out/rsrc/credits_16.png"\
    128 2 "out/script/credits/credits-161.bin"
  renderPremadeCreditsString "out/rsrc/credits_16.png"\
    128 4 "out/script/credits/credits-162.bin"

  renderPremadeCreditsString "out/rsrc/credits_17.png"\
    0 2 "out/script/credits/credits-170.bin"
  renderPremadeCreditsString "out/rsrc/credits_17.png"\
    120 2 "out/script/credits/credits-171.bin"
  renderPremadeCreditsString "out/rsrc/credits_17.png"\
    120 4 "out/script/credits/credits-172.bin"

  renderPremadeCreditsString_setGlobalYOffset 0

  renderPremadeCreditsString "out/rsrc/credits_18.png"\
    8 1 "out/script/credits/credits-180.bin"
  renderPremadeCreditsString "out/rsrc/credits_18.png"\
    128 1 "out/script/credits/credits-181.bin"
  renderPremadeCreditsString "out/rsrc/credits_18.png"\
    128 2 "out/script/credits/credits-182.bin"
  renderPremadeCreditsString "out/rsrc/credits_18.png"\
    128 3 "out/script/credits/credits-183.bin"
  renderPremadeCreditsString "out/rsrc/credits_18.png"\
    128 4 "out/script/credits/credits-184.bin"

  renderPremadeCreditsString_setGlobalYOffset -6

  renderPremadeCreditsString "out/rsrc/credits_19.png"\
    8 3 "out/script/credits/credits-190.bin"
  renderPremadeCreditsString "out/rsrc/credits_19.png"\
    136 3 "out/script/credits/credits-191.bin"

  renderPremadeCreditsString "out/rsrc/credits_20.png"\
    0 1 "out/script/credits/credits-200.bin"
  renderPremadeCreditsString "out/rsrc/credits_20.png"\
    80 3 "out/script/credits/credits-201.bin"
  renderPremadeCreditsString "out/rsrc/credits_20.png"\
    80 5 "out/script/credits/credits-202.bin"

  renderPremadeCreditsString "out/rsrc/credits_21.png"\
    48 3 "out/script/credits/credits-210.bin"
  renderPremadeCreditsString "out/rsrc/credits_21.png"\
    120 3 "out/script/credits/credits-211.bin"

  renderPremadeCreditsString "out/rsrc/credits_22.png"\
    0 1 "out/script/credits/credits-220.bin" 16
  renderPremadeCreditsString "out/rsrc/credits_22.png"\
    0 1 "out/script/credits/credits-221.bin" 32
  renderPremadeCreditsString "out/rsrc/credits_22.png"\
    128 1 "out/script/credits/credits-222.bin" 24

  renderPremadeCreditsString_setGlobalYOffset 0

  renderPremadeCreditsString "out/rsrc/credits_23.png"\
    0 2 "out/script/credits/credits-230.bin"
  renderPremadeCreditsString "out/rsrc/credits_23.png"\
    0 4 "out/script/credits/credits-231.bin"

  renderPremadeCreditsString_setGlobalYOffset 0

fi

#=====
# ed credits sprites
#=====

function renderPremadeEdCredString() {
  dst=$1
#   unmappingTable=$2
  xPos=$2
  yPos=$3
  lineNum=$3
  src=$4
  
  xPos=$(( $xPos+1 ))
  yPos=$(( $yPos+1 ))
  
  renderPremadeStringAt "font/${LOCALEID}/cred" "table/${LOCALEID}/slip_mini.tbl" "$dst" "$xPos" "$yPos" "$src"
}

function edCred_outlineSolidPixels() {
  convert "$1" \( +clone -channel A -morphology EdgeOut Diamond:1 -negate -threshold 15% -negate +channel +level-colors $3 \) -compose DstOver -composite PNG32:"$2"
}

for i in `seq 0 7`; do
  cp "out/rsrc/ed_credits_template.png" "out/rsrc/ed_credits$i.png"
done

if [ "$textRendersOff" ==  "0" ]; then
  renderPremadeEdCredString "out/rsrc/ed_credits0.png"\
    8 160 "out/script/ed_credits/ed_credits-0.bin"
  renderPremadeEdCredString "out/rsrc/ed_credits0.png"\
    8 180 "out/script/ed_credits/ed_credits-1.bin"
    
  renderPremadeEdCredString "out/rsrc/ed_credits1.png"\
    8 24 "out/script/ed_credits/ed_credits-2.bin"
  renderPremadeEdCredString "out/rsrc/ed_credits1.png"\
    8 44 "out/script/ed_credits/ed_credits-3.bin"
  renderPremadeEdCredString "out/rsrc/ed_credits1.png"\
    112 144 "out/script/ed_credits/ed_credits-4.bin"
  renderPremadeEdCredString "out/rsrc/ed_credits1.png"\
    112 164 "out/script/ed_credits/ed_credits-5.bin"
    
#   renderPremadeEdCredString "out/rsrc/ed_credits2.png"\
#     8 22 "out/script/ed_credits/ed_credits-6.bin"
#   renderPremadeEdCredString "out/rsrc/ed_credits2.png"\
#     8 42 "out/script/ed_credits/ed_credits-7.bin"
  renderPremadeEdCredString "out/rsrc/ed_credits2.png"\
    8 24 "out/script/ed_credits/ed_credits-6.bin"
  renderPremadeEdCredString "out/rsrc/ed_credits2.png"\
    8 44 "out/script/ed_credits/ed_credits-7.bin"
  renderPremadeEdCredString "out/rsrc/ed_credits2.png"\
    56 158 "out/script/ed_credits/ed_credits-8.bin"
  renderPremadeEdCredString "out/rsrc/ed_credits2.png"\
    56 178 "out/script/ed_credits/ed_credits-9.bin"
    
  renderPremadeEdCredString "out/rsrc/ed_credits3.png"\
    8 24 "out/script/ed_credits/ed_credits-10.bin"
  renderPremadeEdCredString "out/rsrc/ed_credits3.png"\
    8 44 "out/script/ed_credits/ed_credits-11.bin"
  renderPremadeEdCredString "out/rsrc/ed_credits3.png"\
    88 154 "out/script/ed_credits/ed_credits-12.bin"
  renderPremadeEdCredString "out/rsrc/ed_credits3.png"\
    88 174 "out/script/ed_credits/ed_credits-13.bin"
    
  renderPremadeEdCredString "out/rsrc/ed_credits4.png"\
    84 140 "out/script/ed_credits/ed_credits-14.bin"
  renderPremadeEdCredString "out/rsrc/ed_credits4.png"\
    84 160 "out/script/ed_credits/ed_credits-15.bin"
  renderPremadeEdCredString "out/rsrc/ed_credits4.png"\
    84 180 "out/script/ed_credits/ed_credits-16.bin"
    
  renderPremadeEdCredString "out/rsrc/ed_credits5.png"\
    8 24 "out/script/ed_credits/ed_credits-18.bin"
  renderPremadeEdCredString "out/rsrc/ed_credits5.png"\
    8 44 "out/script/ed_credits/ed_credits-19.bin"
    
  renderPremadeEdCredString "out/rsrc/ed_credits6.png"\
    16 36 "out/script/ed_credits/ed_credits-20.bin"
#   renderPremadeEdCredString "out/rsrc/ed_credits6.png"\
#     6 114 "out/script/ed_credits/ed_credits-21.bin"
  renderPremadeEdCredString "out/rsrc/ed_credits6.png"\
    12 150 "out/script/ed_credits/ed_credits-22.bin"
  renderPremadeEdCredString "out/rsrc/ed_credits6.png"\
    12 170 "out/script/ed_credits/ed_credits-23.bin"
  renderPremadeEdCredString "out/rsrc/ed_credits6.png"\
    130 160 "out/script/ed_credits/ed_credits-24.bin"
    
#   renderPremadeEdCredString "out/rsrc/ed_credits7.png"\
#     16 168 "out/script/ed_credits/ed_credits-25.bin"
  renderPremadeEdCredString "out/rsrc/ed_credits7.png"\
    16 156 "out/script/ed_credits/ed_credits-25.bin"
  renderPremadeEdCredString "out/rsrc/ed_credits7.png"\
    16 172 "out/script/ed_credits/ed_credits-26.bin"
fi

for i in `seq 0 6`; do
  edCred_outlineSolidPixels "out/rsrc/ed_credits${i}.png" "out/rsrc/ed_credits${i}.png" \#220000
done
edCred_outlineSolidPixels "out/rsrc/ed_credits7.png" "out/rsrc/ed_credits7.png" \#000000

for i in `seq 0 6`; do
  spritebuild_md "out/rsrc/ed_credits${i}.png" "out/rsrc/ed_credits${i}.txt" "rsrc_raw/pal/ed_credits.pal" "out/rsrc/ed_credits${i}_grp.bin"
  slip_spriteconv "out/rsrc/ed_credits${i}_sprites.bin" "out/rsrc/ed_credits${i}_sprites.bin"
done
spritebuild_md "out/rsrc/ed_credits7.png" "out/rsrc/ed_credits7.txt" "rsrc_raw/pal/ed_credits_end.pal" "out/rsrc/ed_credits7_grp.bin"
slip_spriteconv "out/rsrc/ed_credits7_sprites.bin" "out/rsrc/ed_credits7_sprites.bin"

> "asm/gen/V008_cmp.inc"
for file in out/rsrc/ed_credits*_grp.bin; do
  nameBase=$(basename $file .bin)
  fileSize=$(stat --printf="%s" $file)
  echo "V008_${nameBase}_decmpSize equ ${fileSize}" >> "asm/gen/V008_cmp.inc"
  ruxlz_cmp "$file" "$file"
done
for file in out/rsrc/ed_credits*_sprites.bin; do
  nameBase=$(basename $file .bin)
  echo "V008_${nameBase}_size equ ${fileSize}" >> "asm/gen/V008_cmp.inc"
done

#=====
# load hud
#=====

convert "out/rsrc/load_hud.png"\
  \( "out/rsrc/hud_logo.png" \) -geometry +248+8 -compose Over -composite\
  PNG32:"out/rsrc/load_hud.png"

#=====
# clas/room hud
#=====

spritebuild_md "out/rsrc/room_logo.png" "out/rsrc/room_logo.txt" "rsrc_raw/pal/clas_interface_mod.pal" "out/rsrc/room_logo_grp.bin"

#=====
# talk hud
#=====

spritebuild_md "out/rsrc/talk_hud.png" "out/rsrc/talk_hud_1.txt" "rsrc_raw/pal/talk.pal" "out/rsrc/talk_hud_1_grp.bin"
spritebuild_md "out/rsrc/talk_hud.png" "out/rsrc/talk_hud_2.txt" "rsrc_raw/pal/talk.pal" "out/rsrc/talk_hud_2_grp.bin"

#=====
# citymap
#=====

spritebuild_md "out/rsrc/citymap_icons.png" "out/rsrc/citymap_icons.txt" "rsrc_raw/pal/ingame.pal" "out/rsrc/citymap_icons_grp.bin"
slip_spriteconv "out/rsrc/citymap_icons_lip_sprites.bin" "out/rsrc/citymap_icons_lip_sprites.bin"
slip_spriteconv "out/rsrc/citymap_icons_selector_sprites.bin" "out/rsrc/citymap_icons_selector_sprites.bin"

slip_spriteconv "out/rsrc/newicon_talk.bin" "out/rsrc/newicon_talk.bin"
slip_spriteconv "out/rsrc/newicon_look.bin" "out/rsrc/newicon_look.bin"

#=====
# run tilemappers
#=====

for file in tilemappers/*.txt; do
  echo $file
  tilemapper_md "$file"
done

> "asm/gen/V007_cmp.inc"
for file in {out/grp/credits,out/maps/credits}*.bin; do
  nameBase=$(basename $file .bin)
  fileSize=$(stat --printf="%s" $file)
  echo "V007_${nameBase}_decmpSize equ ${fileSize}" >> "asm/gen/V007_cmp.inc"
  ruxlz_cmp "$file" "$file"
done

echo "********************************************************************************"
echo "Applying ASM patches..."
echo "********************************************************************************"

# function compressAsmFiles() {
# }

#ASM_BIOS_TARGETSTR="US"
ASM_BIOS_TARGETSTR="-e TARGET_US_BIOS=${targetUsBios}"

mkdir -p out/asm

echo "*******************"
echo "*** First pass ***"
echo "*******************"

$ASM68K -e PASS=1 $ASM_BIOS_TARGETSTR -i "asm/main.asm" -o "out/asm/asm.bin" -s "out/asm/symbols.sym" -l "out/asm/listing.txt"
slip_asmpatch "out/asm/asm.bin" "out/asm/symbols.sym" "out/"

# echo "*******************"
# echo "*** Second pass ***"
# echo "*******************"
# 
# # do a second pass to allow loaders to include their corresponding binaries
# # that were output on the first pass
# $ASM68K -e PASS=2 $ASM_BIOS_TARGETSTR -i "asm/main.asm" -o "out/asm/asm.bin" -s "out/asm/symbols.sym" -l "out/asm/listing.txt"
# slip_asmpatch "out/asm/asm.bin" "out/asm/symbols.sym" "out/"
# 
# # compress files for inclusion in subsequent passes
# compressAsmFiles

echo "*******************"
echo "*** Third pass ***"
echo "*******************"

$ASM68K -e PASS=3 $ASM_BIOS_TARGETSTR -i "asm/main.asm" -o "out/asm/asm.bin" -s "out/asm/symbols.sym" -l "out/asm/listing.txt"
slip_asmpatch "out/asm/asm.bin" "out/asm/symbols.sym" "out/"

# # compress files for inclusion in subsequent passes
# compressAsmFiles

# echo "*******************"
# echo "*** Fourth pass ***"
# echo "*******************"
# 
# $ASM68K -e PASS=4 $ASM_BIOS_TARGETSTR -i "asm/main.asm" -o "out/asm/asm.bin" -s "out/asm/symbols.sym" -l "out/asm/listing.txt"
# slip_asmpatch "out/asm/asm.bin" "out/asm/symbols.sym" "out/" > symbols.txt

echo "*******************************************************************************"
echo "Building disc..."
echo "*******************************************************************************"

$DISCASTER "slip.dsc"

echo "********************************************************************************"
echo "Success!"
# echo "Output file:" $OUTROM
echo "********************************************************************************"

if [ "$textRendersOff" != "0" ]; then
  echo " *** TEXT RENDERING SKIPPED *** " 1>&2
fi

buildEndTime=$(date)
printf "\\n  Completed: $buildEndTime" >> "build_log.txt"
