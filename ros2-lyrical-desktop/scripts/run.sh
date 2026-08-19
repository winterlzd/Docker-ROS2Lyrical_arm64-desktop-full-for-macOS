#!/usr/bin/env bash
# =====================================================================
#  run.sh — Start the ROS 2 Lyrical container
#  - Auto-checks XQuartz / xhost / DISPLAY
#  - Auto-builds the image if missing
#  - Forwards commands: ./scripts/run.sh rviz2
#
#  Compatible with macOS bundled bash 3.2 (no `set -u` to avoid spurious
#  unbound-variable reports from 3.2's expansion bug).
# =====================================================================

export LANG="${LANG:-en_US.UTF-8}"
export LC_ALL="${LC_ALL:-en_US.UTF-8}"

# Strict: exit on error, fail on pipeline errors
set -eo pipefail

# ---- Locate project root ----
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"

# ---- Defaults (env-overridable) ----
IMAGE_TAG="${IMAGE_TAG:-ros2-lyrical-desktop:arm64}"
CONTAINER_NAME="${CONTAINER_NAME:-ros2-lyrical}"
ROS_DOMAIN_ID="${ROS_DOMAIN_ID:-0}"
SKIP_XQUARTZ_CHECK="${SKIP_XQUARTZ_CHECK:-0}"

# ---- Color helpers ----
GREEN=$'\033[0;32m'; YELLOW=$'\033[0;33m'; RED=$'\033[0;31m'; NC=$'\033[0m'
say()  { printf "%s[run]%s %s\n" "$GREEN" "$NC" "$*"; }
warn() { printf "%s[warn]%s %s\n" "$YELLOW" "$NC" "$*" >&2; }
die()  { printf "%s[fail]%s %s\n" "$RED" "$NC" "$*" >&2; exit 1; }

# ---- 0. Platform check ----
ARCH="$(uname -m)"
if [[ "$ARCH" != "arm64" ]]; then
    warn "Non-arm64 host ($ARCH); build will still target linux/arm64 and may be slow."
fi

# ---- 0.5 Docker daemon liveness (OrbStack sleeps when idle) ----
if ! docker info >/dev/null 2>&1; then
    cat >&2 <<'EOF'
[fail] Docker daemon is not reachable.
  - OrbStack users: run `open -a OrbStack` to wake the engine
  - Docker Desktop: make sure the whale icon in the menu bar is running
  - Then re-run this script
EOF
    exit 1
fi

# ---- 1. XQuartz check ----
if ! pgrep -x Xquartz >/dev/null 2>&1; then
    cat >&2 <<'EOF'
[warn] XQuartz is not running.
  1) Install: brew install --cask xquartz
  2) XQuartz > Preferences > Security > check "Allow connections from network clients"
  3) Quit XQuartz completely (Cmd-Q) and re-open so the prefs take effect
EOF
    if [[ "$SKIP_XQUARTZ_CHECK" != "1" ]]; then
        read -rp "Continue anyway? [y/N] " ans
        [[ "$ans" =~ ^[Yy]$ ]] || exit 1
    fi
fi

# ---- 2. Allow X11 clients (current session only) ----
if command -v xhost >/dev/null 2>&1; then
    say "Allowing X11 client connections (xhost + 127.0.0.1)"
    xhost + 127.0.0.1 >/dev/null 2>&1 || warn "xhost failed; XQuartz may not be fully up"
else
    warn "xhost not found (install XQuartz to enable GUI forwarding)"
fi

# ---- 3. Build image if missing ----
if ! docker image inspect "$IMAGE_TAG" >/dev/null 2>&1; then
    say "Building image ${IMAGE_TAG} (first run takes 5-15 min)..."
    docker build \
        --platform linux/arm64 \
        -t "$IMAGE_TAG" \
        -f Dockerfile \
        .
else
    say "Image ${IMAGE_TAG} already exists, skipping build"
fi

# ---- 4. Ensure workspace dir ----
mkdir -p "$PROJECT_DIR/ros_ws/src"

# ---- 5. Compose docker args ----
# Use -i always; only add -t when stdin is a TTY
TTY_ARGS=(-i)
if [[ -t 0 ]]; then
    TTY_ARGS=(-it)
fi

DOCKER_ARGS=(
    "${TTY_ARGS[@]}"
    --rm
    --name "$CONTAINER_NAME"
    --network host
    --privileged
    -e "DISPLAY=host.docker.internal:0"
    -e "QT_X11_NO_MITSHM=1"
    -e "XDG_RUNTIME_DIR=/tmp/runtime-root"
    -e "LIBGL_ALWAYS_SOFTWARE=1"
    -e "ROS_DOMAIN_ID=${ROS_DOMAIN_ID}"
    -e "LC_ALL=en_US.UTF-8"
    -e "LANG=en_US.UTF-8"
    -v /tmp/.X11-unix:/tmp/.X11-unix:rw
    -v "$HOME/.Xauthority:/root/.Xauthority:ro"
    -v "$PROJECT_DIR/ros_ws:/root/ros_ws"
    -v /etc/localtime:/etc/localtime:ro
)

# Forward USB devices when present
for dev in /dev/ttyUSB* /dev/ttyACM* /dev/video*; do
    [[ -e "$dev" ]] && DOCKER_ARGS+=(--device "$dev:$dev")
done

# ---- 6. Launch ----
if [[ $# -gt 0 ]]; then
    say "Running in container: $*"
    docker run "${DOCKER_ARGS[@]}" "$IMAGE_TAG" "$@"
else
    say "Starting interactive shell in container"
    docker run "${DOCKER_ARGS[@]}" "$IMAGE_TAG" bash
fi
