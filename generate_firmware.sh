#!/bin/bash
#
#  author: xindong.xu@amlogic.com
#  2023.06.30

TARGET_NAME=$1
BOARD_NAME=$2
DEVICE_DIR=$3
ANDROID_OUTPUT_PATH=$4
REAL_BOARD=$5
LOCAL_DTB=$6
SCP_AML_UPGRADE_IMG=$7
CONFIG_PARALLEL=$8
KERNEL_DIR=$9

echo scripts name: $0
SCRIPTS_PATH=$(dirname "$0")
echo $SCRIPTS_PATH

if [[ "$BOARD_NAME" = "adt4" ]]; then
	DEVICE_ANDL_DIR=device/sei/$BOARD_NAME
elif [ "$BOARD_NAME" = "mercury" ];then
	DEVICE_ANDL_DIR=device/amlogic_car/$BOARD_NAME
elif [ "$BOARD_NAME" = "loki" ];then
	DEVICE_ANDL_DIR=device/hkc/$BOARD_NAME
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

	dtb_size=`du -b $TARGET_NAME-fastboot/dt.img | awk '{print $1}'`

	if [ $dtb_size -ge 184320  ]; then
	    echo "gzip $TARGET_NAME-fastboot/dt.img as >= 180k";
	    mv $TARGET_NAME-fastboot/dt.img $TARGET_NAME-fastboot/dt.img.orig
	    ./out/host/linux-x86/bin/minigzip -c $TARGET_NAME-fastboot/dt.img.orig > $TARGET_NAME-fastboot/dt.img
	    rm $TARGET_NAME-fastboot/dt.img.orig
	fi
fi

$SCRIPTS_PATH/generate_fastboot_zip.sh $TARGET_NAME $BOARD_NAME $ANDROID_OUTPUT_PATH $REAL_BOARD $CONFIG_PARALLEL &

if [ "$SCP_AML_UPGRADE_IMG" == "true" ]; then
if [ -f $DEVICE_ANDL_DIR/upgrade/aml_sdc_burn.ini ];then
    cp -a $DEVICE_ANDL_DIR/upgrade/aml_sdc_burn.ini $TARGET_NAME-img/
else
    cp -a device/amlogic/common/upgrade/aml_sdc_burn.ini $TARGET_NAME-img/
fi
cp -a $ANDROID_OUTPUT_PATH/upgrade/aml_upgrade_package*.conf $TARGET_NAME-img/aml_upgrade_package.conf

if [ $CONFIG_PARALLEL ]; then
	echo "PARALLEL build copy $KERNEL_DIR/$LOCAL_DTB.dtb"
	cp -a $KERNEL_DIR/$LOCAL_DTB.dtb $TARGET_NAME-img/dt.img
else
	if [ -f $ANDROID_OUTPUT_PATH/upgrade/dt.img ]; then
		cp -a $ANDROID_OUTPUT_PATH/upgrade/dt.img $TARGET_NAME-img/dt.img
	elif [ -f ${TARGET_NAME}_target/VENDOR_BOOT/dtb ];then
		ls -l ${TARGET_NAME}_target/VENDOR_BOOT/dtb
		cp -a ${TARGET_NAME}_target/VENDOR_BOOT/dtb $TARGET_NAME-img/dt.img
		ls -l $TARGET_NAME-img/dt.img
	elif [ -f ${TARGET_NAME}_target/BOOT/dtb ];then
		cp -a ${TARGET_NAME}_target/BOOT/dtb $TARGET_NAME-img/dt.img
	fi

	dtb_size2=`du -b $TARGET_NAME-img/dt.img | awk '{print $1}'`
	if [ $dtb_size2 -ge 184320  ]; then
	    echo "gzip $TARGET_NAME-img/dt.img as >= 180k";
	    mv $TARGET_NAME-img/dt.img $TARGET_NAME-img/dt.img.orig
	    if [ -f prebuilts/build-tools/path/linux-x86/gzip ]; then
			./prebuilts/build-tools/path/linux-x86/gzip -c $TARGET_NAME-img/dt.img.orig > $TARGET_NAME-img/dt.img
	    elif [ -f out/host/linux-x86/bin/minigzip]; then
			./out/host/linux-x86/bin/minigzip -c $TARGET_NAME-img/dt.img.orig > $TARGET_NAME-img/dt.img
	    else
			cp $TARGET_NAME-img/dt.img.orig $TARGET_NAME-img/dt.img
	    fi
	    rm $TARGET_NAME-img/dt.img.orig
	fi
fi
if [ -f $DEVICE_ANDL_DIR/upgrade/platform.conf ];then
    cp -a $DEVICE_ANDL_DIR/upgrade/platform.conf $TARGET_NAME-img/
else
    cp -a device/amlogic/common/upgrade/platform.conf $TARGET_NAME-img/
fi
cp -a $DEVICE_DIR/upgrade/u-boot.bin.* $TARGET_NAME-img/
if [ -f $DEVICE_ANDL_DIR/upgrade/usb_flow.aml ];then
    cp -a $DEVICE_ANDL_DIR/upgrade/usb_flow.aml $TARGET_NAME-img/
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

if [ "$TARGET_NAME" = "signed" ]; then
if [ -f $DEVICE_DIR/bootloader_secure.img ]; then
	echo "build secure_boot fw"
	cp $DEVICE_ANDL_DIR/upgrade/aml_upgrade_package_secure.conf $TARGET_NAME-img/aml_upgrade_package.conf
	./vendor/amlogic/common/tools/aml_upgrade/aml_pkg_add_usb_bin.app \
	--appimage-extract-and-run \
	--amlImgPacker vendor/amlogic/common//tools/aml_upgrade/aml_image_v2_packer \
	--unpackDir $TARGET_NAME-img \
	--imageCfg $TARGET_NAME-img/aml_upgrade_package.conf \
	--bootloader $DEVICE_DIR/bootloader.img \
	--output out_publish/aml_upgrade_package_${TARGET_NAME}.img
else
	echo build normal usb fw
	./vendor/amlogic/common/tools/aml_upgrade/aml_image_v2_packer \
	-r $TARGET_NAME-img/aml_upgrade_package.conf \
	$TARGET_NAME-img out_publish/aml_upgrade_package_${TARGET_NAME}.img
fi
else
if [ -f $DEVICE_DIR/bootloader_secure.img ]; then
	echo "build secure_boot fw"
	cp $DEVICE_ANDL_DIR/upgrade/aml_upgrade_package_secure.conf $TARGET_NAME-img/aml_upgrade_package.conf
	./vendor/amlogic/common/tools/aml_upgrade/aml_pkg_add_usb_bin.app \
	--appimage-extract-and-run \
	--amlImgPacker vendor/amlogic/common//tools/aml_upgrade/aml_image_v2_packer \
	--unpackDir $TARGET_NAME-img \
	--imageCfg $TARGET_NAME-img/aml_upgrade_package.conf \
	--bootloader $DEVICE_DIR/bootloader.img \
	--output out_publish/aml_upgrade_package.img
else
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

echo "build $TARGET_NAME firmware OK"
exit 0
