# AmneziaWG для OpenWrt IPQ50xx

Сборка пакетов AmneziaWG для OpenWrt SNAPSHOT, target `qualcommax/ipq50xx` (в том числе Xiaomi AX6000 на Qualcomm IPQ5018).

## Установка

1. Подключитесь к роутеру по SSH под пользователем `root`.
2. Скопируйте и выполните в SSH-терминале команду:

```sh
wget -O /tmp/awg-install.sh https://raw.githubusercontent.com/al3xxx3y/amneziawg-openwrt-ipq50xx/main/install.sh && sh /tmp/awg-install.sh
```

Скрипт проверит совместимость устройства, версию и ABI ядра, подпись и контрольные суммы пакетов, а также наличие уже установленных пакетов. Если нужные версии уже установлены, повторно устанавливать их не будет.

Прямая ссылка на скрипт: `https://raw.githubusercontent.com/al3xxx3y/amneziawg-openwrt-ipq50xx/main/install.sh`.

> **Важно:** установщик рассчитан на сборку, указанную ниже. На других ревизиях OpenWrt или с другим ABI ядра он остановится, не устанавливая пакеты.

## Сведения о сборке

- OpenWrt: SNAPSHOT
- Revision: `r39508-a811fe3100`
- Commit: `a811fe3100f4d424893bacb4ff632e4f530ad517`
- Target: `qualcommax/ipq50xx`
- Architecture: `aarch64_cortex-a53`
- Kernel: `6.18.66`
- AmneziaWG source commit: `63ed35de3d3f135b17e8eae0b84949e7700303be`

## Собранные пакеты

- `amneziawg-tools-3.1.20260812-r1.apk`
- `luci-proto-amneziawg-3.1.1-r2.apk`
- `kmod-amneziawg-6.18.66.3.1.20261113.02-r1.apk`

Бинарные APK опубликованы в разделе [Releases](https://github.com/al3xxx3y/amneziawg-openwrt-ipq50xx/releases).

## Проверка целевого устройства

Для ручной проверки на роутере выполните:

```sh
ubus call system board
uname -r
apk info kernel
```

Не устанавливайте `kmod-amneziawg` на устройство с другим ABI ядра.

## Контрольные суммы

SHA256 опубликованных сборок приведены в файле [SHA256SUMS](SHA256SUMS).

## Зависимости

Для работы модуля могут потребоваться пакеты ядра криптографии и UDP-туннелирования, совместимые с тем же ABI, в частности:

- `kmod-crypto-lib-chacha20`
- `kmod-crypto-lib-chacha20poly1305`
- `kmod-crypto-lib-curve25519`
- `kmod-crypto-lib-poly1305`
- `kmod-udptunnel4`
- `kmod-udptunnel6`

Проверьте зависимости APK и наличие соответствующих пакетов в репозиториях именно вашей сборки OpenWrt.

## Безопасность

- Никогда не публикуйте приватный ключ подписи.
- Публичный ключ для проверки подписи APK опубликован в разделе [Releases](https://github.com/al3xxx3y/amneziawg-openwrt-ipq50xx/releases).
- Всегда проверяйте SHA256 загруженных файлов перед установкой.

## Назначение

Это пользовательская сборка пакетов для конкретной платформы и версии OpenWrt. Она предоставляется без гарантии совместимости с другими устройствами, ядрами и сборками.
