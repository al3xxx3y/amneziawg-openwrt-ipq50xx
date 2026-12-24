# AmneziaWG Xiaomi AX6000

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

## Установка

Команда всегда скачивает установщик из последнего опубликованного GitHub Release:

```sh
wget -O /tmp/install-amneziawg.sh https://github.com/al3xxx3y/amneziawg-openwrt-ipq50xx/releases/latest/download/install.sh && sh /tmp/install-amneziawg.sh
```

## Назначение

Это пользовательская сборка для конкретного устройства и конкретного kernel ABI. Она не предназначена для произвольных устройств, версий kuncy7 или OpenWrt.
