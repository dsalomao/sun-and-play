#!/usr/bin/env bash
# Read-only WSL probe for game-dev setup. Writes nothing, changes nothing.
set +e

echo "== identity =="
echo "user=$(whoami) home=$HOME shell=$SHELL"
echo

echo "== distro =="
. /etc/os-release 2>/dev/null
echo "${PRETTY_NAME:-unknown} (${VERSION_CODENAME:-?})"
uname -srm
echo

echo "== disk =="
df -h / /mnt/c 2>/dev/null | awk 'NR==1 || /\/$/ || /mnt\/c/'
echo

echo "== toolchain =="
for t in git python3 pip3 dotnet gcc make cmake clang scons pkg-config godot godot4 code; do
  p=$(command -v "$t" 2>/dev/null)
  if [ -n "$p" ]; then printf '%-12s %s\n' "$t" "$p"; else printf '%-12s MISSING\n' "$t"; fi
done
echo

echo "== versions =="
git --version 2>/dev/null
python3 --version 2>/dev/null
[ -x "$(command -v dotnet)" ] && dotnet --list-sdks 2>/dev/null
echo

echo "== display / GUI (WSLg) =="
echo "DISPLAY=${DISPLAY:-<unset>}"
echo "WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-<unset>}"
echo "XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-<unset>}"
ls /tmp/.X11-unix 2>/dev/null
echo

echo "== gpu =="
ls -l /dev/dri 2>/dev/null || echo "no /dev/dri"
command -v nvidia-smi >/dev/null && nvidia-smi --query-gpu=name,driver_version --format=csv,noheader 2>/dev/null
echo

echo "== opengl =="
command -v glxinfo >/dev/null && glxinfo -B 2>&1 | head -12 || echo "glxinfo MISSING"
echo

echo "== vulkan =="
command -v vulkaninfo >/dev/null && vulkaninfo --summary 2>&1 | head -25 || echo "vulkaninfo MISSING"
echo

echo "== audio =="
ls /mnt/wslg 2>/dev/null
echo "PULSE_SERVER=${PULSE_SERVER:-<unset>}"
echo

echo "== watcher limits =="
sysctl fs.inotify.max_user_watches fs.inotify.max_user_instances 2>/dev/null
echo

echo "== wsl config =="
cat /etc/wsl.conf 2>/dev/null || echo "no /etc/wsl.conf"
echo

echo "== project path on windows mount =="
ls -ld /mnt/c/code/game-dev 2>/dev/null
echo

echo "== home inventory =="
ls -a "$HOME" 2>/dev/null | head -20
