# Amlogic Android 签名与固件生成脚本

## 概述

本工具集用于对 Amlogic Android 系统镜像进行签名、生成 OTA 包、Fastboot 刷机包以及 USB 烧录固件。这些脚本可以帮助您使用自定义的 release key 对系统进行签名，以便进行正式发布。

## 为什么需要签名？

1. **安全性**：使用自定义 release key 签名的系统镜像确保只有您签名的应用和系统组件可以运行，防止未授权的修改。
2. **OTA 升级兼容性**：OTA 升级包必须使用与设备上系统相同的密钥签名，否则升级将失败。
3. **APEX 模块验证**：Android APEX 模块需要使用 AVB 密钥进行签名验证，确保模块完整性。
4. **发布要求**：正式发布的产品必须使用 release key 替换 AOSP 默认的测试密钥。

## 目录结构

```
scripts/
├── build_imgs.sh            # 主入口脚本
├── build_parallel.sh        # 内部 Jenkins 专用，对外不适用
├── target_sign.sh           # APK/APEX 签名脚本
├── generate_firmware.sh     # 生成 USB 烧录固件
├── generate_fastboot_zip.sh # 生成 Fastboot 刷机包
├── generate_ota_zip.sh      # 生成 OTA 升级包
├── config.cfg               # 板级 SOC 类型配置
├── version.txt              # 版本历史
└── README.md                # 本文档
```

## 前置条件

### 1. 生成签名密钥

在使用签名脚本之前，您需要生成完整的签名密钥集。

#### 1.1 生成 APK 签名密钥

使用 `./development/tools/make_key [<keytype>] [<subject>]` 生成密钥：

- **subject**: 可以设置公司名称、地址、邮箱等信息
- **keytype**: 包括 `testkey|releasekey|platform|networkstack|shared|media|supplemental_process|sdk_sandbox|bluetooth`

在 AOSP 源码根目录下执行：

```bash
cd <android-root-dir>
subject='/C=US/ST=California/L=MountainView/O=Android/OU=Android/CN=Android/emailAddress=android@android.com'
mkdir -p key_dir
for x in releasekey platform networkstack shared media bluetooth supplemental_process sdk_sandbox; do \
    ./development/tools/make_key key_dir/$x "$subject"; \
done
# press enter button during cmds make_key
```

每个 make_key 命令会生成两个文件：
- `*.x509.pem` - 公钥证书
- `*.pk8` - 私钥

#### 1.2 生成 APEX Payload 签名密钥 (AVB)

APEX 模块需要使用 AVB 密钥进行签名：

```bash
cd key_dir
mkdir -p avb
openssl genrsa -out avb/amlogic.pem 4096
avbtool extract_public_key --key avb/amlogic.pem --output avb/amlogic.avbpubkey
```

> [!NOTE]
> `amlogic.pem` 和 `amlogic.avbpubkey` 的文件名可以自定义（如改为 `yourcompany.pem`），但如果修改了文件名，需要同步修改 `target_sign.sh` 脚本中对应的引用路径。

#### 1.3 密钥目录结构

最终您的密钥目录应该如下：

```
key_dir/
├── releasekey.x509.pem
├── releasekey.pk8
├── platform.x509.pem
├── platform.pk8
├── shared.x509.pem
├── shared.pk8
├── media.x509.pem
├── media.pk8
├── networkstack.x509.pem
├── networkstack.pk8
├── bluetooth.x509.pem
├── bluetooth.pk8
├── supplemental_process.x509.pem
├── supplemental_process.pk8
├── sdk_sandbox.x509.pem
├── sdk_sandbox.pk8
└── avb/
    ├── amlogic.avbpubkey
    └── amlogic.pem
```

将此密钥目录路径传递给脚本的 `--key` 参数即可。

## 使用方法

在 AOSP 源码根目录下执行：

```bash
./build_imgs.sh target.zip --board board_name --key KEY_DIR
```

### 参数说明

| 参数 | 说明 |
|------|------|
| `target.zip` | Android 编译生成的 target_files.zip 文件 |
| `--board <board_name>` | 指定目标板型号（必需） |
| `--key <KEY_DIR>` | 指定签名密钥目录路径（必需） |
| `-v` | 显示版本 |
| `clean` | 清理中间文件 |

### 示例

```bash
./build_imgs.sh ohm-target_files.zip --board ohm --key key_dir
```

执行成功后，将在 `out_publish/` 目录下生成以下签名后的产物：
- `ohm-ota-signed.zip` - OTA 升级包
- `ohm-fastboot-signed.zip` - Fastboot 刷机包
- `aml_upgrade_package_signed.img` - USB 烧录固件

## 输出产物

| 文件 | 用途 |
|------|------|
| `*-ota.zip` / `*-ota-signed.zip` | OTA 升级包，用于系统升级 |
| `*-fastboot.zip` / `*-fastboot-signed.zip` | Fastboot 刷机包 |
| `aml_upgrade_package.img` / `aml_upgrade_package_signed.img` | USB 烧录固件 |
| `vendor_boot-debug.img` | 调试版 vendor_boot 镜像 |
| `boot-debug.img` | 调试版 boot 镜像 |


## 常见问题

### Q: 签名时提示找不到密钥？

确保密钥目录路径正确，且包含所有必需的密钥文件。尤其是 `avb/amlogic.pem` 文件。

### Q: 签名后 OTA 升级失败？

确保设备上当前系统和新 OTA 包使用相同的密钥签名。切换密钥后需要先使用 fastboot 或 USB 烧录完整刷机。

## 注意事项

> [!CAUTION]
> 1. **密钥安全**：签名密钥必须妥善保管，泄露将导致安全风险。
> 2. **密钥一致性**：发布后的产品必须使用相同密钥进行后续 OTA 升级。
> 3. **备份**：务必备份您的签名密钥，丢失密钥将无法进行 OTA 升级。
