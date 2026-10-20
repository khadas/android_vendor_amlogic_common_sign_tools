#!/bin/bash
#
#  author: xindong.xu@amlogic.com
#  2023.06.30

function compress() {
file=$1
FILE_DIR=${file%/*}
FILE_NAME=${file##*/}

file_type=`file $1 | cut -d " " -f 2`
echo "$1 file_type: $file_type"

if [ "$(head -c 4 $1)" = "ZSTD" ]; then
	echo "skip gzip $1 as AMFC zstd dtb"
	return
fi

# skip if already compressed (bzip2/xz/lzma/lz4/lzop/zstd/gzip...)
if file $1 | grep -qi "compressed"; then
	echo "skip gzip $1 as already compressed"
	return
fi

if [ $file_type != "gzip" ]; then
	echo "null gzip filem check size"
	dtb_size2=`du -b $1 | awk '{print $1}'`
	if [ $dtb_size2 -ge 184320  ]; then
		echo "gzip $1 as >= 180k";
		mv $1 $1.orig
		if [ -f prebuilts/build-tools/path/linux-x86/gzip ]; then
			./prebuilts/build-tools/path/linux-x86/gzip -c $1.orig > $1
		elif [ -f out/host/linux-x86/bin/minigzip ]; then
			./out/host/linux-x86/bin/minigzip -c $TARGET_NAME-img/$1.orig > $1
		else
			cp $1.orig $1
		fi
		rm $1.orig
	fi
fi
}

TARGET_NAME=$1
BOARD_NAME=$2
DEVICE_DIR=$3
ANDROID_OUTPUT_PATH=$4
REAL_BOARD=$5
LOCAL_DTB=$6
BUILD_AML_UPGRADE_IMG=$7
KERNEL_VERSION=$8
CONFIG_PARALLEL=$9
KERNEL_DIR=${10}

echo scripts name: $0
SCRIPTS_PATH=$(dirname "$0")
echo $SCRIPTS_PATH

echo "KERNEL_VERSION: $KERNEL_VERSION"
echo "KERNEL_DIR: $KERNEL_DIR"
echo "REAL_BOARD: $REAL_BOARD"

if [[ "$REAL_BOARD" = "adt4" ]]; then
	DEVICE_ANDL_DIR=device/sei/$BOARD_NAME/bootloader/$KERNEL_VERSION
elif [[ "$REAL_BOARD" = "adt4_lowram_4k" ]]; then
	DEVICE_ANDL_DIR=device/sei/$BOARD_NAME/bootloader/$KERNEL_VERSION/lowram_4k
elif [[ "$REAL_BOARD" = "adt4_lowram" ]]; then
	DEVICE_ANDL_DIR=device/sei/$BOARD_NAME/bootloader/$KERNEL_VERSION/lowram
elif [[ "$REAL_BOARD" = "adt5" ]]; then
	DEVICE_ANDL_DIR=device/sei/$BOARD_NAME
elif [[ "$REAL_BOARD" = "adt5_64_only" ]]; then
	DEVICE_ANDL_DIR=device/sei/$BOARD_NAME/bootloader_64_only
elif [[ "$REAL_BOARD" = "adt5_32_only" ]]; then
	DEVICE_ANDL_DIR=device/sei/$BOARD_NAME/bootloader_32_only
elif [ "$BOARD_NAME" = "mercury" ];then
	DEVICE_ANDL_DIR=device/amlogic_car/$BOARD_NAME
elif [ "$BOARD_NAME" = "venus" ];then
	DEVICE_ANDL_DIR=device/amlogic_car/$BOARD_NAME
elif [ "$BOARD_NAME" = "loki" ];then
	DEVICE_ANDL_DIR=device/hkc/$BOARD_NAME
elif [ "$BOARD_NAME" = "SNA" ];then
	DEVICE_ANDL_DIR=device/sdmc/SNA
elif [ "$BOARD_NAME" = "XNA" ];then
	DEVICE_ANDL_DIR=device/sdmc/XNA
elif [ "$BOARD_NAME" = "YOC" ];then
	DEVICE_ANDL_DIR=device/sdmc/YOC
