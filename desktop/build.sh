#!/usr/bin/env bash
# Baut die Desktop-App für das System, auf dem das Skript läuft (kein Cross-Build, PyInstaller kann das nicht):
# Oberfläche, gebündelter Server, Tauri-Hülle.
# Voraussetzungen: uv, Node.js, Rust (rustup); macOS: Xcode-Kommandozeilenwerkzeuge; Linux: siehe desktop/README.md.
# Ergebnis macOS: desktop/src-tauri/target/release/bundle/macos/Procurator Capsularum.app
# Ergebnis Linux: ein .deb unter .../bundle/deb/, mit makepkg (Arch) zusätzlich ein Paket unter desktop/build/pkg/
set -euo pipefail
cd "$(dirname "$0")/.."

case "$(uname -s)" in
  Darwin) default_bundles=app ;;
  Linux) default_bundles=deb ;;
  *) echo "Nicht unterstütztes System: $(uname -s)" >&2; exit 1 ;;
esac
bundles="${BUNDLES:-$default_bundles}"

# Rustup aus Homebrew oder pacman-Umfeld liegt nicht immer im PATH, ein Install unter ~/.cargo/bin schon.
for dir in /opt/homebrew/opt/rustup/bin /usr/local/opt/rustup/bin "$HOME/.cargo/bin"; do
  [ -d "$dir" ] && PATH="$dir:$PATH"
done
command -v cargo >/dev/null || { echo "Rust fehlt (https://rustup.rs, danach: rustup default stable)." >&2; exit 1; }

echo "1/3 Oberfläche bauen"
(cd web && npm ci && npm run build)

echo "2/3 Server bündeln (PyInstaller)"
uv run --no-dev --group desktop --extra claude pyinstaller desktop/pc-server.spec --noconfirm \
  --distpath desktop/build/dist --workpath desktop/build/work

echo "3/3 App bauen (Tauri)"
(cd desktop && npm ci && npx tauri build --bundles "$bundles")

target="${CARGO_TARGET_DIR:-$PWD/desktop/src-tauri/target}"
echo "Fertig: $target/release/bundle/"

# Arch: Tauri kennt kein pacman-Paket, darum die Dateien des .deb neu verpacken.
if [ "$(uname -s)" = Linux ] && command -v makepkg >/dev/null && [[ ",$bundles," == *,deb,* ]]; then
  echo "Arch-Paket bauen (makepkg)"
  version="$(node -p 'require("./desktop/src-tauri/tauri.conf.json").version')"
  data=("$target/release/bundle/deb/"*"_${version}_"*/data)
  [ -d "${data[0]}" ] || { echo "Inhalt des .deb nicht gefunden unter $target/release/bundle/deb/" >&2; exit 1; }
  out="$PWD/desktop/build/pkg"
  PC_VERSION="$version" PC_DATA="$(cd "${data[0]}" && pwd)" PC_LICENSE="$PWD/LICENSE" \
    PKGDEST="$out" BUILDDIR="$PWD/desktop/build/makepkg" \
    makepkg --dir desktop/linux --force --clean --nodeps
  echo "Installieren: sudo pacman -U $out/procurator-capsularum-${version}-1-x86_64.pkg.tar.zst"
fi
