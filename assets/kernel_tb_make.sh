#!/bin/bash
echo -e "\033[32m-----------------build_kernel_tb.sh start-------------------\033[0m"
kernel_dir=$(realpath $1)
kernel_patch_dir=$(dirname $(realpath $0))
cp $kernel_patch_dir/base64.o $kernel_patch_dir/verify_rootfs.a $kernel_dir/init
cp $kernel_patch_dir/kernel_hi3519dv500.patch $kernel_dir
cp $kernel_dir/../OBJ/linux-5.10/.config $kernel_dir
## modify kernel config file, set CONFIG_CRYPTO_RSA=y,CONFIG_DRIVERS_HDF=n

sed -i 's|# CONFIG_CRYPTO_RSA is not set|CONFIG_CRYPTO_RSA=y|' $kernel_dir/.config
sed -i 's|# CONFIG_CRYPTO_SM2 is not set|CONFIG_CRYPTO_SM2=y|' $kernel_dir/.config
sed -i 's|CONFIG_DRIVERS_HDF=y|CONFIG_DRIVERS_HDF=n|' $kernel_dir/.config
cd $kernel_dir/init
patch -Np1 < ../kernel_hi3519dv500.patch
cd $kernel_dir
make ARCH=arm64 CROSS_COMPILE="aarch64-v01c01-linux-musl-" -j4 uImage