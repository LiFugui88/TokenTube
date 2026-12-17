#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

cc=(xcrun clang -arch arm64 -mmacosx-version-min=13.0 -fobjc-arc -O2 -framework Cocoa)
render=("${cc[@]}" -framework ScreenSaver -framework QuartzCore -framework Accelerate src/Tube.m)

case "${1:-}" in
  saver)
    name=TokenTubeClassic
    bundle=build/$name.saver
    ;;
  desktop)
    command -v ffmpeg >/dev/null || { echo "Install FFmpeg to build the desktop app." >&2; exit 1; }
    name=TokenTubeDesktop
    bundle=build/$name.app
    ;;
  *) echo "Usage: bash scripts/build.sh {saver|desktop}" >&2; exit 1 ;;
esac

resources=$bundle/Contents/Resources
exe=$bundle/Contents/MacOS/$name
mkdir -p "$bundle/Contents/MacOS" "$resources"
cp "src/$name.plist" "$bundle/Contents/Info.plist"
cp LICENSE ThirdParty/LobeIcons-LICENSE.txt "$resources/"

if [[ $1 == saver ]]; then
  cp assets/mark*.png "$resources/"
  "${render[@]}" -DBAKE_IMAGES -o build/bake
  build/bake
  "${render[@]}" -bundle -o "$exe"
else
  "${cc[@]}" src/icon.m -o build/icon
  build/icon
  mkdir -p build/TokenTubeCRT.iconset
  for size in 16 32 128 256 512; do
    base=build/TokenTubeCRT.iconset/icon_${size}x${size}
    sips -Z "$size" build/master.png --out "$base.png" >/dev/null
    sips -Z "$((size*2))" build/master.png --out "$base@2x.png" >/dev/null
  done
  iconutil -c icns build/TokenTubeCRT.iconset -o "$resources/TokenTubeCRT.icns"

  "${render[@]}" -DRENDER_VIDEO -o build/frames
  for size in 2560x1440 3456x2234; do
    width=${size%x*}
    echo "Rendering $size wallpaper"
    build/frames "$width" "${size#*x}" | ffmpeg -y -loglevel error \
      -f rawvideo -pix_fmt rgba -s "$size" -r 24 -i - \
      -vf 'scale=out_color_matrix=bt709,format=nv12' \
      -colorspace bt709 -color_primaries bt709 -color_trc bt709 \
      -c:v hevc_videotoolbox -tag:v hvc1 -b:v 13M -g 48 -bf 0 \
      -an -movflags +faststart "$resources/$width.mov"
  done
  "${cc[@]}" -framework AVFoundation -framework CoreMedia -framework QuartzCore src/Desk.m -o "$exe"
fi

codesign --force --sign - "$bundle"
codesign --verify --strict "$bundle"
echo "Built $bundle"
