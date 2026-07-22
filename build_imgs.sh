#!/bin/bash
#
#  author: xindong.xu@amlogic.com
#  2023.06.25

function clean() {
	echo "Clean up"
	CUR_DIR=$(pwd)
	cd $CUR_DIR
	rm -rf signed-* whole_target* normal_* signed_* normal-*
	rm -rf aml_upgrade_package*.img out_publish/ out_tmp
	echo "Clean OK"
	return
}

function build() {
	TARGET_ZIP=$1
	CUR_DIR=$(pwd)
	BOARD_AML_SOC_TYPE=false

	cd $CUR_DIR
	rm -rf normal_target
	echo "unzip $TARGET_ZIP"
	unzip -o -q $TARGET_ZIP -d $CUR_DIR/normal_target

	echo scripts name: $0
	SCRIPTS_PATH=$(dirname "$0")
	echo $SCRIPTS_PATH

	if [[ $BOARD =~ t7_an400|t982_ar301|t950s_be311|^anemone_arm64$|mercury ]]; then
		ORIGINAL_BOARD=$BOARD
		REAL_BOARD=$BOARD
		BOARD_NAME=${ORIGINAL_BOARD%_arm64*}
		BOARD_NAME=${BOARD_NAME%_512m*}
		BOARD_NAME=${BOARD_NAME%_lowram*}
	elif [[ $BOARD =~ _wv4 ]]; then
		ORIGINAL_BOARD=$BOARD
		[[ $BOARD =~ _hybrid_|_mxl258c_|ohm_wv4_cbs_ ]] && REAL_BOARD=${ORIGINAL_BOARD%_*} || REAL_BOARD=${BOARD}
		BOARD_NAME=${ORIGINAL_BOARD%%_*}_wv4
	elif [[ $BOARD =~ _hybrid_|_mxl258c_|ohm_cbs_ ]]; then
		ORIGINAL_BOARD=$BOARD
		REAL_BOARD=${ORIGINAL_BOARD%_*}
		BOARD_NAME=${ORIGINAL_BOARD%%_*}
	elif [[ $BOARD =~ loki ]]; then
		ORIGINAL_BOARD=$BOARD
		REAL_BOARD=${ORIGINAL_BOARD%_*}
		BOARD_NAME=${ORIGINAL_BOARD%%_*}
	elif [[ $BOARD =~ daisy ]]; then
		ORIGINAL_BOARD=$BOARD
		REAL_BOARD=${ORIGINAL_BOARD%_*}
		BOARD_NAME=${ORIGINAL_BOARD%%_*}
	elif [[ $BOARD =~ SW14_N ]]; then
		ORIGINAL_BOARD=$BOARD
		REAL_BOARD=$BOARD
		BOARD_NAME=$BOARD
	elif [[ $BOARD =~ SDMCX5MGTVDS_Hailstorm ]]; then
		ORIGINAL_BOARD=$BOARD
		REAL_BOARD=${ORIGINAL_BOARD%_*}
		BOARD_NAME=${ORIGINAL_BOARD%%_*}
	elif [ "$BOARD" = "jarvis" ];then
		ORIGINAL_BOARD=$BOARD
		REAL_BOARD="SNA"
		BOARD_NAME="SNA"
	elif [ "$BOARD" = "onn_2k_gtv" ];then
		ORIGINAL_BOARD=$BOARD
		REAL_BOARD="XNA"
		BOARD_NAME="XNA"
	elif [ "$BOARD" = "onn_4k_gtv" ];then
		ORIGINAL_BOARD=$BOARD
		REAL_BOARD="YOC"
		BOARD_NAME="YOC"
	else
		ORIGINAL_BOARD=$BOARD
		REAL_BOARD=$ORIGINAL_BOARD
		BOARD_NAME=${ORIGINAL_BOARD%%_*}
	fi

	if [[ $REAL_BOARD =~ _mxl258c|franklin_hybrid|newton_hybrid ]]; then
		ANDROID_OUTPUT_PATH="out/target/product/$REAL_BOARD"
		if [ ! -d $ANDROID_OUTPUT_PATH/upgrade ]; then
			ANDROID_OUTPUT_PATH="out/target/product/$BOARD_NAME"
		fi
	elif [[ $BOARD =~ SW14_N ]]; then
		ANDROID_OUTPUT_PATH="out/target/product/alameda"
	else
		ANDROID_OUTPUT_PATH="out/target/product/$BOARD_NAME"
		if [ ! -d $ANDROID_OUTPUT_PATH/upgrade ]; then
			ANDROID_OUTPUT_PATH="out/target/product/$REAL_BOARD"
		fi
	fi

	echo "ORIGINAL_BOARD: $ORIGINAL_BOARD"
	echo "REAL_BOARD: $REAL_BOARD"
	echo "BOARD_NAME: $BOARD_NAME"
	echo "ANDROID_OUTPUT_PATH: $ANDROID_OUTPUT_PATH"

	if [[ "$KERNEL_DIR" =~ "5.15" ]]; then
		KERNEL_VERSION=5.15
	elif [[ "$KERNEL_DIR" =~ "6.12" ]]; then
		KERNEL_VERSION=6.12
	fi

	echo "KERNEL_VERSION: $KERNEL_VERSION"
	echo "CONFIG_NORMAL_UBOOT: $CONFIG_NORMAL_UBOOT"

	if [[ "$ANDROID_VERSION" = "Main" ]] && [[ "$BOARD_NAME" = "adt4" ]]; then
		if [[ "$REAL_BOARD" = "adt4" ]]; then
			DEVICE_DIR=device/sei/$BOARD_NAME/bootloader/$KERNEL_VERSION
		elif [[ "$REAL_BOARD" = "adt4_lowram_4k" ]]; then
			DEVICE_DIR=device/sei/$BOARD_NAME/bootloader/$KERNEL_VERSION/lowram_4k
		elif [[ "$REAL_BOARD" = "adt4_lowram" ]]; then
			DEVICE_DIR=device/sei/$BOARD_NAME/bootloader/$KERNEL_VERSION/lowra
		fi
		CONFIG_PARALLEL=false
	elif [[ "$BOARD_NAME" = "adt4" ]]; then
		DEVICE_DIR=device/sei/$BOARD_NAME
		CONFIG_PARALLEL=false
	elif [[ "$BOARD_NAME" = "adt5" ]]; then
		DEVICE_DIR=device/sei/$BOARD_NAME
		CONFIG_PARALLEL=false
	elif [ "$BOARD_NAME" = "mercury" ];then
		DEVICE_DIR=device/amlogic_car/$BOARD_NAME
	elif [ "$BOARD_NAME" = "venus" ];then
		DEVICE_DIR=device/amlogic_car/$BOARD_NAME
	elif [ "$REAL_BOARD" = "franklin_hybrid" ];then
		DEVICE_DIR=device/amlogic/$BOARD_NAME/$REAL_BOARD
	elif [ "$ORIGINAL_BOARD" = "loki" ];then
		DEVICE_DIR=device/hkc/$BOARD_NAME/$BOARD_NAME
	elif [ "$ORIGINAL_BOARD" = "loki_ftv" ];then
		DEVICE_DIR=device/hkc/$BOARD_NAME/$ORIGINAL_BOARD
	elif [ "$ORIGINAL_BOARD" = "loki_c" ];then
		DEVICE_DIR=device/hkc/$BOARD_NAME/$ORIGINAL_BOARD
	elif [ "$ORIGINAL_BOARD" = "daisy_c" ];then
		DEVICE_DIR=device/amlogic/$BOARD_NAME/$ORIGINAL_BOARD
		if [ ! -d $DEVICE_DIR ]; then
			DEVICE_DIR=device/amlogic/refplus5/$BOARD_NAME/$ORIGINAL_BOARD
		fi
	elif [ "$ORIGINAL_BOARD" = "daisy" ];then
		DEVICE_DIR=device/amlogic/$BOARD_NAME/$BOARD_NAME
		if [ ! -d $DEVICE_DIR ]; then
			DEVICE_DIR=device/amlogic/refplus5/$BOARD_NAME/$BOARD_NAME
		fi
	elif [ "$BOARD_NAME" = "SW14_N" ];then
		DEVICE_DIR=device/amlogic/refplus5/alameda
	elif [ "$ORIGINAL_BOARD" = "jarvis" ];then
		DEVICE_DIR=device/sdmc/SNA
	elif [ "$ORIGINAL_BOARD" = "onn_2k_gtv" ];then
		DEVICE_DIR=device/sdmc/XNA
	elif [ "$ORIGINAL_BOARD" = "onn_4k_gtv" ];then
		DEVICE_DIR=device/sdmc/YOC
	elif [ "$ORIGINAL_BOARD" = "coffey" ];then
		DEVICE_DIR=device/sdmc/$REAL_BOARD
	elif [ "$ORIGINAL_BOARD" = "SDMCX5MGTVDS_Hailstorm" ];then
		DEVICE_DIR=device/sdmc/$REAL_BOARD
	else
		DEVICE_DIR=device/amlogic/$BOARD_NAME
	fi

	echo "DEVICE_DIR: $DEVICE_DIR"

	if [[ "$REAL_BOARD" == *"mxl258c"* ]]; then
		LOCAL_DTB=$REAL_BOARD
	elif [[ "$BOARD_NAME" == *"1gb"* ]]; then
		LOCAL_DTB=$REAL_BOARD
	elif [[ "$BOARD_NAME" == "jarvis" ]]; then
		LOCAL_DTB=SNA
	elif [[ "$BOARD_NAME" == "onn_2k_gtv" ]]; then
		LOCAL_DTB=XNA
	elif [[ "$BOARD_NAME" = "onn_4k_gtv" ]]; then
		LOCAL_DTB=YOC
	elif [[ "$ORIGINAL_BOARD" = "daisy_c" ]]; then
		LOCAL_DTB=$ORIGINAL_BOARD
	else
		LOCAL_DTB=$BOARD_NAME
	fi

	echo "CONFIG_PARALLEL: $CONFIG_PARALLEL"
	if [[ $CONFIG_PARALLEL = "true" ]]; then
		echo "PARALLEL build, copy kernel"
		$SCRIPTS_PATH/build_parallel.sh $TARGET_ZIP $KERNEL_DIR $BOARD_NAME $REAL_BOARD $DEVICE_DIR $ANDROID_OUTPUT_PATH $LOCAL_DTB
	else
		echo "serial build"
		cp $TARGET_ZIP normal_target.zip
	fi

	if [ "$BUILD_AML_UPGRADE_IMG" != "false" ]; then
		BUILD_AML_UPGRADE_IMG=true
	fi

	echo "BUILD_AML_UPGRADE_IMG: $BUILD_AML_UPGRADE_IMG"
	mkdir -p out_publish

	if [ $CONFIG_SIGN ]; then
		$SCRIPTS_PATH/generate_ota_zip.sh normal $BOARD_NAME $REAL_BOARD $DEVICE_DIR $ANDROID_OUTPUT_PATH &
		OTA_PID=$!
		$SCRIPTS_PATH/generate_firmware.sh normal $BOARD_NAME $DEVICE_DIR $ANDROID_OUTPUT_PATH $REAL_BOARD $LOCAL_DTB $BUILD_AML_UPGRADE_IMG $KERNEL_VERSION $CONFIG_PARALLEL $KERNEL_DIR &
		FW_PID=$!

		echo "need sign"
		$SCRIPTS_PATH/target_sign.sh $BOARD_NAME $DEVICE_DIR $ANDROID_OUTPUT_PATH $REAL_BOARD $KEY_DIR $LOCAL_DTB $BUILD_AML_UPGRADE_IMG $KERNEL_VERSION $CONFIG_PARALLEL $KERNEL_DIR
	else
		echo "just build normal"
		$SCRIPTS_PATH/generate_ota_zip.sh normal $BOARD_NAME $REAL_BOARD $DEVICE_DIR $ANDROID_OUTPUT_PATH &
		OTA_PID=$!
		$SCRIPTS_PATH/generate_firmware.sh normal $BOARD_NAME $DEVICE_DIR $ANDROID_OUTPUT_PATH $REAL_BOARD $LOCAL_DTB $BUILD_AML_UPGRADE_IMG $KERNEL_VERSION $CONFIG_PARALLEL $KERNEL_DIR &
		FW_PID=$!
	fi

	echo "build zip OK"

	wait $OTA_PID
	if [ $? -ne 0 ]; then
		echo "build normal ota zip ERROR"
		exit 1
	fi
	wait $FW_PID
	if [ $? -ne 0 ]; then
		echo "build normal firmware ERROR"
		exit 1
	fi

	exit 0
}

