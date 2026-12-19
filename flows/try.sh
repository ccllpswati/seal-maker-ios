#!/bin/bash
# Use the app in the simulator as a person would: flows/try.sh <simulator id>. Pictures and saved files go to out/.
set -euo pipefail
phone=$1 app=com.crosscoderllp.sealmaker
export MAESTRO_CLI_NO_ANALYTICS=1 MAESTRO_DISABLE_UPDATE_CHECK=1 MAESTRO_CLI_ANALYSIS_NOTIFICATION_DISABLED=true MAESTRO_DRIVER_STARTUP_TIMEOUT=300000
flow() { maestro --udid "$phone" test --no-ansi --test-output-dir "out/$1" "flows/$1.yaml"; }
online() { curl -s -o /dev/null -m 8 https://seals.crosscoderllp.com/; }
docs() { echo "$(xcrun simctl get_app_container "$phone" $app data)/Documents"; }
finish() { sudo pfctl -d 2>/dev/null || true; cp -R "$(docs)" out/Documents 2>/dev/null || true; }
trap finish EXIT

online || { echo "No network to begin with"; exit 1; }
flow online
# With the keyboard gone the page is back in its place: its green edge is at the bottom of the screen, not a pale strip.
sips -s format bmp "$(find out/online -name 1-designs.png | head -1)" --out out/designs.bmp >/dev/null
python3 - out/designs.bmp <<'P'
import struct, sys
b = open(sys.argv[1], 'rb').read(); at, = struct.unpack('<I', b[10:14]); w, h, _, bits = struct.unpack('<iiHH', b[18:30]); row = (w * bits // 8 + 3) // 4 * 4
y, x = 30, w // 20  # up from the bottom edge, left of the bar that iOS draws there
blue, green, red = b[at + (y if h > 0 else -h - 1 - y) * row + x * bits // 8:][:3]; print('bottom edge', red, green, blue)
assert abs(red - 0x17) < 24 and abs(green - 0x47) < 24 and abs(blue - 0x3b) < 24, 'The page is not in its place after the keyboard closed'
P
rm out/designs.bmp
python3 - "$(docs)" <<'P'
import pathlib, re, struct, sys
d = pathlib.Path(sys.argv[1]); names = sorted(f.name for f in d.iterdir() if f.suffix in ('.png', '.pdf')); print(names)
for n in ('kaveri-mills-llp-company-seal.png', 'kaveri-mills-llp-company-seal-2.png'):
    b = (d / n).read_bytes(); w, h = struct.unpack('>II', b[16:24]); print(n, w, h)
    assert b[:8] == b'\x89PNG\r\n\x1a\n' and w > 900 and b.rstrip().endswith(b'IEND\xaeB`\x82')
pdf, = [f for f in d.iterdir() if f.suffix == '.pdf']
box = [float(x) for x in re.search(rb'/MediaBox\s*\[([^\]]+)\]', pdf.read_bytes())[1].split()]; print(pdf.name, box)
assert all(abs(v - 40 / 25.4 * 72) < 0.5 for v in box[2:])  # 40 mm
P

# The simulator uses the Mac's network, so that is what goes. Only the Mac's own loopback stays.
printf 'pass quick on lo0 all\nblock drop quick all\n' | sudo pfctl -q -ef -
online && { echo "The network is still there"; exit 1; }
echo "Network off"
flow offline
sudo pfctl -d
[ -s "$(docs)/kaveri-mills-llp-company-seal-3.png" ]
echo "All passed"
