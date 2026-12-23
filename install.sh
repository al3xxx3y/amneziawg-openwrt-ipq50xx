#!/bin/sh
# Safe installer for the AmneziaWG kuncy7 IPQ50xx release.
# Run as root on the exact supported kuncy7 build.

set -eu

RELEASE_TAG="AWG_25.12.7_for_ipq50xx-2026.12.21"
BASE_URL="https://github.com/al3xxx3y/amneziawg-openwrt-ipq50xx/releases/download/${RELEASE_TAG}"

EXPECTED_TARGET="qualcommax/ipq50xx"
EXPECTED_KERNEL="6.18.68"
EXPECTED_APK_ARCH="aarch64"
EXPECTED_KEY_SHA256="635764bf2ae5d25adbcffced2ed0ff274b61a3abcdee335dfed0cd5c2e4eed3b"
KEY_PATH="/etc/apk/keys/amneziawg-local.pem"

TOOLS_FILE="amneziawg-tools-3.1.20260812-r1.apk"
KMOD_FILE="kmod-amneziawg-6.18.68.3.1.20261113.02-r2.apk"
LUCI_FILE="luci-proto-amneziawg-3.1.1-r2.apk"

fail() {
    echo "ОШИБКА: $*" >&2
    exit 1
}

[ "$(id -u)" = "0" ] || fail "Запустите скрипт от root."
for cmd in ubus jsonfilter apk wget sha256sum awk grep; do
    command -v "$cmd" >/dev/null 2>&1 || fail "Не найдена команда: $cmd"
done

echo "=== Проверка системы ==="
BOARD_JSON="$(ubus call system board)" || fail "Не удалось получить сведения о плате."
TARGET="$(printf '%s\n' "$BOARD_JSON" | jsonfilter -e '@.release.target' 2>/dev/null || true)"
KERNEL="$(uname -r)"
APK_ARCH="$(apk --print-arch 2>/dev/null)"

[ "$TARGET" = "$EXPECTED_TARGET" ] || fail "Неподдерживаемый target '$TARGET'. Требуется '$EXPECTED_TARGET'."
[ "$KERNEL" = "$EXPECTED_KERNEL" ] || fail "Ядро '$KERNEL' не совпадает с требуемым '$EXPECTED_KERNEL'."
[ "$APK_ARCH" = "$EXPECTED_APK_ARCH" ] || fail "Архитектура APK '$APK_ARCH' не совпадает с '$EXPECTED_APK_ARCH'."

TMP_DIR="$(mktemp -d /tmp/amneziawg-install.XXXXXX)" || fail "Не удалось создать временный каталог."
trap 'rm -rf "$TMP_DIR"' EXIT HUP INT TERM

download() {
    name="$1"
    echo "Загрузка $name"
    wget -q -O "$TMP_DIR/$name" "$BASE_URL/$name" || fail "Не удалось скачать $name."
    [ -s "$TMP_DIR/$name" ] || fail "Файл $name пуст."
}

download "build-info.txt"
download "SHA256SUMS"
download "public-key.pem"
download "$TOOLS_FILE"
download "$KMOD_FILE"
download "$LUCI_FILE"

echo
echo "=== Проверка метаданных релиза ==="
value() {
    sed -n "s/^$1=//p" "$TMP_DIR/build-info.txt" | head -n 1
}
[ "$(value release_tag)" = "$RELEASE_TAG" ] || fail "Тег в build-info.txt не совпадает."
[ "$(value target)" = "$EXPECTED_TARGET" ] || fail "Target в build-info.txt не совпадает."
[ "$(value kernel_package)" = "$(value kmod_kernel_dependency)" ] || fail "Kernel ABI в сборке не совпадает с зависимостью kmod."
case "$(value kernel_package)" in
    "$EXPECTED_KERNEL"~*-r*) ;;
    *) fail "Неожиданная версия/ABI kernel package: $(value kernel_package)" ;;
esac

echo "Проверка SHA256 всех загруженных файлов..."
(
    cd "$TMP_DIR"
    sha256sum -c SHA256SUMS
) || fail "Контрольные суммы APK не прошли проверку."

echo
echo "=== Проверка установленного kernel ABI ==="
KERNEL_PACKAGE="$(value kernel_package)"
if ! apk list --installed | awk -v expected="kernel-$KERNEL_PACKAGE" '$1 == expected { found=1 } END { exit !found }'; then
    fail "Не найден точный установленный пакет kernel-$KERNEL_PACKAGE. Установка отменена."
fi

echo "Target: $TARGET"
echo "Kernel: $KERNEL"
echo "Kernel package: $KERNEL_PACKAGE"
echo "APK architecture: $APK_ARCH"

echo
echo "=== Проверка публичного ключа ==="
ACTUAL_KEY_SHA="$(sha256sum "$TMP_DIR/public-key.pem" | awk '{print $1}')"
[ "$ACTUAL_KEY_SHA" = "$EXPECTED_KEY_SHA256" ] || fail "SHA256 публичного ключа не совпадает."

# Verify signatures with a temporary key directory. Do not modify the router yet.
VERIFY_KEY_DIR="$TMP_DIR/apk-keys"
mkdir -p "$VERIFY_KEY_DIR"
cp "$TMP_DIR/public-key.pem" "$VERIFY_KEY_DIR/public-key.pem"

echo "Проверка криптографических подписей APK..."
for package in "$TOOLS_FILE" "$KMOD_FILE" "$LUCI_FILE"; do
    apk --keys-dir "$VERIFY_KEY_DIR" verify -v "$TMP_DIR/$package" || fail "Подпись $package не прошла проверку."
done

echo
echo "Будут установлены/обновлены следующие пакеты:"
echo "  $TOOLS_FILE"
echo "  $KMOD_FILE"
echo "  $LUCI_FILE"
echo
echo "Скрипт не меняет настройки интерфейсов и не перезапускает сеть."
printf "Продолжить установку? Введите YES: "
read answer
[ "$answer" = "YES" ] || fail "Отменено пользователем."

echo
echo "=== Добавление публичного ключа в систему ==="
mkdir -p /etc/apk/keys
if [ -f "$KEY_PATH" ]; then
    INSTALLED_KEY_SHA="$(sha256sum "$KEY_PATH" | awk '{print $1}')"
    [ "$INSTALLED_KEY_SHA" = "$EXPECTED_KEY_SHA256" ] || fail "В $KEY_PATH уже находится другой ключ. Автоматическая замена запрещена."
else
    cp "$TMP_DIR/public-key.pem" "$KEY_PATH"
    chmod 0644 "$KEY_PATH"
fi

echo
echo "=== Установка пакетов ==="
apk add "$TMP_DIR/$TOOLS_FILE" "$TMP_DIR/$KMOD_FILE" "$TMP_DIR/$LUCI_FILE" || fail "APK сообщил об ошибке установки. Проверьте вывод выше."

echo
echo "=== Итоговая проверка ==="
for package in amneziawg-tools kmod-amneziawg luci-proto-amneziawg; do
    apk list --installed | awk -v prefix="$package-" 'index($1, prefix) == 1 { found=1 } END { exit !found }' || fail "После установки не найден пакет $package."
    echo "OK: $package"
done

echo
echo "Установка завершена. Если модуль ядра был впервые установлен, перезагрузите роутер в удобное время."
