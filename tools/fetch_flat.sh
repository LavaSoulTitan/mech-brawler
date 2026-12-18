#!/bin/sh
# Downloads finished PixelLab pictures: lines of "<name> <job id>" on stdin -> docs/concepts/props_flat/raw/<name>.png
# and appends them to docs/concepts/props_flat/jobs.txt (the record of what was generated).
cd "$(dirname "$0")/../docs/concepts/props_flat" || exit 1
mkdir -p raw
while read -r name job; do
  [ -z "$name" ] && continue
  for try in 1 2 3 4 5 6; do
    code=$(curl -sS -o "raw/$name.png" -w "%{http_code}" "https://api.pixellab.ai/mcp/images/$job/download")
    [ "$code" = "200" ] && break
    sleep 6
  done
  echo "$name $job" >> jobs.txt
  echo "$name $code"
done
