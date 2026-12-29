#!/bin/sh
# EarScene preview. Each runtime is self contained and never edits shell profiles.
set -eu
umask 077
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset PYTHONPATH PYTHONHOME VIRTUAL_ENV HF_HOME HF_HUB_CACHE HF_HUB_OFFLINE
test "$(uname -sm)" = "Darwin arm64" || { echo "Apple Silicon required" >&2; exit 2; }
base="$HOME/.local/share/earscene-preview"
dest="$base/v0.3.0-preview.1"
mkdir -p "$base"
if [ -e "$dest" ]; then
    [ "$(cat "$dest/.release")" = "17d20707a05afe05d8db59c39fa6c774bad4f71e8db0e3bf178ec7c43e4842a4" ] || exit 1
    exec "$dest/earscene" doctor
fi
tmp=$(mktemp -d "$base/.install.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
fetch() {
    echo "Fetching $3" >&2
    curl --proto '=https' --proto-redir '=https' -fsSL --retry 2 --connect-timeout 20 --max-time 600 "$1" -o "$tmp/$3"
    test "$(shasum -a 256 "$tmp/$3" | cut -d ' ' -f1)" = "$2" || { echo "SHA-256 mismatch: $3" >&2; exit 1; }
}
fetch "https://github.com/aderan/englishlearn-builder/releases/download/v0.3.0-preview.1/earscene.zip" "17d20707a05afe05d8db59c39fa6c774bad4f71e8db0e3bf178ec7c43e4842a4" tool.zip
fetch "https://github.com/astral-sh/python-build-standalone/releases/download/20261215/cpython-3.12.16%2B20261215-aarch64-apple-darwin-install_only_stripped.tar.gz" 608715a9847420a9928bdf8d2fb8138b85fdd688880a5f957c25513160597255 python.tar.gz
fetch "https://registry.npmjs.org/@ffmpeg-installer/darwin-arm64/-/darwin-arm64-4.1.5.tgz" 8a4306e64ed3ba3cb5e51093266c8c72f65314bec146c899a50426f21aaa0f44 ffmpeg.tgz
fetch "https://registry.npmjs.org/@ffprobe-installer/darwin-arm64/-/darwin-arm64-5.0.1.tgz" 27069fc32879761968823c3ce5353d3c6573f5df7d83d40b60bc2d878e886d39 ffprobe.tgz
stage="$tmp/release"
mkdir "$stage"
tar -xzf "$tmp/python.tar.gz" -C "$stage"
for tool in ffmpeg ffprobe; do
    tar -xzf "$tmp/$tool.tgz" -C "$stage" "package/$tool"
    chmod 755 "$stage/package/$tool"
    "$stage/package/$tool" -version >/dev/null
done
unzip -q "$tmp/tool.zip" -d "$stage/tool"
"$stage/python/bin/python3.12" -Im pip --isolated --disable-pip-version-check install --no-cache-dir --no-input --only-binary=:all: --require-hashes --timeout 60 --retries 2 -r "$stage/tool/requirements/asr-macos-arm64.lock" >&2
cat > "$stage/earscene" <<'RUN'
#!/bin/sh
set -eu
dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
export PATH="$dir/package:/usr/bin:/bin:/usr/sbin:/sbin"
export PYTHONNOUSERSITE=1 PYTHONDONTWRITEBYTECODE=1
unset PYTHONHOME PYTHONPATH VIRTUAL_ENV HF_HUB_OFFLINE
export HF_HOME="$dir/models" HF_HUB_CACHE="$dir/models/hub"
export EARSCENE_DATA="${EARSCENE_DATA:-$dir/data}"
exec "$dir/python/bin/python3.12" -IB "$dir/tool/earscene.pyc" "$@"
RUN
chmod 755 "$stage/earscene"
"$stage/python/bin/python3.12" -IBc 'import mlx_whisper, jsonschema, pydantic, typer'
printf '%s\n' '17d20707a05afe05d8db59c39fa6c774bad4f71e8db0e3bf178ec7c43e4842a4' > "$stage/.release"
test ! -e "$dest"
mv "$stage" "$dest"
"$dest/earscene" doctor
