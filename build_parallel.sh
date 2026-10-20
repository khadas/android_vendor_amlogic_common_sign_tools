#!/bin/bash
#
#  author: xindong.xu@amlogic.com
#  2024.08.27

TARGET_ZIP=$1
KERNEL_DIR=$2
BOARD_NAME=$3
REAL_BOARD=$4
DEVICE_DIR=$5
ANDROID_OUTPUT_PATH=$6
LOCAL_DTB=$7
CUR_DIR=$(pwd)

echo scripts name: $0
SCRIPTS_PATH=$(dirname "$0")
echo $SCRIPTS_PATH

config_file="$SCRIPTS_PATH/config.cfg"

cd $CUR_DIR

	if [[ "$KERNEL_DIR" =~ "5.15" ]]; then
		TARGET_BUILD_KERNEL_VERSION=5.15
	fi

	if [[ "$KERNEL_DIR" =~ "32" ]]; then
		KERNEL_A32_SUPPORT=true
	else
		KERNEL_A32_SUPPORT=false
	fi

	if [[ "$BOARD_NAME" =~ newton ]]; then
		LAUNCH_VERSION=Q
	elif [[ "$BOARD_NAME" =~ franklin ]]; then
		LAUNCH_VERSION=Q
	elif [[ "$BOARD_NAME" = "smith" ]]; then
		LAUNCH_VERSION=R
	fi

	BOARD_AML_SOC_TYPE=$(awk -F "=" '/'${BOARD_NAME}-BOARD_AML_SOC_TYPE'/ {print $2}' $config_file)
	BOARD_AML_SOC_FILE_PATH=$(awk -F "=" '/'${BOARD_NAME}-BOARD_AML_SOC_FILE_PATH'/ {print $2}' $config_file)

	if [[ -z $BOARD_AML_SOC_TYPE ]]; then
    	BOARD_AML_SOC_TYPE=false
    fi

	#Remove trailing spaces
	BOARD_AML_SOC_TYPE=$(echo $BOARD_AML_SOC_TYPE | sed 's/[[:space:]]*$//')
	BOARD_AML_SOC_FILE_PATH=$(echo $BOARD_AML_SOC_FILE_PATH | sed 's/[[:space:]]*$//')

	echo "BOARD_AML_SOC_TYPE: $BOARD_AML_SOC_TYPE"
	echo "BOARD_AML_SOC_FILE_PATH: $BOARD_AML_SOC_FILE_PATH"

	cd $CUR_DIR/normal_target/IMAGES/
	rm -rf boot.img bootloader.img dtbo.img init_boot.img system_dlkm.* vendor_boot.img vendor_dlkm.* *.img *.map

	cd $CUR_DIR/normal_target/PREBUILT_IMAGES/
	rm -rf boot.img dtbo.img

	cd $CUR_DIR

	echo "LAUNCH_VERSION: $LAUNCH_VERSION"
	if [ "$TARGET_BUILD_KERNEL_VERSION" = "5.15" ]; then
		if [ "$LAUNCH_VERSION" = "S" -o "$LAUNCH_VERSION" = "R" ]; then
			echo "launch on S, copy Image.gz & dtbo.img"
			cp -a $KERNEL_DIR/Image.gz $CUR_DIR/normal_target/BOOT/kernel
			cp -a $KERNEL_DIR/dtbo.img $CUR_DIR/normal_target/PREBUILT_IMAGES/dtbo.img
		elif [ "$LAUNCH_VERSION" = "Q" ]; then
			echo "***** copy kernel"
			cp -a $KERNEL_DIR/gki/Image.lzma $CUR_DIR/normal_target/BOOT/kernel
			cp -a $KERNEL_DIR/dtbo.img $CUR_DIR/normal_target/PREBUILT_IMAGES/dtbo.img
			if [ -f $CUR_DIR/normal_target/RECOVERY/kernel ]; then
				cp -a $KERNEL_DIR/gki/Image.lzma $CUR_DIR/normal_target/RECOVERY/kernel
			fi
		else
			if [ "$KERNEL_A32_SUPPORT" = "false" ]; then
				echo "copy boot.img & dtbo.img"
				cp -a $KERNEL_DIR/gki/boot-lz4.img  $CUR_DIR/normal_target/PREBUILT_IMAGES/boot.img
				cp -a $KERNEL_DIR/dtbo.img $CUR_DIR/normal_target/PREBUILT_IMAGES/dtbo.img
			fi

			if [ "$KERNEL_A32_SUPPORT" = "true" ]; then
				echo "copy dtbo.img"
				cp -a $KERNEL_DIR/uImage $CUR_DIR/normal_target/BOOT/kernel
				cp -a $KERNEL_DIR/dtbo.img $CUR_DIR/normal_target/PREBUILT_IMAGES/dtbo.img
			fi
		fi
	else
		echo "kernel 5.4"
		cp -a $KERNEL_DIR/Image.gz $CUR_DIR/normal_target/BOOT/kernel
		cp -a $KERNEL_DIR/dtbo.img $CUR_DIR/normal_target/PREBUILT_IMAGES/dtbo.img
	fi

	rm -rf $CUR_DIR/normal_target/RADIO/bootloader.img
	if [ -f $ANDROID_OUTPUT_PATH/gpt.bin ]; then
		echo "patch gbt to bootloader"
		if [ -f $DEVICE_DIR/bootloader_secure.img ]; then
			bootloader_size=`du -b $DEVICE_DIR/bootloader_secure.img | awk '{print $1}'`
			if [ $bootloader_size -ge 1 ]; then
				echo "dd if=$DEVICE_DIR/bootloader_secure.img of=$CUR_DIR/normal_target/RADIO/bootloader.img"
				dd if=$DEVICE_DIR/bootloader_secure.img of=$CUR_DIR/normal_target/RADIO/bootloader.img
			else
				echo "dd if=$DEVICE_DIR/bootloader.img of=$CUR_DIR/normal_target/RADIO/bootloader.img"
				dd if=$DEVICE_DIR/bootloader.img of=$CUR_DIR/normal_target/RADIO/bootloader.img
			fi
		else
			echo "dd if=$DEVICE_DIR/bootloader.img of=$CUR_DIR/normal_target/RADIO/bootloader.img"
			dd if=$DEVICE_DIR/bootloader.img of=$CUR_DIR/normal_target/RADIO/bootloader.img
		fi
		dd if=$ANDROID_OUTPUT_PATH/gpt.bin of=$CUR_DIR/normal_target/RADIO/bootloader.img bs=512 seek=7935
	else
		if [[ "$REAL_BOARD" =~ franklin_hybrid ]];then
			echo "cp device/amlogic/${BOARD_NAME}/${REAL_BOARD}/bootloader.img $CUR_DIR/normal_target/RADIO/bootloader.img"
			cp device/amlogic/${BOARD_NAME}/${REAL_BOARD}/bootloader.img $CUR_DIR/normal_target/RADIO/bootloader.img
		else
			if [ -f $DEVICE_DIR/bootloader_secure.img ]; then
				bootloader_size=`du -b $DEVICE_DIR/bootloader_secure.img | awk '{print $1}'`
				if [ $bootloader_size -ge 1 ]; then
					echo "cp $DEVICE_DIR/bootloader_secure.img $CUR_DIR/normal_target/RADIO/bootloader.img"
					cp $DEVICE_DIR/bootloader_secure.img $CUR_DIR/normal_target/RADIO/bootloader.img
				else
					echo "cp $DEVICE_DIR/bootloader.img $CUR_DIR/normal_target/RADIO/bootloader.img"
					cp $DEVICE_DIR/bootloader.img $CUR_DIR/normal_target/RADIO/bootloader.img
				fi
			else
				echo "cp $DEVICE_DIR/bootloader.img $CUR_DIR/normal_target/RADIO/bootloader.img"
				cp $DEVICE_DIR/bootloader.img $CUR_DIR/normal_target/RADIO/bootloader.img
			fi
		fi
	fi

	if [ "$TARGET_BUILD_KERNEL_VERSION" = "5.15" -a "$KERNEL_A32_SUPPORT" = "false" ]; then
		echo "copy $CUR_DIR/normal_target/SYSTEM_DLKM"
		rm -rf $CUR_DIR/normal_target/SYSTEM_DLKM/lib/modules/*
		cp -a $KERNEL_DIR/gki/lib/modules/* $CUR_DIR/normal_target/SYSTEM_DLKM/lib/modules/
		cp -a $KERNEL_DIR/system_dlkm.modules.load $CUR_DIR/normal_target/SYSTEM_DLKM/lib/modules/
		if [ -d $CUR_DIR/normal_target/VENDOR_DLKM/lib/modules/ ]; then
			cp -a $KERNEL_DIR/system_dlkm.modules.load $CUR_DIR/normal_target/VENDOR_DLKM/lib/modules/
		else
			cp -a $KERNEL_DIR/system_dlkm.modules.load $CUR_DIR/normal_target/VENDOR/lib/modules/
		fi
	fi

	dtb_size=`du -b $KERNEL_DIR/$LOCAL_DTB.dtb | awk '{print $1}'`

	if [ "$(head -c 4 $KERNEL_DIR/$LOCAL_DTB.dtb)" = "ZSTD" ]; then
	    echo "skip gzip $KERNEL_DIR/$LOCAL_DTB.dtb as AMFC zstd dtb";
	# skip if already compressed (bzip2/xz/lzma/lz4/lzop/zstd/gzip...)
	elif file $KERNEL_DIR/$LOCAL_DTB.dtb | grep -qi "compressed"; then
	    echo "skip gzip $KERNEL_DIR/$LOCAL_DTB.dtb as already compressed";
	elif [ $dtb_size -ge 184320  ]; then
	    echo "gzip $KERNEL_DIR/$LOCAL_DTB.dtb as >= 180k";
	    mv $KERNEL_DIR/$LOCAL_DTB.dtb $KERNEL_DIR/$LOCAL_DTB.dtb.orig
	    if [ -f prebuilts/build-tools/path/linux-x86/gzip ]; then
			./prebuilts/build-tools/path/linux-x86/gzip -c $KERNEL_DIR/$LOCAL_DTB.dtb.orig > $KERNEL_DIR/$LOCAL_DTB.dtb
		elif [ -f out/host/linux-x86/bin/minigzip ]; then
			./out/host/linux-x86/bin/minigzip -c $KERNEL_DIR/$LOCAL_DTB.dtb.orig > $KERNEL_DIR/$LOCAL_DTB.dtb
		else
			cp $KERNEL_DIR/$LOCAL_DTB.dtb.orig $KERNEL_DIR/$LOCAL_DTB.dtb
		fi
	fi

	echo "LOCAL_DTB: $LOCAL_DTB"
	if [[ "$REAL_BOARD" == "redi" ]];then
		dd if=$KERNEL_DIR/$LOCAL_DTB.dtb of=$CUR_DIR/normal_target/RADIO/bootloader.img bs=512 seek=7167
		BOARD_AML_SOC_FILE_PATH="tv/t5d"
	fi
	if [[ "$REAL_BOARD" == "redi_wv4" ]];then
		BOARD_AML_SOC_FILE_PATH="tv/t5d"
	fi
	if [[ "$REAL_BOARD" == "soddy" && "$UPGRADE_FROM_T" == "true" ]]; then
		dd if=$KERNEL_DIR/$LOCAL_DTB.dtb of=$CUR_DIR/normal_target/RADIO/bootloader.img bs=512 seek=7167
	fi
	if [ -d $CUR_DIR/normal_target/VENDOR_BOOT ]; then
		echo "copy $CUR_DIR/normal_target/VENDOR_BOOT"
		rm -rf $CUR_DIR/normal_target/VENDOR_BOOT/RAMDISK/lib/modules/*.ko

		if [ "$TARGET_BUILD_KERNEL_VERSION" = "5.15" ]; then
			cp -a $KERNEL_DIR/ramdisk/lib/modules/* $CUR_DIR/normal_target/VENDOR_BOOT/RAMDISK/lib/modules/
			cp -a $KERNEL_DIR/vendor_boot.modules.load $CUR_DIR/normal_target/VENDOR_BOOT/RAMDISK/lib/modules/modules.load
			cp -a $KERNEL_DIR/vendor_recovery.modules.load $CUR_DIR/normal_target/VENDOR_BOOT/RAMDISK/lib/modules/modules.load.recovery
		else
			for file in $KERNEL_DIR/ramdisk/lib/modules/*.ko; do
				file=$(basename "$file")
				./prebuilts/clang/host/linux-x86/clang-r487747c/bin/llvm-strip \
				-o $CUR_DIR/normal_target/VENDOR_BOOT/RAMDISK/lib/modules/$file \
				--strip-debug $KERNEL_DIR/ramdisk/lib/modules/$file
			done
		fi

		cp -a $KERNEL_DIR/$LOCAL_DTB.dtb $CUR_DIR/normal_target/VENDOR_BOOT/dtb
		cp -a $KERNEL_DIR/dtbo.img $CUR_DIR/normal_target/VENDOR_BOOT/recovery_dtbo

		rm -rf $CUR_DIR/out_tmp/depmod_vendor_intermediates
		mkdir -p $CUR_DIR/out_tmp/depmod_vendor_intermediates/lib/modules/0.0/lib/modules
		cp -a $CUR_DIR/normal_target/VENDOR_BOOT/RAMDISK/lib/modules/*.ko $CUR_DIR/out_tmp/depmod_vendor_intermediates/lib/modules/0.0/lib/modules/
		./out/host/linux-x86/bin/depmod -b $CUR_DIR/out_tmp/depmod_vendor_intermediates 0.0
		sed -e 's/\(.*modules.*\):/\/\1:/g' -e 's/ \([^ ]*modules[^ ]*\)/ \/\1/g' $CUR_DIR/out_tmp/depmod_vendor_intermediates/lib/modules/0.0/modules.dep > $CUR_DIR/normal_target/VENDOR_BOOT/RAMDISK/lib/modules/modules.dep
		cp $CUR_DIR/out_tmp/depmod_vendor_intermediates/lib/modules/0.0/modules.alias $CUR_DIR/normal_target/VENDOR_BOOT/RAMDISK/lib/modules/
		rm -rf $CUR_DIR/out_tmp/depmod_vendor_intermediates

		if [ -n "$BOARD_AML_SOC_FILE_PATH" ]; then
			if [ -e "$CUR_DIR/device/amlogic/common/products/$BOARD_AML_SOC_FILE_PATH/modules.dep.user" ]; then
				./device/amlogic/common/scripts/update_modules_dep.sh \
					$CUR_DIR/device/amlogic/common/products/$BOARD_AML_SOC_FILE_PATH/modules.dep.user \
					$CUR_DIR/normal_target/VENDOR_BOOT/RAMDISK/lib/modules/
			fi
		fi
	else
		echo "copy $CUR_DIR/normal_target/BOOT"
		rm -rf $CUR_DIR/normal_target/BOOT/RAMDISK/lib/modules/*.ko

		if [ "$TARGET_BUILD_KERNEL_VERSION" = "5.15" ]; then
			cp -a $KERNEL_DIR/ramdisk/lib/modules/* $CUR_DIR/normal_target/BOOT/RAMDISK/lib/modules/
			cp -a $KERNEL_DIR/vendor_boot.modules.load $CUR_DIR/normal_target/BOOT/RAMDISK/lib/modules/modules.load
		else
			for file in $KERNEL_DIR/ramdisk/lib/modules/*.ko; do
				file=$(basename "$file")
				./prebuilts/clang/host/linux-x86/clang-r487747c/bin/llvm-strip \
				-o $CUR_DIR/normal_target/BOOT/RAMDISK/lib/modules/$file \
				--strip-debug $KERNEL_DIR/ramdisk/lib/modules/$file
			done
		fi

		cp -a $KERNEL_DIR/$LOCAL_DTB.dtb $CUR_DIR/normal_target/BOOT/dtb
		if [ -f $CUR_DIR/normal_target/BOOT/second ]; then
			cp -a $KERNEL_DIR/$LOCAL_DTB.dtb $CUR_DIR/normal_target/BOOT/second
		fi

		rm -rf $CUR_DIR/out_tmp/depmod_vendor_intermediates
		mkdir -p $CUR_DIR/out_tmp/depmod_vendor_intermediates/lib/modules/0.0/lib/modules
		cp -a $CUR_DIR/normal_target/BOOT/RAMDISK/lib/modules/*.ko $CUR_DIR/out_tmp/depmod_vendor_intermediates/lib/modules/0.0/lib/modules/
		./out/host/linux-x86/bin/depmod -b $CUR_DIR/out_tmp/depmod_vendor_intermediates 0.0
		sed -e 's/\(.*modules.*\):/\/\1:/g' -e 's/ \([^ ]*modules[^ ]*\)/ \/\1/g' $CUR_DIR/out_tmp/depmod_vendor_intermediates/lib/modules/0.0/modules.dep > $CUR_DIR/normal_target/BOOT/RAMDISK/lib/modules/modules.dep
		cp $CUR_DIR/out_tmp/depmod_vendor_intermediates/lib/modules/0.0/modules.alias $CUR_DIR/normal_target/BOOT/RAMDISK/lib/modules/
		rm -rf $CUR_DIR/out_tmp/depmod_vendor_intermediates
	fi

	if [ -d $CUR_DIR/normal_target/RECOVERY ]; then
		echo "copy $CUR_DIR/normal_target/RECOVERY"
		rm -rf $CUR_DIR/normal_target/RECOVERY/RAMDISK/lib/modules/*.ko

		if [ "$TARGET_BUILD_KERNEL_VERSION" = "5.15" ]; then
			cp -a $KERNEL_DIR/ramdisk/lib/modules/* $CUR_DIR/normal_target/RECOVERY/RAMDISK/lib/modules/
			cp -a $KERNEL_DIR/vendor_recovery.modules.load $CUR_DIR/normal_target/RECOVERY/RAMDISK/lib/modules/modules.load.recovery
		else
			for file in $KERNEL_DIR/ramdisk/lib/modules/*.ko; do
				file=$(basename "$file")
				./prebuilts/clang/host/linux-x86/clang-r487747c/bin/llvm-strip \
				-o $CUR_DIR/normal_target/RECOVERY/RAMDISK/lib/modules/$file \
				--strip-debug $KERNEL_DIR/ramdisk/lib/modules/$file
			done
		fi

		cp -a $KERNEL_DIR/$LOCAL_DTB.dtb $CUR_DIR/normal_target/RECOVERY/dtb
		if [ -f $CUR_DIR/normal_target/RECOVERY/second ]; then
			cp -a $KERNEL_DIR/$LOCAL_DTB.dtb $CUR_DIR/normal_target/RECOVERY/second
		fi
		cp -a $KERNEL_DIR/dtbo.img $CUR_DIR/normal_target/RECOVERY/recovery_dtbo

		rm -rf $CUR_DIR/out_tmp/depmod_vendor_intermediates
		mkdir -p $CUR_DIR/out_tmp/depmod_vendor_intermediates/lib/modules/0.0/lib/modules
		cp -a $CUR_DIR/normal_target/BOOT/RAMDISK/lib/modules/*.ko $CUR_DIR/out_tmp/depmod_vendor_intermediates/lib/modules/0.0/lib/modules/
		./out/host/linux-x86/bin/depmod -b $CUR_DIR/out_tmp/depmod_vendor_intermediates 0.0
		sed -e 's/\(.*modules.*\):/\/\1:/g' -e 's/ \([^ ]*modules[^ ]*\)/ \/\1/g' $CUR_DIR/out_tmp/depmod_vendor_intermediates/lib/modules/0.0/modules.dep > $CUR_DIR/normal_target/RECOVERY/RAMDISK/lib/modules/modules.dep
		cp $CUR_DIR/out_tmp/depmod_vendor_intermediates/lib/modules/0.0/modules.alias $CUR_DIR/normal_target/RECOVERY/RAMDISK/lib/modules/
		rm -rf $CUR_DIR/out_tmp/depmod_vendor_intermediates
	fi

	if [ -d $CUR_DIR/normal_target/VENDOR_DLKM ]; then
		echo "copy $CUR_DIR/normal_target/VENDOR_DLKM"
		cp -a $KERNEL_DIR/lib/modules/* $CUR_DIR/normal_target/VENDOR_DLKM/lib/modules/

		if [ "$TARGET_BUILD_KERNEL_VERSION" = "5.15" ]; then
			cp -a $KERNEL_DIR/vendor_dlkm.modules.load $CUR_DIR/normal_target/VENDOR_DLKM/lib/modules/modules.load
		fi

		mkdir -p $CUR_DIR/out_tmp/depmod_vendor_intermediates/lib/modules/0.0/vendor/lib/modules
		cp -a $CUR_DIR/normal_target/VENDOR_DLKM/lib/modules/*.ko $CUR_DIR/out_tmp/depmod_vendor_intermediates/lib/modules/0.0/vendor/lib/modules/
		./out/host/linux-x86/bin/depmod -b $CUR_DIR/out_tmp/depmod_vendor_intermediates 0.0
		sed -e 's/\(.*modules.*\):/\/\1:/g' -e 's/ \([^ ]*modules[^ ]*\)/ \/\1/g' $CUR_DIR/out_tmp/depmod_vendor_intermediates/lib/modules/0.0/modules.dep > $CUR_DIR/normal_target/VENDOR_DLKM/lib/modules/modules.dep
		cp $CUR_DIR/out_tmp/depmod_vendor_intermediates/lib/modules/0.0/modules.alias $CUR_DIR/normal_target/VENDOR_DLKM/lib/modules/
		rm -rf $CUR_DIR/out_tmp/depmod_vendor_intermediates
	else
		echo "copy $CUR_DIR/normal_target/VENDOR"

		if [ "$TARGET_BUILD_KERNEL_VERSION" = "5.15" ]; then
			cp -a $KERNEL_DIR/lib/modules/* $CUR_DIR/normal_target/VENDOR/lib/modules/
			cp -a $KERNEL_DIR/vendor_dlkm.modules.load $CUR_DIR/normal_target/VENDOR/lib/modules/modules.load
		else
			for file in $KERNEL_DIR/lib/modules/*.ko; do
				file=$(basename "$file")
				./prebuilts/clang/host/linux-x86/clang-r487747c/bin/llvm-strip \
				-o $CUR_DIR/normal_target/VENDOR/lib/modules/$file \
				--strip-debug $KERNEL_DIR/lib/modules/$file
			done
		fi

		mkdir -p $CUR_DIR/out_tmp/depmod_vendor_intermediates/lib/modules/0.0/vendor/lib/modules
		cp -a $CUR_DIR/normal_target/VENDOR/lib/modules/*.ko $CUR_DIR/out_tmp/depmod_vendor_intermediates/lib/modules/0.0/vendor/lib/modules/
		./out/host/linux-x86/bin/depmod -b $CUR_DIR/out_tmp/depmod_vendor_intermediates 0.0
		sed -e 's/\(.*modules.*\):/\/\1:/g' -e 's/ \([^ ]*modules[^ ]*\)/ \/\1/g' $CUR_DIR/out_tmp/depmod_vendor_intermediates/lib/modules/0.0/modules.dep > $CUR_DIR/normal_target/VENDOR/lib/modules/modules.dep
		cp $CUR_DIR/out_tmp/depmod_vendor_intermediates/lib/modules/0.0/modules.alias $CUR_DIR/normal_target/VENDOR/lib/modules/
		rm -rf $CUR_DIR/out_tmp/depmod_vendor_intermediates
	fi

	echo "copy $CUR_DIR/normal_target/VENDOR"
	rm -rf $CUR_DIR/normal_target/VENDOR/lib/firmware/video/*
	cp -a $KERNEL_DIR/lib/firmware/video/checkmsg $CUR_DIR/normal_target/VENDOR/lib/firmware/video/
	if [ "$BOARD_AML_SOC_TYPE" = "false" ]; then
		cp -a $KERNEL_DIR/lib/firmware/video/*.bin $CUR_DIR/normal_target/VENDOR/lib/firmware/video/
	else
		if [ -d $KERNEL_DIR/lib/firmware/video/$BOARD_AML_SOC_TYPE ]; then
			cp -a $KERNEL_DIR/lib/firmware/video/$BOARD_AML_SOC_TYPE/*.bin $CUR_DIR/normal_target/VENDOR/lib/firmware/video/
		else
			cp -a $KERNEL_DIR/lib/firmware/video/*.bin $CUR_DIR/normal_target/VENDOR/lib/firmware/video/
		fi
	fi

	cd $CUR_DIR

	if [ -f $CUR_DIR/normal_target/BOOT/RAMDISK ]; then
		(cd  normal_target/BOOT/RAMDISK; find . -type d | sed 's,$,/,'; find . \! -type d) | cut -c 3- | sort | sed 's,^,,' | out/host/linux-x86/bin/fs_config -C -D  normal_target/SYSTEM -S  normal_target/META/file_contexts.bin -R '' >  normal_target/META/boot_filesystem_config.txt
	fi

	if [ -f $CUR_DIR/normal_target/RECOVERY/RAMDISK ]; then
		(cd  normal_target/RECOVERY/RAMDISK; find . -type d | sed 's,$,/,'; find . \! -type d) | cut -c 3- | sort | sed 's,^,,' | out/host/linux-x86/bin/fs_config -C -D  normal_target/SYSTEM -S  normal_target/META/file_contexts.bin -R '' >  normal_target/META/recovery_filesystem_config.txt
	fi

	(cd  normal_target/VENDOR; find . -type d | sed 's,$,/,'; find . \! -type d) | cut -c 3- | sort | sed 's,^,vendor/,' | out/host/linux-x86/bin/fs_config -C -D  normal_target/SYSTEM -S  normal_target/META/file_contexts.bin -R vendor/ >  normal_target/META/vendor_filesystem_config.txt

	if [ -d normal_target/VENDOR_BOOT ]; then
	(cd  normal_target/VENDOR_BOOT/RAMDISK; find . -type d | sed 's,$,/,'; find . \! -type d) | cut -c 3- | sort | sed 's,^,,' | out/host/linux-x86/bin/fs_config -C -D  normal_target/SYSTEM -S  normal_target/META/file_contexts.bin -R '' >  normal_target/META/vendor_boot_filesystem_config.txt
	fi

	if [ -d normal_target/VENDOR_DLKM ]; then
	(cd  normal_target/VENDOR_DLKM; find . -type d | sed 's,$,/,'; find . \! -type d) | cut -c 3- | sort | sed 's,^,vendor_dlkm/,' | out/host/linux-x86/bin/fs_config -C -D  normal_target/SYSTEM -S  normal_target/META/file_contexts.bin -R vendor_dlkm/ >  normal_target/META/vendor_dlkm_filesystem_config.txt
	fi

	if [ -d normal_target/SYSTEM_DLKM ]; then
	(cd  normal_target/SYSTEM_DLKM; find . -type d | sed 's,$,/,'; find . \! -type d) | cut -c 3- | sort | sed 's,^,system_dlkm/,' | out/host/linux-x86/bin/fs_config -C -D  normal_target/SYSTEM -S  normal_target/META/file_contexts.bin -R system_dlkm/ >  normal_target/META/system_dlkm_filesystem_config.txt
	fi

	echo "mkbootimg..."
	MKBOOTIMG=out/host/linux-x86/bin/mkbootimg ./out/host/linux-x86/bin/add_img_to_target_files -a -r -v normal_target

	if [ $? -ne 0 ]; then
		echo "build img ERROR"
		exit 1
	fi
	echo "build img OK"

	find  normal_target/META/ | sort > normal_target.zip.list
	find  normal_target/ -path  normal_target/META -prune -o -print | sort >>normal_target.zip.list

	echo "soongzip..."
	./out/host/linux-x86/bin/soong_zip -d -o normal_target.zip -C normal_target -r normal_target.zip.list

	if [ $? -ne 0 ]; then
		echo "build zip ERROR"
		exit 1
	fi
	echo "build soong zip OK"

	exit 0
