# App Review Notes 草稿

提交前补齐测试环境与真实联系人，实测审核人员能访问该环境。不要提交未填写的占位内容。

## Notes for Review

ClashBar is a macOS menu bar companion for an existing controller that exposes the Clash API. It reads controller status and sends mode or node-selection commands to that controller. It does not create a VPN tunnel, install a proxy engine, change the system proxy or offer a proxy subscription.

The app runs as a menu bar utility and does not display a Dock icon. Click the cat icon in the menu bar to open its menu. Choose Settings to configure a controller. If no controller is available on first launch, Settings opens after the initial connection attempt.

The App Store build is sandboxed and connects to controllers using HTTP or HTTPS with outbound network access. It does not read other apps’ configuration files, launch route commands or connect to external Unix sockets. Updates are delivered through the Mac App Store. A bilingual privacy policy is accessible in Settings → About.

No ClashBar account or in-app purchase is required. A compatible external controller is required to exercise the connected features. We will provide a dedicated review controller below; this is separate from an app login.

## 提交前补齐

- 审核联系人姓名、电话、邮箱：待账号所有者提供。
- 专用控制器 HTTPS 主机与端口：待部署并验证。
- 专用控制器 secret：仅填写于 App Store Connect 私有审核备注，不提交公开仓库。
- 测试环境有效期：覆盖审核及可能的复审。
- 测试节点名称、可切换范围与可供查看的健康检查记录按实际环境填写。

## 测试步骤

1. Launch ClashBar, then click the cat icon in the menu bar.
2. Open Settings → Controllers, add the provided host, port and secret, and enable HTTPS as instructed for the review endpoint.
3. Click Test Connection and Save. Return to the menu to view version, active group, node and latency.
4. Open a selector group and choose another permitted test node. Refresh to see the result. Switch among Rule, Global and Direct modes using the menu.
5. Open Settings → About → Privacy Policy to read the included policy.

审核环境应包含可操作的 API 与安全测试数据。若使用模拟环境，应向 Apple 如实说明模拟范围，不掩盖真实功能。不能用不存在的 URL、开发者局域网地址或视频代替所需的可用测试环境。
