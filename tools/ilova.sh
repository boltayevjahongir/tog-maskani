#!/bin/bash
# Ish stoliga ikki marta bosib ochiladigan "Tog' Maskani" belgisini yasaydi: bash tools/ilova.sh
# (Godot'ning o'zini ishga tushiradigan kichik ilova; o'yin fayllari shu papkada qoladi.)
set -e
P="$(cd "$(dirname "$0")/.." && pwd)"
A="$HOME/Desktop/Tog' Maskani.app"
T=$(mktemp -d)
rm -rf "$A"
mkdir -p "$A/Contents/MacOS" "$A/Contents/Resources" "$T/i.iconset"
# belgi: manzara suratining o'rtasidan kvadrat
python3 - "$P/screenshots/manzara.jpg" "$T/sq.png" <<'PY'
import sys
from PIL import Image, ImageDraw
im = Image.open(sys.argv[1]).convert("RGB")
w, h = im.size
s = min(w, h)
im = im.crop(((w - s) // 2, 0, (w - s) // 2 + s, s)).resize((1024, 1024), Image.LANCZOS)
mask = Image.new("L", (1024, 1024), 0)
ImageDraw.Draw(mask).rounded_rectangle((60, 60, 964, 964), 200, fill=255)
out = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
out.paste(im, (0, 0), mask)
out.save(sys.argv[2])
PY
for s in 16 32 128 256 512; do
	sips -z $s $s "$T/sq.png" --out "$T/i.iconset/icon_${s}x${s}.png" >/dev/null
	sips -z $((s * 2)) $((s * 2)) "$T/sq.png" --out "$T/i.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$T/i.iconset" -o "$A/Contents/Resources/belgi.icns"
cat > "$A/Contents/MacOS/boshla" <<SH
#!/bin/bash
G=/Applications/Godot.app/Contents/MacOS/Godot
[ -x "\$G" ] || G=/opt/homebrew/bin/godot
exec "\$G" --path "$P" "\$@"
SH
chmod +x "$A/Contents/MacOS/boshla"
cat > "$A/Contents/Info.plist" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Tog' Maskani</string>
<key>CFBundleDisplayName</key><string>Tog' Maskani</string>
<key>CFBundleIdentifier</key><string>org.togmaskani.boshla</string>
<key>CFBundleExecutable</key><string>boshla</string>
<key>CFBundleIconFile</key><string>belgi</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>0.1</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PL
rm -rf "$T"
touch "$A"
echo "tayyor: $A"
