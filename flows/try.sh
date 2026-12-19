#!/bin/bash
# Use the app in the simulator as a person would: flows/try.sh <simulator id>. Pictures and saved files go to out/.
set -euo pipefail
phone=$1 app=com.crosscoderllp.sealmaker
export MAESTRO_CLI_NO_ANALYTICS=1 MAESTRO_DISABLE_UPDATE_CHECK=1 MAESTRO_CLI_ANALYSIS_NOTIFICATION_DISABLED=true MAESTRO_DRIVER_STARTUP_TIMEOUT=300000
flow() { maestro --udid "$phone" test --no-ansi --test-output-dir "out/$1" "flows/$1.yaml"; }
online() { curl -s -o /dev/null -m 8 https://seals.crosscoderllp.com/; }
docs() { echo "$(xcrun simctl get_app_container "$phone" $app data)/Documents"; }
finish() {
  sudo pfctl -d 2>/dev/null || true
  # Seen once: the simulator's graphics hung, and the page was blank for 15 seconds through no fault of its own.
  grep -rhoE --include=device-simulator.log 'GPUProcess with PID [0-9]+ became unresponsive' out | sed 's/^/Blank pictures may be the simulator, not the app: /' || true
  cp -R "$(docs)" out/Documents 2>/dev/null || true
}
trap finish EXIT

online || { echo "No network to begin with"; exit 1; }
flow online
# Where the page is: not pushed up under the clock while typing, and back in its place afterwards.
for n in 0-start 1-designs 1-search 2-typing; do sips -s format bmp "$(find out/online -name $n.png | head -1)" --out "out/$n.bmp" >/dev/null; done
python3 - <<'P'
import struct
def rows(name):
    b = open(f'out/{name}.bmp', 'rb').read(); at, = struct.unpack('<I', b[10:14]); w, h, _, bits = struct.unpack('<iiHH', b[18:30])
    n = w * bits // 8; step = (n + 3) // 4 * 4; r = [b[at + i * step:][:n] for i in range(abs(h))]
    return (r[::-1] if h > 0 else r), bits // 8
start, after = rows('0-start')[0], rows('1-designs')[0]
part = range(len(start) * 8 // 100, len(start) * 18 // 100)  # the title and the line under it
off = sum(abs(a - b) for y in part for a, b in zip(start[y], after[y])) / sum(len(start[y]) for y in part); print('title moved by', round(off, 2))
bad = ['the page is not in its place after the keyboard closed'] if off > 3 else []
for name in ('1-search', '2-typing'):
    r, size = rows(name); x = len(r[4]) // size // 20 * size; blue, green, red = r[4][x:x + 3]; print(name, 'top edge', red, green, blue)
    if max(abs(red - 0x17), abs(green - 0x47), abs(blue - 0x3b)) > 24: bad.append(f'{name}: the page is under the clock')
assert not bad, bad
P
rm out/*.bmp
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
