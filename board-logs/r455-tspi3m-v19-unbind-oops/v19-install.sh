#!/bin/sh
# r455: kernel A (v7.4-rc4 + v19 rocket 1-8 + iommu bank fix, fork CI run
# 48192916384) installed BESIDE 7.3.5-edge on the TSPI 3M. Nothing of the
# old kernel is removed; only the Image, dtb and uInitrd links move.
# Rollback: cd /boot && ln -sfn vmlinuz-7.3.5-edge-rockchip64 Image &&
#   ln -sfn dtb-7.3.5-edge-rockchip64 dtb && ln -sfn uInitrd-7.3.5-edge-rockchip64 uInitrd
set -eu
D=/home/gahingwoo/v19a
cd $D
rm -rf x && mkdir x
dpkg-deb -x linux-image-*.deb x
dpkg-deb -x linux-dtb-*.deb x
V=$(ls x/lib/modules/)
echo "version $V"
[ ! -e /lib/modules/$V ] || { echo "modules $V already there"; exit 1; }
cp -a x/lib/modules/$V /lib/modules/
cp -a x/boot/vmlinuz-$V x/boot/config-$V x/boot/System.map-$V /boot/
DT=$(ls -d x/boot/dtb-* | head -1)
cp -a $DT /boot/
cp rk3576-lckfb-tspi-3m.dtb /boot/$(basename $DT)/rockchip/rk3576-lckfb-tspi-3m.dtb
depmod $V
update-initramfs -c -k $V
mkimage -A arm64 -O linux -T ramdisk -C gzip -n uInitrd -d /boot/initrd.img-$V /boot/uInitrd-$V
cd /boot
ln -sfn vmlinuz-$V Image
ln -sfn $(basename $DT) dtb
ln -sfn uInitrd-$V uInitrd
ls -la /boot | grep -E "Image|dtb|uInitrd"
md5sum /boot/dtb/rockchip/rk3576-lckfb-tspi-3m.dtb
sync
echo INSTALLED
