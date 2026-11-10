#!/bin/bash
set -eu

ROOT=$(cd "$(dirname "$0")" && pwd)

TOOLS="$HOME/.local/share/rshell-tools"

mkdir -p "$HOME/.local/bin" "$HOME/.config/rice" "$HOME/.local/share/rice" "$HOME/.config/quickshell"

for file in "$ROOT"/bin/*; do
    cp -f "$file" "$HOME/.local/bin/"
    chmod +x "$HOME/.local/bin/$(basename "$file")"
done

for d in "$ROOT"/quickshell/*; do
    cp -rT "$d" "$HOME/.config/quickshell/$(basename "$d")"
done

cp -rT "$ROOT/sounds" "$HOME/.local/share/rice/sounds"
cp -f "$ROOT/assets/icon.png" "$HOME/.local/share/rice/icon.png"
cp -r --update=none "$ROOT"/settings/rice/. "$HOME/.config/rice/"
echo cosmic > "$HOME/.config/rice/wm"
echo "$ROOT" > "$HOME/.config/rice/repo"
cp -f "$ROOT/VERSION" "$HOME/.config/rice/version"

for wrapper in qs quickshell; do
    cat <<'WRAP' > "$HOME/.local/bin/$wrapper"
#!/bin/bash
export QT_QPA_PLATFORM=wayland
exec "$HOME/.local/share/rshell-tools/qs/bin/quickshell" "$@"
WRAP
    chmod +x "$HOME/.local/bin/$wrapper"
done

touch "$HOME/.config/rice/welcome-seen" "$HOME/.config/rice/welcome-off"
mkdir -p "$HOME/.config/autostart"
cat <<'DESKTOP' > "$HOME/.config/autostart/rshell.desktop"
[Desktop Entry]
Type=Application
Name=rShell
Exec=bash -c 'PATH=$HOME/.local/bin:$PATH rice-desktop start'
X-GNOME-Autostart-enabled=true
DESKTOP
P="$HOME/.config/cosmic/com.system76.CosmicPanel/v1/entries"
printf '[]' > "$P"
K="$HOME/.config/cosmic/com.system76.CosmicSettings.Shortcuts/v1"
mkdir -p "$K"
cat <<'SHORTCUTS' > "$K/custom"
{
    (modifiers: [Super], key: "u"): Spawn("bash -c 'PATH=$HOME/.local/bin:$PATH rice-settings'"),
    (modifiers: [Alt], key: "space"): Spawn("bash -c 'PATH=$HOME/.local/bin:$PATH rice-launch'"),
}
SHORTCUTS

echo "rShell installed"
