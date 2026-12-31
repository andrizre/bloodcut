#!/bin/sh
# Rakit paket Arch .pkg.tar.zst dari binary yang sudah dibangun (./build.sh).
umask 022
# wgpu-native dibundel di /usr/lib/bloodcut karena tidak ada di repo resmi Arch.
set -eu
root="$(cd "$(dirname "$0")/../.." && pwd)"
version="${VERSION:-0.2.0}"
pkgrel="${PKGREL:-1}"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/usr/bin" "$stage/usr/lib/bloodcut" \
  "$stage/usr/share/applications" "$stage/usr/share/icons/hicolor/scalable/apps" \
  "$stage/usr/share/licenses/bloodcut" "$stage/usr/share/doc/bloodcut"
install -m755 "$root/bloodcut" "$stage/usr/bin/bloodcut"
install -m755 "$root/bloodcut-gui" "$stage/usr/lib/bloodcut/bloodcut-gui-bin"
wgpu="${WGPU_LIB:-$HOME/.local/wgpu-native/lib/libwgpu_native.so}"
[ -f "$wgpu" ] || wgpu=/usr/local/lib/libwgpu_native.so
install -m755 "$wgpu" "$stage/usr/lib/bloodcut/libwgpu_native.so"
cat > "$stage/usr/bin/bloodcut-gui" <<'WRAP'
#!/bin/sh
export LD_LIBRARY_PATH="/usr/lib/bloodcut${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec /usr/lib/bloodcut/bloodcut-gui-bin "$@"
WRAP
chmod 755 "$stage/usr/bin/bloodcut-gui"
install -m644 "$root/packaging/arch/bloodcut.desktop" "$stage/usr/share/applications/bloodcut.desktop"
install -m644 "$root/packaging/arch/bloodcut.svg" "$stage/usr/share/icons/hicolor/scalable/apps/bloodcut.svg"
install -m644 "$root/LICENSE" "$stage/usr/share/licenses/bloodcut/LICENSE"
install -m644 "$root/README.md" "$stage/usr/share/doc/bloodcut/README.md"
size="$(du -sb "$stage" | cut -f1)"
cat > "$stage/.PKGINFO" <<EOF2
pkgname = bloodcut
pkgbase = bloodcut
pkgver = $version-$pkgrel
pkgdesc = Editor video berbahasa Blood di atas FFmpeg: CLI + GUI native pkg/ui ala CapCut
url = https://github.com/andrizre/bloodcut
builddate = $(date +%s)
packager = andrizre
size = $size
arch = x86_64
license = MIT
depend = ffmpeg
depend = harfbuzz
depend = freetype2
depend = fontconfig
depend = wayland
depend = libxkbcommon
depend = libxcb
depend = vulkan-icd-loader
depend = glibc
depend = gcc-libs
optdepend = vulkan-driver: renderer GPU untuk GUI (atau mesa lavapipe)
optdepend = zenity: file picker GUI
optdepend = kdialog: file picker GUI alternatif
optdepend = ttf-dejavu: font judul/teks di video
EOF2
python3 - "$stage" <<'PY'
import hashlib, os, pathlib, sys
stage = pathlib.Path(sys.argv[1])
lines = ["#mtree"]
for path in sorted(stage.rglob("*")):
    rel = "./" + str(path.relative_to(stage))
    st = path.lstat()
    if path.is_dir():
        lines.append(f"{rel} time={int(st.st_mtime)}.0 type=dir uid=0 gid=0 mode={oct(st.st_mode)[-3:]}")
    elif path.is_file() and rel != "./.MTREE":
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        lines.append(f"{rel} time={int(st.st_mtime)}.0 type=file uid=0 gid=0 mode={oct(st.st_mode)[-3:]} size={st.st_size} sha256digest={digest}")
(stage / ".MTREE").write_text("\n".join(lines) + "\n")
PY
mkdir -p "$root/dist"
out="$root/dist/bloodcut-$version-$pkgrel-x86_64.pkg.tar.zst"
find "$stage" -type d -exec chmod 755 {} +
tar --sort=name --owner=0 --group=0 --numeric-owner -cf - -C "$stage" .PKGINFO .MTREE usr | zstd -q -f -19 -o "$out"
echo "$out"
