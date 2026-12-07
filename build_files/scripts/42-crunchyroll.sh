#!/usr/bin/env bash
set -euo pipefail

# Unofficial standalone Crunchyroll client. The AppImage bundles the Castlabs
# Electron runtime required for Widevine-protected playback.
app_version=2.4.1
app_sha256=8324de7882e8e361ee13b6d8506fcbefb7080389366e761dad66fad922ef4d5d
app_url="https://github.com/pulkitmundra/crunchyroll-ubuntu-desktop/releases/download/v${app_version}/Crunchyroll_Ubuntu_Desktop-${app_version}-x86_64.AppImage"
app_dir=/usr/libexec/crunchyroll
app_path="$app_dir/Crunchyroll.AppImage"

if [[ "$(uname -m)" != x86_64 ]]; then
    echo 'The pinned Crunchyroll AppImage is only available for x86_64.' >&2
    exit 1
fi

# AppImage type 2 runtime dependency.
dnf5 install -y fuse

work_dir=$(mktemp -d)
trap 'rm -rf -- "$work_dir"' EXIT
download="$work_dir/Crunchyroll.AppImage"

curl --fail --location --retry 3 \
    --output "$download" \
    "$app_url"
printf '%s  %s\n' "$app_sha256" "$download" | sha256sum --check
chmod 0755 "$download"

install -d -m 0755 "$app_dir"
install -m 0755 "$download" "$app_path"

# Reuse the icon shipped by the verified AppImage.
(
    cd "$work_dir"
    "$download" --appimage-extract \
        usr/share/icons/hicolor/256x256/apps/io.github.pulkitmundra.crunchyroll_ubuntu_desktop.png \
        >/dev/null
)
install -Dm0644 \
    "$work_dir/squashfs-root/usr/share/icons/hicolor/256x256/apps/io.github.pulkitmundra.crunchyroll_ubuntu_desktop.png" \
    /usr/share/icons/hicolor/256x256/apps/crunchyroll.png

cat >/usr/bin/crunchyroll <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

exec /usr/libexec/crunchyroll/Crunchyroll.AppImage "$@"
EOF
chmod 0755 /usr/bin/crunchyroll

cat >/usr/share/applications/crunchyroll.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Crunchyroll
Comment=Unofficial Crunchyroll desktop client
Exec=crunchyroll %U
TryExec=crunchyroll
Icon=crunchyroll
Terminal=false
StartupWMClass=crunchyroll-linux
Categories=AudioVideo;Video;Player;TV;
Keywords=crunchyroll;anime;streaming;video;
EOF

test -x "$app_path"
test -x /usr/bin/crunchyroll
test -r /usr/share/applications/crunchyroll.desktop
test -r /usr/share/icons/hicolor/256x256/apps/crunchyroll.png
