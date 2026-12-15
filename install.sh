#!/bin/sh
# AmneziaWG installer for the OpenWrt SNAPSHOT build used by Xiaomi AX6000/IPQ50xx.
# It skips exact installed package versions and refuses incompatible or mismatched installs.

set -eu

RELEASE_TAG="v.1.0.0"
BASE_URL="https://github.com/al3xxx3y/amneziawg-openwrt-ipq50xx/releases/download/${RELEASE_TAG}"

EXPECTED_TARGET="qualcommax/ipq50xx"
EXPECTED_REVISION="r39508-a811fe3100"
EXPECTED_APK_ARCH="aarch64"
EXPECTED_PKG_ARCH="aarch64_cortex-a53"
EXPECTED_KERNEL="6.18.66"
EXPECTED_KERNEL_PKG="kernel-6.18.66~601879a7e2b79e696e4c94d768d5b577-r1"

KEY_PATH="/etc/apk/keys/amneziawg-local.pem"
KEY_SHA256="635764bf2ae5d25adbcffced2ed0ff274b61a3abcdee335dfed0cd5c2e4eed3b"

TOOLS_PKG="amneziawg-tools-3.1.20260812-r1"
TOOLS_FILE="amneziawg-tools-3.1.20260812-r1.apk"
TOOLS_SHA256="92cb6f4eee2cad6e58bc717024079e36e871e83da9ff9e7429e5b6dcc9144518"

KMOD_PKG="kmod-amneziawg-6.18.66.3.1.20261113.02-r1"
KMOD_FILE="kmod-amneziawg-6.18.66.3.1.20261113.02-r1.apk"
KMOD_SHA256="a8c17dbaf5d6dbc92096ba20a4c489a9b48ef361843fc2039109a9d260426a55d"

LUCI_PKG="luci-proto-amneziawg-3.1.1-r2"
LUCI_FILE="luci-proto-amneziawg-3.1.1-r2.apk"
LUCI_SHA256="567cb4c8721d0561426bbf5a371274fe7269c3bc505d2bbff5d5d4d21b4b1015"

fail() {
    echo "ОШИБКА: $*" >&2
    exit 1
}

[ "$(id -u)" = "0" ] || fail "Запустите скрипт от root."

for cmd in ubus jsonfilter apk wget sha256sum; do
    command -v "$cmd" >/dev/null 2>&1 || fail "Не найдена необходимая команда: $cmd"
done

echo "=== Проверка совместимости устройства ==="
BOARD_JSON="$(ubus call system board)" || fail "Не удалось получить сведения о плате."
TARGET="$(printf '%s\n' "$BOARD_JSON" | jsonfilter -e '@.release.target' 2>/dev/null)"
REVISION="$(printf '%s\n' "$BOARD_JSON" | jsonfilter -e '@.release.revision' 2>/dev/null)"
KERNEL="$(uname -r)"
APK_ARCH="$(apk --print-arch 2>/dev/null)"

[ "$TARGET" = "$EXPECTED_TARGET" ] || fail "Неподдерживаемый target: '$TARGET'. Требуется '$EXPECTED_TARGET'."
[ "$REVISION" = "$EXPECTED_REVISION" ] || fail "Другая сборка OpenWrt: '$REVISION'. Требуется '$EXPECTED_REVISION'."
[ "$KERNEL" = "$EXPECTED_KERNEL" ] || fail "Версия ядра '$KERNEL' не совпадает с требуемой '$EXPECTED_KERNEL'."
[ "$APK_ARCH" = "$EXPECTED_APK_ARCH" ] || fail "Архитектура APK '$APK_ARCH' не совпадает с требуемой '$EXPECTED_APK_ARCH'."

if ! apk list --installed | awk -v p="$EXPECTED_KERNEL_PKG" -v a="$EXPECTED_PKG_ARCH" '$1 == p && $2 == a { found=1 } END { exit !found }'; then
    fail "Не найден точный пакет ядра/ABI: $EXPECTED_KERNEL_PKG ($EXPECTED_PKG_ARCH). Установка отменена."
fi

