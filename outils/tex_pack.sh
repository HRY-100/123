#!/data/data/com.termux/files/usr/bin/bash
# Pack de textures réalistes (ambientCG, licence CC0) pour le city builder.
# Télécharge chaque matériau en 1K, copie couleur / relief / rugosité au bon endroit
# du projet et écrit les fichiers .import (mipmaps ; compression adaptée).
set -e
P=/storage/emulated/0/Documents/cb-1
T=$HOME/tex_dl
mkdir -p "$T"

imp() {  # $1 = chemin res://, $2 = mode de compression (0 sans perte, 2 VRAM), $3 = 1 si normal map
  cat > "$P/${1#res://}.import" <<IMP
[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="$1"

[params]

compress/mode=$2
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map=$3
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
roughness/mode=0
process/fix_alpha_border=true
process/size_limit=0
detect_3d/compress_to=1
IMP
}

get() {  # $1 = identifiant ambientCG, $2 = dossier sous textures/, $3 = compression
  local id=$1 dst=$2 mode=$3
  echo "-> $id ($dst)"
  curl -L -s -f -o "$T/$id.zip" "https://ambientcg.com/get?file=${id}_1K-JPG.zip"
  rm -rf "$T/$id" && mkdir -p "$T/$id" "$P/textures/$dst"
  unzip -o -q "$T/$id.zip" -d "$T/$id"
  cp -f "$T/$id"/*_Color.jpg "$P/textures/$dst/albedo.jpg"
  cp -f "$T/$id"/*_NormalGL.jpg "$P/textures/$dst/normal.jpg"
  cp -f "$T/$id"/*_Roughness.jpg "$P/textures/$dst/rough.jpg" 2>/dev/null || true
  imp "res://textures/$dst/albedo.jpg" "$mode" 0
  imp "res://textures/$dst/normal.jpg" "$mode" 1
  [ -f "$P/textures/$dst/rough.jpg" ] && imp "res://textures/$dst/rough.jpg" "$mode" 0
  echo "   ok"
}

# Sol (HTerrain relit les pixels : textures sans perte).
get Grass004 terrain/grass 0
get Rock064 terrain/rock 0
get Ground108 terrain/sand 0
get Snow015 terrain/snow 0
# Façades et toits (compression VRAM).
get Bricks105 facade_brick 2
get Plaster001 facade_plaster 2
get RoofingTiles013A roof_tile 2
echo "Terminé. Rouvre le projet dans Godot pour importer les textures."
