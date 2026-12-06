#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
WORKSPACE_DIR="${ZMK_WORKSPACE:-$SCRIPT_DIR/.workspace}"
BUILD_DIR="$SCRIPT_DIR/build"
IMAGE="${ZMK_DOCKER_IMAGE:-zmkfirmware/zmk-build-arm:stable}"

mkdir -p "$WORKSPACE_DIR"

if ! docker version --format '{{.Server.Version}}' >/dev/null; then
    echo "Ошибка: Docker Desktop не запущен или недоступен из WSL." >&2
    exit 1
fi

docker run --rm \
    -e ZEPHYR_BASE=/work/config/zephyr \
    -v "$REPO_ROOT:/config:ro" \
    -v "$WORKSPACE_DIR:/work" \
    -w /work/config \
    "$IMAGE" \
    bash -c '
        set -euo pipefail
        git config --global --add safe.directory "*"

        if [ ! -f /work/config/.west/config ]; then
            mkdir -p /work/config/config
            cp /config/config/west.yml /work/config/config/west.yml
            git init -q /work/config
            git -C /work/config config user.email "docker-build@localhost"
            git -C /work/config config user.name "ZMK Docker Build"
            git -C /work/config add config/west.yml
            git -C /work/config commit -qm "Initialize ZMK manifest"
            west init -l /work/config/config

            success=
            for attempt in 1 2 3 4 5 6 7 8; do
                echo "=== west update: попытка $attempt ==="
                if west update; then
                    success=1
                    break
                fi
                sleep 3
            done
            if [ -z "$success" ]; then
                echo "Не удалось загрузить зависимости ZMK." >&2
                exit 1
            fi
        fi

        # Каждый запуск использует актуальные файлы репозитория, а не старую копию.
        rm -rf /work/config/config
        cp -a /config/config /work/config/config

        west zephyr-export
        mkdir -p /work/artifacts

        build_firmware() {
            local name="$1"
            local shield="$2"
            shift 2

            local snippet=()
            if [ "${1:-}" = "--studio" ]; then
                snippet=(-S studio-rpc-usb-uart)
                shift
            fi

            echo "=== Сборка: $name ==="
            west build -p always -s zmk/app -b nice_nano//zmk -d "/work/build/$name" \
                "${snippet[@]}" -- \
                -DZephyr_DIR=/work/config/zephyr/share/zephyr-package/cmake \
                -DZMK_CONFIG=/work/config/config \
                "-DSHIELD=$shield" \
                "$@"
            cp "/work/build/$name/zephyr/zmk.uf2" "/work/artifacts/$name.uf2"
        }

        build_firmware corne_dongle-nice_nano corne_dongle --studio -DCONFIG_ZMK_STUDIO=y
        build_firmware corne_left-nice_nano "corne_left nice_view_adapter nice_view" \
            -DCONFIG_ZMK_SPLIT=y -DCONFIG_ZMK_SPLIT_ROLE_CENTRAL=n
        build_firmware corne_right-nice_nano "corne_right nice_view_adapter nice_view" \
            -DCONFIG_ZMK_SPLIT=y -DCONFIG_ZMK_SPLIT_ROLE_CENTRAL=n
        build_firmware settings_reset-nice_nano settings_reset
    '

rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"
cp "$WORKSPACE_DIR/artifacts/"*.uf2 "$BUILD_DIR/"

echo
echo "Готовые прошивки:"
ls -lh "$BUILD_DIR/"*.uf2