echo "Target:    $TARGET"
echo "Revision:  $REVISION"
echo "Kernel:    $KERNEL"
echo "APK arch:  $APK_ARCH"
echo "Kernel ABI: совпадает"

TMP_DIR="$(mktemp -d /tmp/amneziawg-install.XXXXXX)" || fail "Не удалось создать временный каталог."
trap 'rm -rf "$TMP_DIR"' EXIT HUP INT TERM

echo
echo "=== Проверка ключа подписи ==="
if [ -f "$KEY_PATH" ]; then
    ACTUAL_KEY_SHA="$(sha256sum "$KEY_PATH" | awk '{print $1}')"
    [ "$ACTUAL_KEY_SHA" = "$KEY_SHA256" ] || fail "Файл $KEY_PATH существует, но его SHA256 не совпадает. Ключ не заменён."
    echo "Публичный ключ найден и совпадает."
else
    echo "Публичный ключ отсутствует. Загружаю опубликованный ключ..."
    wget -q -O "$TMP_DIR/public-key.pem" "$BASE_URL/public-key.pem" || fail "Не удалось скачать публичный ключ."
    ACTUAL_KEY_SHA="$(sha256sum "$TMP_DIR/public-key.pem" | awk '{print $1}')"
    [ "$ACTUAL_KEY_SHA" = "$KEY_SHA256" ] || fail "SHA256 публичного ключа не совпадает."
    mkdir -p /etc/apk/keys
    cp "$TMP_DIR/public-key.pem" "$KEY_PATH"
    chmod 0644 "$KEY_PATH"
    echo "Публичный ключ установлен."
fi

check_package() {
    pkg_name="$1"
    expected_id="$2"
    filename="$3"
    expected_sha="$4"

    installed_id="$(apk list --installed | awk -v prefix="${pkg_name}-" 'index($1, prefix) == 1 { print $1; exit }')"

    if [ -n "$installed_id" ]; then
        if [ "$installed_id" = "$expected_id" ]; then
            echo "УЖЕ УСТАНОВЛЕН: $expected_id"
            return 0
        fi
        fail "Установлен $installed_id, а релиз содержит $expected_id. Автоматическая замена запрещена."
    fi

    echo "ОТСУТСТВУЕТ: $expected_id. Загружаю..."
    wget -q -O "$TMP_DIR/$filename" "$BASE_URL/$filename" || fail "Не удалось скачать $filename."
    actual_sha="$(sha256sum "$TMP_DIR/$filename" | awk '{print $1}')"
    [ "$actual_sha" = "$expected_sha" ] || fail "SHA256 не совпадает для $filename."
    echo "SHA256 проверен: $filename"
    INSTALL_FILES="$INSTALL_FILES $TMP_DIR/$filename"
}

INSTALL_FILES=""

echo
echo "=== Проверка установленных пакетов ==="
check_package "amneziawg-tools" "$TOOLS_PKG" "$TOOLS_FILE" "$TOOLS_SHA256"
check_package "kmod-amneziawg" "$KMOD_PKG" "$KMOD_FILE" "$KMOD_SHA256"
check_package "luci-proto-amneziawg" "$LUCI_PKG" "$LUCI_FILE" "$LUCI_SHA256"

if [ -z "$INSTALL_FILES" ]; then
    echo
    echo "Готово: все пакеты нужных версий уже установлены. Изменений не требуется."
    exit 0
fi

echo
echo "=== Установка только отсутствующих пакетов ==="
# APK verifies package signatures using the trusted key in /etc/apk/keys.
# Existing packages are not reinstalled or upgraded.
# shellcheck disable=SC2086
set -- $INSTALL_FILES
apk add "$@" || fail "Установка завершилась ошибкой. Проверьте вывод APK выше."

echo
echo "=== Итоговая проверка ==="
for expected in "$TOOLS_PKG" "$KMOD_PKG" "$LUCI_PKG"; do
    if ! apk list --installed | awk -v p="$expected" '$1 == p { found=1 } END { exit !found }'; then
        fail "После установки не найден пакет $expected."
    fi
    echo "OK: $expected"
done

echo
echo "Готово: все необходимые пакеты установлены."
