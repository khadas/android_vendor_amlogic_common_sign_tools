================================================================================
                    Amlogic Android Signing Scripts
================================================================================

OVERVIEW
--------
Scripts for signing Android system images and generating OTA/Fastboot/USB
firmware packages with custom release keys.


PREREQUISITES: Generate Signing Keys
-------------------------------------

1. Generate APK Signing Keys (in AOSP root directory):

   cd <android-root-dir>
   subject='/C=US/ST=California/L=MountainView/O=Android/OU=Android/CN=Android/emailAddress=android@android.com'
   mkdir -p key_dir
   for x in releasekey platform networkstack shared media bluetooth supplemental_process sdk_sandbox; do \
       ./development/tools/make_key key_dir/$x "$subject"; \
   done

2. Generate AVB Keys for APEX:

   cd key_dir
   mkdir -p avb
   openssl genrsa -out avb/amlogic.pem 4096
   avbtool extract_public_key --key avb/amlogic.pem --output avb/amlogic.avbpubkey

   NOTE: If you rename amlogic.pem, update target_sign.sh accordingly.


KEY DIRECTORY STRUCTURE
-----------------------
key_dir/
├── releasekey.x509.pem / .pk8
├── platform.x509.pem / .pk8
├── shared.x509.pem / .pk8
├── media.x509.pem / .pk8
├── networkstack.x509.pem / .pk8
├── bluetooth.x509.pem / .pk8
├── supplemental_process.x509.pem / .pk8
├── sdk_sandbox.x509.pem / .pk8
└── avb/
    ├── amlogic.avbpubkey
    └── amlogic.pem


USAGE
-----
Run in AOSP root directory:

   ./build_imgs.sh target.zip --board board_name --key KEY_DIR

Example:

   ./build_imgs.sh ohm-target_files.zip --board ohm --key key_dir

Parameters:
   target.zip          Android target_files.zip from build
   --board <name>      Target board name (required)
   --key <path>        Signing key directory path (required)
   -v                  Show version
   clean               Clean intermediate files


OUTPUT
------
Generated in out_publish/:
   *-ota-signed.zip              OTA upgrade package
   *-fastboot-signed.zip         Fastboot flash package
   aml_upgrade_package_signed.img  USB burning firmware


IMPORTANT
---------
- Keep signing keys secure; leakage causes security risks.
- Use the same keys for all OTA updates after initial release.
- Always backup your signing keys; loss prevents OTA updates.

================================================================================