elif [ "$BOARD_NAME" = "coffey" ];then
	DEVICE_ANDL_DIR=device/sdmc/coffey
elif [[ "$BOARD_NAME" =~ "SDMCX5MGTVDS" ]];then
	DEVICE_ANDL_DIR=device/sdmc/SDMCX5MGTVDS
elif [ "$BOARD_NAME" = "daisy" ];then
	DEVICE_ANDL_DIR=device/amlogic/$BOARD_NAME
	if [ ! -d DEVICE_ANDL_DIR ]; then
		DEVICE_ANDL_DIR=device/amlogic/refplus5/$BOARD_NAME
	fi
elif [ "$BOARD_NAME" = "SW14_N" ];then
	DEVICE_ANDL_DIR=device/amlogic/refplus5/alameda
else
	DEVICE_ANDL_DIR=device/amlogic/$BOARD_NAME
fi

echo "start build $TARGET_NAME firmware"

./out/host/linux-x86/bin/img_from_target_files ${TARGET_NAME}_target.zip $TARGET_NAME-img.zip

if [ $? -ne 0 ]; then
	echo "build $TARGET_NAME img zip ERROR"
	exit 1
fi
echo "build $TARGET_NAME img zip OK"

unzip -o -q $TARGET_NAME-img.zip -d $TARGET_NAME-img
rm $TARGET_NAME-img.zip

cp -a $TARGET_NAME-img $TARGET_NAME-fastboot
rm -rf $TARGET_NAME-fastboot/aml* $TARGET_NAME-fastboot/dt.img $TARGET_NAME-fastboot/platform.conf $TARGET_NAME-fastboot/super.img
rm -rf $TARGET_NAME-fastboot/u-boot* $TARGET_NAME-fastboot/usb_flow* $TARGET_NAME-fastboot/userdata.img

if [ -f $TARGET_NAME-fastboot/cache.img ];then
	rm -rf $TARGET_NAME-fastboot/cache.img
fi

if [ -f $ANDROID_OUTPUT_PATH/gpt.bin ];then
	cp -a $ANDROID_OUTPUT_PATH/gpt.bin $TARGET_NAME-fastboot/
else
	if [ -f ${TARGET_NAME}_target/VENDOR_BOOT/dtb ];then
		cp -a ${TARGET_NAME}_target/VENDOR_BOOT/dtb $TARGET_NAME-fastboot/dt.img
	elif [ -f ${TARGET_NAME}_target/BOOT/dtb ];then
		cp -a ${TARGET_NAME}_target/BOOT/dtb $TARGET_NAME-fastboot/dt.img
	fi
	compress $TARGET_NAME-fastboot/dt.img
fi

$SCRIPTS_PATH/generate_fastboot_zip.sh $TARGET_NAME $BOARD_NAME $ANDROID_OUTPUT_PATH $REAL_BOARD $DEVICE_DIR $CONFIG_PARALLEL &

if [ "$BUILD_AML_UPGRADE_IMG" == "true" ]; then
if [ -f $ANDROID_OUTPUT_PATH/upgrade/aml_sdc_burn.ini ];then
    echo "cp -a $ANDROID_OUTPUT_PATH/upgrade/aml_sdc_burn.ini $TARGET_NAME-img/"
	cp -a $ANDROID_OUTPUT_PATH/upgrade/aml_sdc_burn.ini $TARGET_NAME-img/
elif [ -f $DEVICE_ANDL_DIR/upgrade/aml_sdc_burn.ini ];then
    echo "cp -a $DEVICE_ANDL_DIR/upgrade/aml_sdc_burn.ini $TARGET_NAME-img/"
    cp -a $DEVICE_ANDL_DIR/upgrade/aml_sdc_burn.ini $TARGET_NAME-img/
elif [ -f $DEVICE_DIR/upgrade/aml_sdc_burn.ini ];then
    echo "cp -a $DEVICE_ANDL_DIR/upgrade/aml_sdc_burn.ini $TARGET_NAME-img/"
    cp -a $DEVICE_ANDL_DIR/upgrade/aml_sdc_burn.ini $TARGET_NAME-img/
else
    echo "cp -a device/amlogic/common/upgrade/aml_sdc_burn.ini $TARGET_NAME-img/"
    cp -a device/amlogic/common/upgrade/aml_sdc_burn.ini $TARGET_NAME-img/
