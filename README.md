# SwitchHost

一个原生 macOS 应用，用于管理和快速切换 `/etc/hosts` 配置。

![macOS](https://img.shields.io/badge/macOS-14.0%2B-blue)
![Swift](https://img.shields.io/badge/Swift-6.0-orange)

## 功能特性

- **分组管理**：将 hosts 条目按环境分组（dev / staging / production…）
- **一键切换**：开关分组即时生效，自动写入 `/etc/hosts`，无需手动点击
- **批量编辑**：直接编辑纯文本，格式自动对齐
- **菜单栏快捷访问**：从菜单栏快速切换分组
- **冲突检测**：自动识别跨分组的同域名 IP 冲突
- **搜索过滤**：按 IP / 域名 / 注释快速搜索
- **导出到剪贴板**：多选条目一键复制，方便分享给团队
- **撤销支持**：⌘Z 撤销任意编辑操作
- **免密写入**：首次授权后，后续切换静默完成，不再弹出密码框

## 安装

### 下载安装（推荐）

1. 前往 [Releases](../../releases) 页面，下载最新的 `SwitchHost.zip`
2. 解压后将 `SwitchHost.app` 拖入 `/Applications` 文件夹
3. **首次打开前**，在终端执行以下命令解除系统隔离：

```bash
xattr -cr /Applications/SwitchHost.app
```

4. 打开应用，首次点击切换时会要求输入一次密码，完成一次性授权后即可免密使用

> **为什么需要这个命令？**
> 应用未经 Apple 公证（需要 $99/年的开发者账号），macOS Gatekeeper 会阻止直接运行。
> `xattr -cr` 仅移除系统给下载文件附加的隔离标记，不影响系统安全。
> 效果等同于在 Finder 中右键 → 打开 → 打开。

### 从源码构建

需要 Xcode 16+、[xcodegen](https://github.com/yonaskolb/XcodeGen)：

```bash
git clone https://github.com/ljguo-latex/switch-host.git
cd switch-host
brew install xcodegen
xcodegen generate
xcodebuild -project SwitchHost.xcodeproj -scheme SwitchHost -configuration Debug \
  -derivedDataPath /tmp/switchhost-build build
cp -r /tmp/switchhost-build/Build/Products/Debug/SwitchHost.app /Applications/
```

## 使用说明

| 操作 | 说明 |
|------|------|
| 左侧开关 | 启用 / 禁用整个分组，自动应用 |
| 条目复选框 | 启用 / 禁用单条记录 |
| 双击条目 | 编辑单条记录 |
| ⌘E | 打开批量编辑（纯文本模式） |
| ⌘N | 新建分组 |
| ⌘Z | 撤销 |
| 单击 / ⌘点击 / Shift点击 | 多选条目后点工具栏按钮复制到剪贴板 |

## 系统要求

- macOS 14.0 (Sonoma) 或更高版本

## License

MIT
