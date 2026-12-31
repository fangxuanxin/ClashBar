# Mac App Store 发布准备

无需开发者账号即可编译商店预览版、运行测试和检查资源。上传需要 Apple Developer Program、商店证书及 App Store Connect；准备完成不代表取得上架资格或审核通过。

## 现在可用的构建

```sh
CLASHBAR_DISTRIBUTION=app-store bash Scripts/build.sh --universal
bash Scripts/check-app-store.sh
```

产物为构建根目录的 `AppStore/ClashBar.app`，包含 Apple Silicon 和 Intel 架构。构建根目录沿用 `Scripts/build-env.sh` 的外置卷/本机选择规则，商店产物不覆盖直接下载版。不设置 `SIGN_IDENTITY` 时使用 ad hoc 签名，仅供准备和本机试验，不能上传或放入公开更新源。

商店版开启 App Sandbox，申请出站网络和用户选择文件的读写权限，后者用于导出历史；排除 Sparkle、更新源和更新菜单。包含 `PrivacyInfo.xcprivacy`，以 `CA92.1` 声明本应用的 UserDefaults 偏好读写。中英文隐私政策正文为 `Resources/PrivacyPolicy.txt`，可在设置的「关于」页打开；该政策适用于商店版，直接下载版的 Sparkle 和 Homebrew 更新行为需另外说明。

## 沙盒下的功能差异

商店版仅自动探测本机 `127.0.0.1:9090/9097`，不读取其他客户端配置或口令，不运行 `/sbin/route`，不自动寻找网关，不连接其他客户端的 Unix 套接字。路由器需手动填写 HTTP/HTTPS 地址、端口和口令；本机内核也需开放 HTTP/HTTPS 控制端口。表单中会说明限制。不申请访问其他客户端数据的沙盒临时例外。

控制器及偏好位于系统分配的应用容器内，与直接下载版独立；不会自动迁移容器外的旧配置。口令仍存为当前用户可读的 JSON，不能宣传为加密存储。商店版不提供图标五连击的隐藏开关。

## 注册后签名和打包

1. 注册 Apple Developer Program，完成账号验证及协议。
2. 注册 macOS 显式 App ID。当前 Bundle ID 为 `org.clashbar.ClashBar`，注册前核实可用性及命名归属。若需调整，修改 `Resources/Info.plist` 和相关记录；首次上架后不要随意改变。
3. 准备 Mac App Distribution（钥匙串也可能显示为 Apple Distribution 或 3rd Party Mac Developer Application）和 Mac Installer Distribution 证书及对应私钥。Developer ID 证书用于站外发行，不能替代商店证书。
4. 为此 App ID 和应用分发证书生成 Mac App Store 分发 provisioning profile。不能使用开发、Developer ID 或其他应用的 profile。
5. 在 App Store Connect 新建 macOS 应用，选择此 Bundle ID。内部 SKU 可用 `ClashBar-macOS`；主语言按商店策略选择。提交当天再次核对 Xcode/SDK 的最新上传要求。

```sh
export SIGN_IDENTITY='Apple Distribution: 你的证书名称 (TEAMID)'
export INSTALLER_SIGN_IDENTITY='3rd Party Mac Developer Installer: 你的证书名称 (TEAMID)'
export APP_STORE_PROFILE='/绝对路径/ClashBar-AppStore.provisionprofile'
bash Scripts/package-app-store.sh
```

脚本从 profile 提取应用标识及 Team ID，嵌入 profile，生成签名的 `AppStore/ClashBar-版本-构建号.pkg`，不会上传。私钥、证书和 profile 不提交 Git。静态检查不能验证 profile 的全部资格（有效期、证书绑定、分发类型等）；使用 Transporter 验证候选包，修复返回问题，再上传 App Store Connect。商店流程不使用站外发布的 `release.sh` 或 Developer ID 公证流程。

`Resources/Info.plist` 中 `CFBundleShortVersionString` 是营销版本，`CFBundleVersion` 是构建号。重新上传前递增构建号。脚本与 Xcode 工程的显示版本及构建号必须一致。

## 提交前实际验证

