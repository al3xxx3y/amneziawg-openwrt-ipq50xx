# AmneziaWG для kuncy7 / Xiaomi AX6000 (IPQ50xx)

Отдельная сборка пакетов AmneziaWG из репозитория **2Grey** для конкретной версии прошивки **kuncy7**. Модуль ядра собирается из точного исходного дерева kuncy7, а не из обычного OpenWrt SDK, чтобы сохранить совпадение kernel ABI.

## Последняя целевая сборка

- Release: `AWG_25.12.7_for_ipq50xx-2026.12.21`
- 2Grey source: `2Grey/awg-openwrt`, tag `v25.12.7`
- kuncy7 source: `kuncy7/openwrt-nss-edma`
- kuncy7 target release: `ipq50xx-2026.12.21`
- Target: `qualcommax/ipq50xx`
- Profile: `std`
- Device config: Xiaomi AX6000
- Architecture: `aarch64_cortex-a53`
- Kernel: `6.18.68`
- Kernel ABI: `d4999ed997a991625a7ccdb9041b4bf0`

## Пакеты последней сборки

- `amneziawg-tools-3.1.20260812-r1.apk`
- `kmod-amneziawg-6.18.68.3.1.20261113.02-r2.apk`
- `luci-proto-amneziawg-3.1.1-r2.apk`

Файлы, публичный ключ, сведения о сборке и SHA256 находятся в разделе [Releases](https://github.com/al3xxx3y/amneziawg-openwrt-ipq50xx/releases).

## Проверка совместимости

Перед установкой обязательно сверьте:
```sh
ubus call system board
uname -r
apk info kernel
apk --print-arch
```

Совпадения одной только версии ядра недостаточно. Пакет `kmod-amneziawg` подходит только к ядру с тем же ABI. Не устанавливайте его на другую ревизию kuncy7 или другую сборку OpenWrt.

## Подпись и контрольные суммы

Каждый APK подписывается ключом проекта и проверяется тем же публичным ключом до публикации. В релиз прикладываются:

- три подписанных APK;
- `public-key.pem` для проверки подписи на роутере;
- `SHA256SUMS`;
- `build-info.txt` с точными исходными commit и kernel ABI.

Приватный ключ хранится только в GitHub Actions Secret и не должен попадать в репозиторий или релиз.

## Установка

Не используйте старый `install.sh` из релиза `v.1.1.0` для новой сборки: он жёстко привязан к прежнему ядру `6.18.66` и прежнему ABI. Инструкция и установщик для новой сборки должны быть обновлены отдельно после проверки текущего релиза.

## Назначение

Это пользовательская сборка для конкретного устройства и конкретного kernel ABI. Она не предназначена для произвольных устройств, версий kuncy7 или OpenWrt.
