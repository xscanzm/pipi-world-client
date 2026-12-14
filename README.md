# 皮皮看世界客户端（PipiWorld Client）

「皮皮看世界」官方 Windows 与 Android 一体化客户端，基于开源项目 [concord-net/FlClash](https://github.com/concord-net/FlClash)（Mihomo / Clash.Meta 内核）按 **GNU GPL-3.0** 协议二次开发。

## 主要定制内容
- 新增独立业务模块 `lib/pipi/`：集成 `https://ppwl.ccwu.cc` 账号注册、登录、套餐选择、微信扫码付款（含 Android 相册存图与微信扫一扫引导）、自动审核轮询与续费。
- 默认提供极简专属界面：登录且账号有效后自动拉取最新订阅配置并直接发起连接；支持一键开关、智能分流/全局模式切换、线路切换与延迟测速，并将 FlClash 原版专业面板折叠进“高级模式”。
- 独立应用标识（Android `cc.ccwu.pipiworld`、Windows 独立数据目录 `cc.ccwu/pipiworld`）与深青品牌视觉。
- 通过 GitHub Actions 自动编译 Windows（安装包 + 便携版）与 Android（arm64 + universal APK）。

## 开源协议
本项目遵循 [GNU General Public License v3.0](./LICENSE)，完整保留上游 [concord-net/FlClash](https://github.com/concord-net/FlClash) 与 [Mihomo (Clash.Meta)](https://github.com/MetaCubeX/mihomo) 的版权与开源声明。