function usage() {
	cat << EOF
Usage:
$(basename $0) --help

command list:
./build_imgs.sh clean   ### clean intermediate file
./build_imgs.sh -v   ### show version
###parallel_build
./build_imgs.sh target.zip \
	--kernel kernel_dir \
	--board board_name
###sign
./build_imgs.sh target.zip \
	--board board_name \
	--key key_dir
###parallel_build + sign
./build_imgs.sh target.zip \
	--kernel kernel_dir \
	--board board_name \
	--key key_dir

EOF
	exit 1
}

function show_version() {
cat << EOF
20230625.01

EOF
	exit 1
}

function parser() {
	local i=0
	local argv=()
	for arg in "$@" ; do
		argv[$i]="$arg"
		i=$((i + 1))
	done
	i=0
	while [ $i -lt $# ]; do
		arg="${argv[$i]}"
		i=$((i + 1)) # must place here
		case "$arg" in
			-h|--help|help)
				usage
				exit ;;
			--kernel)
				KERNEL_DIR="${argv[$i]}"
				echo "KERNEL_DIR: ${KERNEL_DIR}"
				CONFIG_PARALLEL=true
				continue ;;
			--android)
				ANDROID_VERSION="${argv[$i]}"
				echo "ANDROID_VERSION: ${ANDROID_VERSION}"
				continue ;;
			--board)
				BOARD="${argv[$i]}"
				echo "BOARD: ${BOARD}"
				continue ;;
			--key)
				KEY_DIR="${argv[$i]}"
				echo "KEY_DIR: ${KEY_DIR}"
				CONFIG_SIGN=true
				continue ;;
			--sign)
				CONFIG_SIGN=true
				continue ;;
			--normal_uboot)
				export CONFIG_NORMAL_UBOOT=true
				continue ;;
			--skip_upgrade_img)
				BUILD_AML_UPGRADE_IMG=false
				continue ;;
			--build_variant)
				CONFIG_BUILD_VARIANT="${argv[$i]}"
				export CONFIG_BUILD_VARIANT="${argv[$i]}"
				continue ;;
			-v)
				show_version
				exit ;;
			clean|distclean|-distclean|--distclean)
				clean
				exit ;;
			*)
		esac
	done
}

function main() {
	if [ -z $1 ]
	then
		usage
		return
	fi

	export MAIN_FOLDER=$(realpath $(dirname $(readlink $0))/../../../..)
	unset CONFIG_NORMAL_UBOOT
	parser $@
	build $@
}

main $@ # parse all paras to function
