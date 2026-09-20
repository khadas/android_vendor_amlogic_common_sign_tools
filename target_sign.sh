#!/bin/bash
#
#  author: xindong.xu@amlogic.com
#  2024.08.27

BOARD_NAME=$1
DEVICE_DIR=$2
ANDROID_OUTPUT_PATH=$3
REAL_BOARD=$4
KEY_DIR=$5
LOCAL_DTB=$6
BUILD_AML_UPGRADE_IMG=$7
KERNEL_VERSION=$8
CONFIG_PARALLEL=$9
KERNEL_DIR=${10}

echo scripts name: $0
SCRIPTS_PATH=$(dirname "$0")
echo $SCRIPTS_PATH

# Boards whose device .mk sets TARGET_USE_AML_EROFS_TOOL=true (see
# device/amlogic/common/factory.mk) use the Amlogic prebuilt erofs tools
# (eamfc2 compression) instead of the soong-built stock ones. Any 'm'
# invocation after the main build (e.g. 'm sbom') re-installs the stock
# AOSP binaries into out/host/linux-x86/bin, leaving mkfs.erofs and
# fsck.erofs from different builds; the image rebuild below then fails
# with 'erofs: unknown compression format 14'. Detect the flag from the
# board's .mk files and restore the prebuilts so sign uses a consistent
# tool set.
USE_AML_EROFS_TOOL=false
if [ -d "$DEVICE_DIR" ]; then
	if grep -qsE '^[[:space:]]*TARGET_USE_AML_EROFS_TOOL[[:space:]]*[:?]?=[[:space:]]*true([[:space:]]|#|$)' $DEVICE_DIR/*.mk; then
		USE_AML_EROFS_TOOL=true
	fi
fi
echo "USE_AML_EROFS_TOOL: $USE_AML_EROFS_TOOL"

if [ "$USE_AML_EROFS_TOOL" = "true" ]; then
	for tool in mkfs.erofs dump.erofs fsck.erofs; do
		if [ -f device/amlogic/common/tools/$tool ]; then
			cp -f device/amlogic/common/tools/$tool out/host/linux-x86/bin/$tool
			echo "restore Amlogic prebuilt erofs tool: out/host/linux-x86/bin/$tool"
		fi
	done
fi

./out/host/linux-x86/bin/sign_target_files_apks -o --default_key_mappings $KEY_DIR \
	--extra_apks com.android.ondevicepersonalization.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.scheduling.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.tethering.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.media.swcodec.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.media.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.conscrypt.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.resolv.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.tzdata.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.uwb.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.i18n.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.rkpd.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.runtime.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.appsearch.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.wifi.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.healthfitness.apex=$KEY_DIR/releasekey \
	--extra_apks com.dolby.android.audio.service=$KEY_DIR/releasekey \
	--extra_apks com.android.adservices.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.ipsec.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.btservices.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.adbd.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.devicelock.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.virt.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.os.statsd.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.mediaprovider.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.neuralnetworks.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.art.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.vndk.current.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.configinfrastructure.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.sdkext.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.extservices.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.permission.apex=$KEY_DIR/releasekey \
	--extra_apks AdServicesApk.apk=$KEY_DIR/releasekey \
	--extra_apks ServiceConnectivityResources.apk=$KEY_DIR/releasekey \
	--extra_apks OsuLogin.apk=$KEY_DIR/releasekey \
	--extra_apks SdkSandbox.apk=$KEY_DIR/releasekey \
	--extra_apks ServiceUwbResources.apk=$KEY_DIR/releasekey \
	--extra_apks WifiDialog.apk=$KEY_DIR/releasekey \
	--extra_apks ServiceWifiResources.apk=$KEY_DIR/releasekey \
	--extra_apks AdExtServicesApk.apk=$KEY_DIR/releasekey \
	--extra_apks SafetyCenterResources.apk=$KEY_DIR/releasekey \
	--extra_apks Bluetooth.apk=$KEY_DIR/releasekey \
	--extra_apks com.android.uprobestats.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.profiling.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.nfcservices.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.crashrecovery.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.bt.apex=$KEY_DIR/releasekey \
	--extra_apks com.amlogic.oemcrypto.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.compos.apex=$KEY_DIR/releasekey \
	--extra_apks com.android.telephonycore.apex=$KEY_DIR/releasekey \
	--key_mapping packages/modules/Bluetooth/android/app/certs/com.android.bluetooth=$KEY_DIR/releasekey \
	--extra_apex_payload_key com.android.btservices.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.runtime.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.i18n.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.tzdata.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.sdkext.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.adservices.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.ondevicepersonalization.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.conscrypt.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.os.statsd.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.tethering.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.neuralnetworks.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.media.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.virt.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.vndk.current.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.uwb.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.mediaprovider.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.appsearch.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.ipsec.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.scheduling.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.wifi.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.resolv.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.adbd.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.rkpd.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.art.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.extservices.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.permission.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apks com.android.hardware.cas.apex=$KEY_DIR/releasekey \
	--extra_apex_payload_key com.android.hardware.cas.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.media.swcodec.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.uprobestats.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.profiling.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.nfcservices.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.crashrecovery.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.bt.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.amlogic.oemcrypto.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.compos.apex=$KEY_DIR/avb/amlogic.pem \
	--extra_apex_payload_key com.android.telephonycore.apex=$KEY_DIR/avb/amlogic.pem \
	normal_target.zip signed_target.zip

if [ $? -ne 0 ]; then
	echo "sign ERROR"
	exit 1
fi
echo "sign OK"

echo "unzip -o -q signed_target.zip -d signed_target"
unzip -o -q signed_target.zip -d signed_target

$SCRIPTS_PATH/generate_ota_zip.sh signed $BOARD_NAME $REAL_BOARD $DEVICE_DIR $ANDROID_OUTPUT_PATH
$SCRIPTS_PATH/generate_firmware.sh signed $BOARD_NAME $DEVICE_DIR $ANDROID_OUTPUT_PATH $REAL_BOARD $LOCAL_DTB $BUILD_AML_UPGRADE_IMG $KERNEL_VERSION $CONFIG_PARALLEL $KERNEL_DIR
exit 0