fi

echo "cp -a $ANDROID_OUTPUT_PATH/upgrade/aml_upgrade_package*.conf $TARGET_NAME-img/aml_upgrade_package.conf"
cp -a $ANDROID_OUTPUT_PATH/upgrade/aml_upgrade_package*.conf $TARGET_NAME-img/aml_upgrade_package.conf

if [[ $CONFIG_PARALLEL = "true" ]]; then
	echo "PARALLEL build copy $KERNEL_DIR/$LOCAL_DTB.dtb"
	cp -a $KERNEL_DIR/$LOCAL_DTB.dtb $TARGET_NAME-img/dt.img
else
	if [ -f $ANDROID_OUTPUT_PATH/upgrade/dt.img ]; then
		cp -a $ANDROID_OUTPUT_PATH/upgrade/dt.img $TARGET_NAME-img/dt.img
	elif [ -f ${TARGET_NAME}_target/VENDOR_BOOT/dtb ];then
		ls -l ${TARGET_NAME}_target/VENDOR_BOOT/dtb
		cp -a ${TARGET_NAME}_target/VENDOR_BOOT/dtb $TARGET_NAME-img/dt.img
		ls -l $TARGET_NAME-img/dt.img
		compress $TARGET_NAME-img/dt.img
	elif [ -f ${TARGET_NAME}_target/BOOT/dtb ];then
		cp -a ${TARGET_NAME}_target/BOOT/dtb $TARGET_NAME-img/dt.img
		compress $TARGET_NAME-img/dt.img
	fi

fi

if [ -f $ANDROID_OUTPUT_PATH/upgrade/platform.conf ];then
	echo "cp -a $ANDROID_OUTPUT_PATH/upgrade/platform.conf $TARGET_NAME-img/"
	cp -a $ANDROID_OUTPUT_PATH/upgrade/platform.conf $TARGET_NAME-img/
elif [ -f $DEVICE_ANDL_DIR/upgrade/platform.conf ];then
	echo "cp -a $DEVICE_ANDL_DIR/upgrade/platform.conf $TARGET_NAME-img/"
    cp -a $DEVICE_ANDL_DIR/upgrade/platform.conf $TARGET_NAME-img/
elif [ -f $DEVICE_DIR/upgrade/platform.conf ];then
	echo "cp -a $DEVICE_DIR/upgrade/platform.conf $TARGET_NAME-img/"
	cp -a $DEVICE_DIR/upgrade/platform.conf $TARGET_NAME-img/
else
	echo "cp -a device/amlogic/common/upgrade/platform.conf $TARGET_NAME-img/"
    cp -a device/amlogic/common/upgrade/platform.conf $TARGET_NAME-img/
fi

if [ -d $DEVICE_DIR/upgrade ];then
if [ "$CONFIG_NORMAL_UBOOT" != "true" ];then
if [ "$BOARD_NAME" = "SW14_N" ];then
if [ "$CONFIG_BUILD_VARIANT" == "user" ];then
	echo "cp -a $DEVICE_DIR/bootloader/sign_user/upgrade/u-boot.bin.* $TARGET_NAME-img/"
	cp -a $DEVICE_DIR/bootloader/sign_user/upgrade/u-boot.bin.sd.bin.device.signed $TARGET_NAME-img/u-boot.bin.sd.bin.signed
	cp -a $DEVICE_DIR/bootloader/sign_user/upgrade/u-boot.bin.usb.device.signed $TARGET_NAME-img/u-boot.bin.usb.signed
else
	echo "cp -a $DEVICE_DIR/bootloader/sign_userdebug/upgrade/u-boot.bin.* $TARGET_NAME-img/"
	cp -a $DEVICE_DIR/bootloader/sign_userdebug/upgrade/u-boot.bin.sd.bin.device.signed $TARGET_NAME-img/u-boot.bin.sd.bin.signed
	cp -a $DEVICE_DIR/bootloader/sign_userdebug/upgrade/u-boot.bin.usb.device.signed $TARGET_NAME-img/u-boot.bin.usb.signed
