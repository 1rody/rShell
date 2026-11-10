#!/bin/bash
# Builds a Pop!_OS 24.04 ISO with rShell preinstalled. Needs RS_PW (sudo password) in the environment.
set -eu
WORK=${WORK:-/mnt/HDD/rShell-iso}; R=$(cd "$(dirname "$0")/.." && pwd); T=$HOME/.local/share/rshell-tools
s() { printf '%s\n' "$RS_PW" | sudo -S -p '' "$@"; }
mkdir -p "$WORK"; cd "$WORK"
s apt-get install -y -q squashfs-tools xorriso patchelf >/dev/null
J=$(curl -fsSL https://api.pop-os.org/builds/24.04/nvidia)
U=$(echo "$J" | python3 -c 'import json,sys;print(json.load(sys.stdin)["url"])'); H=$(echo "$J" | python3 -c 'import json,sys;print(json.load(sys.stdin)["sha_sum"])'); echo "base: $U"
curl -fL --retry 8 -C - -s -o base.iso "$U" || true
echo "$H  base.iso" | sha256sum -c -
SQ=$(xorriso -indev base.iso -find / -name filesystem.squashfs 2>/dev/null | tr -d "'" | head -1); D=$(dirname "$SQ"); echo "squashfs: $SQ"
rm -rf ex; mkdir ex; xorriso -osirrox on -indev base.iso -extract "$SQ" ex/fs.sq -extract /md5sum.txt ex/md5 2>/dev/null; xorriso -osirrox on -indev base.iso -extract "$D/filesystem.size" ex/size 2>/dev/null || true; chmod -R u+w ex
s rm -rf root payload; rm -rf skel; s unsquashfs -q -n -d root ex/fs.sq
mkdir -p payload/qt; cp -a $T/qs payload/qs; cp -a $T/qt/6.10.3/gcc_64/lib $T/qt/6.10.3/gcc_64/plugins $T/qt/6.10.3/gcc_64/qml payload/qt/
find payload -name '*.debug' -delete; rm -rf payload/qt/lib/cmake payload/qt/lib/pkgconfig payload/qt/lib/metatypes payload/qt/lib/objects*; find payload/qt/lib -maxdepth 1 \( -name '*.a' -o -name '*.prl' -o -name '*.la' \) -delete
strip --strip-debug payload/qs/bin/quickshell; patchelf --set-rpath '$ORIGIN/../../qt/lib' payload/qs/bin/quickshell
mkdir -p ex/t; printf 'import Quickshell\nShellRoot { Component.onCompleted: console.log("PAYLOAD_OK") }\n' > ex/t/shell.qml
QT_QPA_PLATFORM=wayland timeout 4 payload/qs/bin/quickshell -p ex/t 2>&1 | grep -c PAYLOAD_OK
printf '#!/bin/bash\nexport PATH="$HOME/.local/bin:$PATH"\nexec "$HOME/.local/bin/rice-desktop" start\n' > payload/rshell-start; chmod 755 payload/rshell-start
H2=$WORK/skel; mkdir -p "$H2/.config/cosmic/com.system76.CosmicPanel/v1" "$H2/.local/share/fonts"
HOME="$H2" "$R/install-cosmic.sh" | tail -1
for w in qs quickshell; do printf '#!/bin/bash\nexport QT_QPA_PLATFORM=wayland\nexec /opt/rshell/qs/bin/quickshell "$@"\n' > "$H2/.local/bin/$w"; done
sed -i 's#^Exec=.*#Exec=/opt/rshell/rshell-start#' "$H2/.config/autostart/rshell.desktop"; rm -f "$H2/.config/rice/repo"
cp -r "$HOME/.local/share/fonts/shadows-shell" "$H2/.local/share/fonts/"
s mkdir -p root/opt/rshell; s cp -a payload/. root/opt/rshell/; s cp -a skel/. root/etc/skel/; s chown -R root:root root/opt/rshell root/etc/skel
s rm -f new.sq; s nice mksquashfs root new.sq -comp zstd -Xcompression-level 15 -b 1M -noappend -no-progress -quiet
s du -sx --block-size=1 root | cut -f1 > ex/newsize
s chown "$USER" new.sq
M=$(md5sum new.sq | cut -d' ' -f1); sed -i -E "s#^[0-9a-f]{32}( +\.$SQ)\$#$M\1#" ex/md5
A=(-map new.sq "$SQ" -map ex/md5 /md5sum.txt)
if [ -s ex/size ]; then Z=$(md5sum ex/newsize | cut -d' ' -f1); sed -i -E "s#^[0-9a-f]{32}( +\.$D/filesystem.size)\$#$Z\1#" ex/md5; A+=(-map ex/newsize "$D/filesystem.size"); fi
rm -f rShell-PopOS-24.04.iso; xorriso -indev base.iso -outdev rShell-PopOS-24.04.iso -boot_image any replay "${A[@]}" -end 2>&1 | tail -2
xorriso -indev rShell-PopOS-24.04.iso -report_el_torito plain 2>/dev/null | grep -ciE 'boot|efi'
sha256sum rShell-PopOS-24.04.iso > rShell-PopOS-24.04.iso.sha256; ls -la --block-size=M rShell-PopOS-24.04.iso | cut -c24-
s rm -rf root; rm -rf skel payload ex; s rm -f new.sq; echo ISO_DONE
