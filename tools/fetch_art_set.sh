#!/bin/sh
# Downloads the finished PixelLab jobs of one backdrop set into tools/pixellab/<set>/.
# usage: fetch_art_set.sh <set> skyline=<job> shops_a=<job> shops_b=<job> road=<job> cables_fg=<job> [lamp_fg=<job>] props=<objectid>:<f0>,<f1>,... (6 frame numbers)
set=$1; shift
d=tools/pixellab/$set; mkdir -p $d/props art/$set; touch $d/.gdignore
for kv in "$@"; do
  k=${kv%%=*}; v=${kv#*=}
  if [ "$k" = props ]; then
    obj=${v%%:*}; frames=$(echo ${v#*:} | tr ',' ' '); i=0
    for n in $frames; do
      l=$(echo a b c d e f | cut -d' ' -f$((i+1)))
      curl -sf -o $d/props/props_$l.png "https://backblaze.pixellab.ai/file/pixellab-characters/objects/4eb839ff-d417-45bd-a4d9-78a7c751b318/$obj/rotations/frame_$n.png" || echo "fail prop $n"
      i=$((i+1))
    done
  else
    curl -sf -o $d/${k}_raw.png "https://api.pixellab.ai/mcp/images/$v/download" || echo "fail $k"
  fi
done