fi
else
	echo "cp -a $DEVICE_DIR/upgrade/u-boot.bin.* $TARGET_NAME-img/"
	cp -a $DEVICE_DIR/upgrade/u-boot.bin.* $TARGET_NAME-img/
fi
else
	echo "cp -a $DEVICE_DIR/normal_uboot/upgrade/u-boot.bin.* $TARGET_NAME-img/"
	cp -a $DEVICE_DIR/normal_uboot/upgrade/u-boot.bin.* $TARGET_NAME-img/
fi
elif [ -d $DEVICE_ANDL_DIR/upgrade ];then
if [ "$CONFIG_NORMAL_UBOOT" != "true" ];then
if [ "$BOARD_NAME" = "SW14_N" ];then
if [ "$CONFIG_BUILD_VARIANT" == "user" ];then
	echo "cp -a $DEVICE_DIR/bootloader/sign_user/upgrade/u-boot.bin.* $TARGET_NAME-img/"
	cp -a $DEVICE_DIR/bootloader/sign_user/upgrade/u-boot.bin.sd.bin.device.signed $TARGET_NAME-img/u-boot.bin.sd.bin.signed
	cp -a $DEVICE_DIR/bootloader/sign_user/upgrade/u-boot.bin.usb.device.signed $TARGET_NAME-img/u-boot.bin.usb.signed
else
	echo "cp -a $DEVICE_DIR/bootloader/sign_userdebug/upgrade/u-boot.bin.* $TARGET_NAME-img/"
	cp -a $DEVICE_DIR/bootloader/sign_userdebug/upgrade/u-boot.bin.sd.bin.device.signed $TARGET_NAME-img/u-boot.bin.sd.bin.signed
	cp -a $DEVICE_DIR/bootloader/sign_userdebug/upgrade/u-boot.bin.usb.device.signed $TARGET_NAME-img/u-boot.bin.usb.signed
fi
else
	echo "cp -a $DEVICE_ANDL_DIR/upgrade/u-boot.bin.* $TARGET_NAME-img/"
	cp -a $DEVICE_ANDL_DIR/upgrade/u-boot.bin.* $TARGET_NAME-img/
fi
else
	echo "cp -a $DEVICE_ANDL_DIR/normal_uboot/upgrade/u-boot.bin.* $TARGET_NAME-img/"
	cp -a $DEVICE_ANDL_DIR/normal_uboot/upgrade/u-boot.bin.* $TARGET_NAME-img/
fi
fi

if [[ "$REAL_BOARD" = "adt5_64_only" ]] || [[ "$REAL_BOARD" = "adt5_32_only" ]]; then
	echo "cp -a $DEVICE_ANDL_DIR/upgrade/u-boot.bin.* $TARGET_NAME-img/"
	cp -a $DEVICE_ANDL_DIR/upgrade/u-boot.bin.sd.bin.device.signed $TARGET_NAME-img/u-boot.bin.sd.bin.signed
	cp -a $DEVICE_ANDL_DIR/upgrade/u-boot.bin.usb.device.signed $TARGET_NAME-img/u-boot.bin.usb.signed
fi

if [ -f $ANDROID_OUTPUT_PATH/upgrade/usb_flow.aml ];then
    cp -a $ANDROID_OUTPUT_PATH/upgrade/usb_flow.aml $TARGET_NAME-img/
elif [ -f $DEVICE_ANDL_DIR/upgrade/usb_flow.aml ];then
    cp -a $DEVICE_ANDL_DIR/upgrade/usb_flow.aml $TARGET_NAME-img/
elif [ -f $DEVICE_DIR/upgrade/usb_flow.aml ];then
    cp -a $DEVICE_DIR/upgrade/usb_flow.aml $TARGET_NAME-img/
else
    cp -a device/amlogic/common/upgrade/usb_flow.aml $TARGET_NAME-img/
fi

if [ -f $ANDROID_OUTPUT_PATH/gpt.bin ];then
cp -a $ANDROID_OUTPUT_PATH/gpt.bin $TARGET_NAME-img/
fi

./out/host/linux-x86/bin/build_super_image -v ${TARGET_NAME}_target $TARGET_NAME-img/super.img

