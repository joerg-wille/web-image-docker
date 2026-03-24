#!/bin/bash
# Usage: ./build.sh [-clean] [-purge] [<JavaFile.java>]
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIST_DIR="$SCRIPT_DIR/dist"

# ── Parse arguments ───────────────────────────────────────────────────────────
DO_CLEAN=false
DO_PURGE=false
JAVA_FILE=""
for arg in "$@"; do
  case "$arg" in
    -clean) DO_CLEAN=true ;;
    -purge) DO_PURGE=true ;;
    *)      JAVA_FILE="$arg" ;;
  esac
done

if [[ "$DO_CLEAN" == false && "$DO_PURGE" == false && -z "$JAVA_FILE" ]]; then
  echo "Usage: ./build.sh [-clean] [-purge] [<JavaFile.java>]"
  exit 1
fi

# ── Clean (no Docker needed) ──────────────────────────────────────────────────
if [[ "$DO_CLEAN" == true ]]; then
  if [[ -n "$JAVA_FILE" ]]; then
    CLASS_NAME="$(basename "${JAVA_FILE%.java}")"
    TARGET="$DIST_DIR/$CLASS_NAME"
    if [[ -d "$TARGET" ]]; then
      echo "Removing $TARGET ..."
      rm -rf "$TARGET"
    else
      echo "Nothing to clean: $TARGET does not exist."
    fi
  else
    if [[ -d "$DIST_DIR" ]]; then
      echo "Removing $DIST_DIR ..."
      rm -rf "$DIST_DIR"
    else
      echo "Nothing to clean: dist/ does not exist."
    fi
  fi
fi

# ── Purge Docker image ────────────────────────────────────────────────────────
if [[ "$DO_PURGE" == true ]]; then
  if ! command -v docker &>/dev/null; then
    echo "Docker is not installed – nothing to purge."
  else
    echo "Removing Docker image 'web-image' ..."
    docker rmi web-image 2>/dev/null && echo "Done." \
      || echo "Image 'web-image' not found or Docker is not running."
  fi
fi

[[ -z "$JAVA_FILE" ]] && exit 0

# ── 1. Docker installed? ──────────────────────────────────────────────────────
if ! command -v docker &>/dev/null; then
  echo "Error: Docker is not installed."
  echo "       Please install Docker Desktop: https://www.docker.com/products/docker-desktop/"
  exit 1
fi

# ── 2. Docker daemon running? (macOS: start Docker Desktop automatically) ─────
if ! docker info &>/dev/null 2>&1; then
  echo "Docker is not running."
  if [[ "$OSTYPE" == "darwin"* ]]; then
    echo "Starting Docker Desktop ..."
    open -a Docker
    echo -n "Waiting for Docker"
    for i in $(seq 1 30); do
      sleep 2
      if docker info &>/dev/null 2>&1; then
        echo " ready."
        break
      fi
      echo -n "."
      if [[ $i -eq 30 ]]; then
        echo ""
        echo "Error: Docker is not ready after 60 seconds."
        echo "       Please start Docker Desktop manually and try again."
        exit 1
      fi
    done
  else
    echo "Error: Docker daemon is not running."
    echo "       On Linux try: sudo systemctl start docker"
    exit 1
  fi
fi

# ── 3. Build image if not present ─────────────────────────────────────────────
IMAGE="web-image"
if ! docker image inspect "$IMAGE" &>/dev/null; then
  echo "Image '$IMAGE' not found – building ..."
  docker build -t "$IMAGE" "$SCRIPT_DIR/docker"
fi

# ── 4. Resolve Java file path relative to repo root ───────────────────────────
ABS_JAVA="$(cd "$(dirname "$JAVA_FILE")" && pwd)/$(basename "$JAVA_FILE")"
REL_JAVA="${ABS_JAVA#$SCRIPT_DIR/}"

# ── 5. Run container ──────────────────────────────────────────────────────────
docker rm -f web-image 2>/dev/null || true
docker run --rm --name web-image \
  -v "$SCRIPT_DIR:/work" \
  -p 8000:8000 \
  web-image "$REL_JAVA"