运行 `TEST_SIGN_IDENTITY='Apple Development' Scripts/test-passive.sh --sandbox`，在独立的测试容器中验证出站 HTTP、采集、运行统计和历史写入。使用本机回环测试服务，不连接真实控制器。

使用 Apple Development 签名和开发 profile，在独立测试环境验证沙盒行为。当前脚本的商店 `SIGN_IDENTITY` 路径面向分发签名；开发签名需使用 Xcode 配置开发 profile 和同样的沙盒权限。分发签名的上传产物不能作为本地可运行性的依据。

- [ ] 全新用户启动后出现菜单栏图标，未连接时能打开设置。
- [ ] 本机 HTTP 控制器能连接，配置重启后仍在容器内，无沙盒拒绝日志。
- [ ] 局域网控制器测试本地网络权限允许、拒绝、重新授权。
- [ ] HTTP/HTTPS、口令错误、断线及恢复正常。
- [ ] 在真实控制器上验证节点、分组、模式切换和已有延迟记录的显示。
- [ ] 语言、复制出口信息、登录时启动、隐私政策正常。
- [ ] 菜单和关于页没有外部更新入口。
- [ ] Apple Silicon 和 Intel 分别运行验证；交叉编译不能代替运行验证。

## 商店资料清单

文案见 [中英文商店文案](app-store/metadata.md)，审核备注见 [审核说明](app-store/review-notes.md)，政策正文见 [隐私政策](../Resources/PrivacyPolicy.txt)。

- [ ] 发布无需登录即可访问的 HTTPS 隐私政策页面，将实际 URL 填入 App Store Connect。仓库内文件不等于已上线页面。
- [ ] 核实支持页面公开可访问，可先使用 `https://github.com/fangxuanxin/ClashBar/issues`。
- [ ] 填写真实版权主体、审核联系人、电话和邮箱，不从代码推断法定身份。
- [ ] 按最终版本核对 App Privacy。当前商店版无开发者遥测，拟选「不收集数据」，仍需按 Apple 定义和实际服务确认；不能宣称应用没有网络请求。
- [ ] 如实完成年龄分级、内容权利、加密出口合规、售价、地区及适用主体信息。HTTPS/系统加密按 Apple 问卷处理，不预填未经确认的加密豁免键值。
- [ ] 审核图标、第三方名称及素材权利；商店包排除 Sparkle 不代表全部素材权利已核实。
- [ ] 提供审核人员能访问的控制器测试环境及专用口令；不能使用仅开发者局域网可达的 `192.168.*` 地址，也不能暴露个人订阅或真实节点口令。
- [ ] 制作正式截图，建议依次展示菜单栏出口、节点和模式切换、控制器设置；使用虚构节点名称，隐藏私人地址和口令，与商店版真实功能一致。

图标源为 `Resources/AppIcon-1024.png`。Mac 截图接受 16:10 的 1280×800、1440×900、2560×1600、2880×1800，建议统一 2560×1600，中英文分别制作。当前未制作正式商店截图。

ClashBar 是已有控制器的管理工具，不创建 VPN 隧道，不接管系统流量，不提供代理服务。审核时准确描述实际功能；若 Apple 将其归类为 VPN 服务，需按要求重新评估主体资格、地区及功能，不能保证个人账号适用。以后加入 VPN/代理服务也需重新评估。

## 官方依据

准备时已核对，提交前需再次复核：

- [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)：沙盒、商店更新、隐私政策及 VPN 相关要求。
- [Certificates overview](https://developer.apple.com/help/account/certificates/certificates-overview/)：商店应用和安装包证书。
- [Required reason APIs](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype)：UserDefaults 的用途声明。
- [Manage app privacy](https://developer.apple.com/help/app-store-connect/manage-app-information/manage-app-privacy)：隐私政策 URL。
- [Screenshot specifications](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)：Mac 截图尺寸。
- [Local network privacy](https://developer.apple.com/documentation/technotes/tn3179-understanding-local-network-privacy)：本地网络授权。
- [Upcoming Requirements](https://developer.apple.com/news/upcoming-requirements/)：提交时的工具链要求。