if [ $? -ne 0 ]; then
	echo "build $TARGET_NAME super.img ERROR"
	exit 1
fi

if [ "$BOARD_NAME" = "SW14_N" ];then
if [ "$CONFIG_BUILD_VARIANT" == "user" ];then
	BOOTLOADER_SECURE_DIR=$DEVICE_DIR/bootloader/sign_user
else
	BOOTLOADER_SECURE_DIR=$DEVICE_DIR/bootloader/sign_userdebug
fi
else
if [[ "$REAL_BOARD" = "adt5_64_only" ]] || [[ "$REAL_BOARD" = "adt5_32_only" ]]; then
	BOOTLOADER_SECURE_DIR=$DEVICE_ANDL_DIR
else
	BOOTLOADER_SECURE_DIR=$DEVICE_DIR
fi
fi

echo "BOOTLOADER_SECURE_DIR: $BOOTLOADER_SECURE_DIR"

if [ "$TARGET_NAME" = "signed" ]; then
if [ -f $BOOTLOADER_SECURE_DIR/bootloader_secure.img ] && [ "$CONFIG_NORMAL_UBOOT" != "true" ]; then
	echo "build secure_boot fw"
	if [ -f $DEVICE_ANDL_DIR/upgrade/aml_upgrade_package_secure.conf ]; then
		cp $DEVICE_ANDL_DIR/upgrade/aml_upgrade_package_secure.conf $TARGET_NAME-img/aml_upgrade_package.conf
	elif [ -f $DEVICE_DIR/upgrade/aml_upgrade_package_secure.conf ]; then
		cp $DEVICE_DIR/upgrade/aml_upgrade_package_secure.conf $TARGET_NAME-img/aml_upgrade_package.conf
	elif [ -f device/amlogic/common/upgrade/aml_upgrade_package_secure.conf ]; then
		cp device/amlogic/common/upgrade/aml_upgrade_package_secure.conf $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/factory_boot.img ]; then
		echo "delete factory_boot.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/factory_boot.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/bist.img ]; then
		echo "delete bist.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/bist.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/oem.img ]; then
		echo "delete oem.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/oem.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/init_boot.img ]; then
		echo "delete init_boot.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/init_boot.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/tvdata.img ]; then
		echo "delete tvdata.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/tvdata.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/odm_ext.img ]; then
		echo "delete odm_ext.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/odm_ext.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/production_ext.img ]; then
		echo "delete production_ext.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/production_ext.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/logo.img ]; then
		echo "delete logo.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/logo.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/vbmeta_vendor.img ]; then
		echo "delete vbmeta_vendor.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/vbmeta_vendor.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	APPIMAGE_TMP=$(mktemp -d)
	TMPDIR=$APPIMAGE_TMP ./vendor/amlogic/common/tools/aml_upgrade/aml_pkg_add_usb_bin.app \
	--appimage-extract-and-run \
	--amlImgPacker vendor/amlogic/common//tools/aml_upgrade/aml_image_v2_packer \
	--unpackDir $TARGET_NAME-img \
	--imageCfg $TARGET_NAME-img/aml_upgrade_package.conf \
	--bootloader $BOOTLOADER_SECURE_DIR/bootloader.img \
	--output out_publish/aml_upgrade_package_${TARGET_NAME}.img
	APP_RET=$?
	rm -rf $APPIMAGE_TMP
	(exit $APP_RET)
else
	echo build normal usb fw
	if [ ! -f $TARGET_NAME-img/factory_boot.img ]; then
		echo "delete factory_boot.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/factory_boot.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/bist.img ]; then
		echo "delete bist.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/bist.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/oem.img ]; then
		echo "delete oem.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/oem.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/init_boot.img ]; then
		echo "delete init_boot.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/init_boot.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/tvdata.img ]; then
		echo "delete tvdata.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/tvdata.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/odm_ext.img ]; then
		echo "delete odm_ext.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/odm_ext.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/production_ext.img ]; then
		echo "delete production_ext.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/production_ext.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/logo.img ]; then
		echo "delete logo.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/logo.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/vbmeta_vendor.img ]; then
		echo "delete vbmeta_vendor.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/vbmeta_vendor.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	./vendor/amlogic/common/tools/aml_upgrade/aml_image_v2_packer \
	-r $TARGET_NAME-img/aml_upgrade_package.conf \
	$TARGET_NAME-img out_publish/aml_upgrade_package_${TARGET_NAME}.img
fi
else
if [ -f $BOOTLOADER_SECURE_DIR/bootloader_secure.img ] && [ "$CONFIG_NORMAL_UBOOT" != "true" ]; then
	echo "build secure_boot fw"
	if [ -f $DEVICE_ANDL_DIR/upgrade/aml_upgrade_package_secure.conf ]; then
		cp $DEVICE_ANDL_DIR/upgrade/aml_upgrade_package_secure.conf $TARGET_NAME-img/aml_upgrade_package.conf
	elif [ -f $DEVICE_DIR/upgrade/aml_upgrade_package_secure.conf ]; then
		cp $DEVICE_DIR/upgrade/aml_upgrade_package_secure.conf $TARGET_NAME-img/aml_upgrade_package.conf
	elif [ -f device/amlogic/common/upgrade/aml_upgrade_package_secure.conf ]; then
		cp device/amlogic/common/upgrade/aml_upgrade_package_secure.conf $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/factory_boot.img ]; then
		echo "delete factory_boot.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/factory_boot.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/bist.img ]; then
		echo "delete bist.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/bist.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/oem.img ]; then
		echo "delete oem.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/oem.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/init_boot.img ]; then
		echo "delete init_boot.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/init_boot.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/tvdata.img ]; then
		echo "delete tvdata.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/tvdata.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/odm_ext.img ]; then
		echo "delete odm_ext.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/odm_ext.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/production_ext.img ]; then
		echo "delete production_ext.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/production_ext.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/logo.img ]; then
		echo "delete logo.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/logo.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/vbmeta_vendor.img ]; then
		echo "delete vbmeta_vendor.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/vbmeta_vendor.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	APPIMAGE_TMP=$(mktemp -d)
	TMPDIR=$APPIMAGE_TMP ./vendor/amlogic/common/tools/aml_upgrade/aml_pkg_add_usb_bin.app \
	--appimage-extract-and-run \
	--amlImgPacker vendor/amlogic/common//tools/aml_upgrade/aml_image_v2_packer \
	--unpackDir $TARGET_NAME-img \
	--imageCfg $TARGET_NAME-img/aml_upgrade_package.conf \
	--bootloader $BOOTLOADER_SECURE_DIR/bootloader.img \
	--output out_publish/aml_upgrade_package.img
	APP_RET=$?
	rm -rf $APPIMAGE_TMP
	(exit $APP_RET)
else
	if [ ! -f $TARGET_NAME-img/factory_boot.img ]; then
		echo "delete factory_boot.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/factory_boot.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/bist.img ]; then
		echo "delete bist.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/bist.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/oem.img ]; then
		echo "delete oem.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/oem.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/init_boot.img ]; then
		echo "delete init_boot.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/init_boot.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/tvdata.img ]; then
		echo "delete tvdata.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/tvdata.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/odm_ext.img ]; then
		echo "delete odm_ext.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/odm_ext.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/production_ext.img ]; then
		echo "delete production_ext.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/production_ext.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/logo.img ]; then
		echo "delete logo.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/logo.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	if [ ! -f $TARGET_NAME-img/vbmeta_vendor.img ]; then
		echo "delete vbmeta_vendor.img in $TARGET_NAME-img/aml_upgrade_package.conf"
		sed -i "/vbmeta_vendor.img/d" $TARGET_NAME-img/aml_upgrade_package.conf
	fi
	./vendor/amlogic/common/tools/aml_upgrade/aml_image_v2_packer \
	-r $TARGET_NAME-img/aml_upgrade_package.conf \
	$TARGET_NAME-img out_publish/aml_upgrade_package.img
fi
fi

if [ $? -ne 0 ]; then
	echo "build $TARGET_NAME usb burn fw ERROR"
	exit 1
fi
fi

wait
if [ $? -ne 0 ]; then
	echo "build $TARGET_NAME fastboot zip ERROR"
	exit 1
fi

echo "build $TARGET_NAME firmware OK"
exit 0
