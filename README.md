# 豆豆视频（DouDouVideo）

> 随心乐享，每一天。

一款从零编写的 iOS 视频播放器，界面风格参考 CatTV（作者：曹逗逗），原生 SwiftUI + AVPlayer，兼容 iOS 15 - iOS 27。

## 下载安装

每次推送代码后，GitHub Actions 会自动在 macOS 云端编译并发布未签名 IPA：

👉 **[Releases](../../releases)** 页面下载最新 `DouDouVideo-x.y.z-unsigned.ipa`

未签名 IPA 用以下任意工具自签后安装：

- 爱思助手（Windows / macOS）
- 轻松签 / 全能签（iOS 端自签）
- Sideloadly / AltStore（Windows / macOS）
- TrollStore（巨魔，支持的系统可直接安装）

## 功能特性

- **内置高质量直播源**：央视频道、综合直播、咪咕聚源、iptv-org 中国大陆 / 全球中文源，打开即看
- **频道列表**：自动解析 M3U / M3U8 播放列表，显示台标、分组，支持频道搜索
- **全屏播放**：原生 AVPlayer 控制条，支持画中画（PiP）、横竖屏切换
- **收藏频道**：一键收藏 / 取消收藏，首页快速进入
- **最近播放**：自动记录观看历史，首页横排快速续看
- **自定义源**：支持添加任意 M3U / M3U8 直播源地址，长按源卡片可刷新 / 复制 / 删除
- **深色界面**：CatTV 风格深色主题 + 橙红渐变卡片
- **数据本地化**：收藏、历史、自定义源、频道缓存全部保存在本机，不收集任何用户数据

## 内置源

内置源位于 `DouDouVideo/Resources/sources.json`，均为公开网络播放列表：

| 名称 | 地址 |
| --- | --- |
| 央视频道 | fanmingming/live `tv/m3u/index.m3u` |
| 综合直播 | fanmingming/live `tv/m3u/itv.m3u` |
| 咪咕聚源 | YanG-1989/m3u `Gather.m3u` |
| 中国大陆 | iptv-org `countries/cn.m3u` |
| 全球中文 | iptv-org `languages/zho.m3u` |

> 公开源可能随网络环境失效或变更，可在首页下拉刷新，或在「设置」里清空频道缓存后重新加载。本应用只提供播放器与源管理能力，不存储、不分发任何视频内容。

## 技术栈

- Swift 5 + SwiftUI
- AVPlayer / AVPlayerViewController（原生播放、画中画）
- Combine（播放状态监听）
- UserDefaults + JSON（收藏、历史、自定义源、缓存持久化）
- 无任何第三方依赖

## 项目结构

```
DouDouVideo/
├── project.yml                     # XcodeGen 工程配置
├── VERSION                         # 版本号（CI 读取）
├── build_ipa.sh                    # Mac 本地一键出 IPA
├── ExportOptions.plist
├── DouDouVideo/
│   ├── App/DouDouVideoApp.swift    # 应用入口
│   ├── Models/Models.swift         # Source / Channel / HistoryItem
│   ├── Services/
│   │   ├── PlaylistParser.swift    # M3U / M3U8 解析
│   │   ├── SourceManager.swift     # 内置源、自定义源、频道缓存
│   │   ├── FavoritesStore.swift    # 收藏
│   │   └── HistoryStore.swift      # 最近播放
│   ├── UI/
│   │   ├── HomeView.swift          # 首页
│   │   ├── ChannelListView.swift   # 频道列表
│   │   ├── SearchView.swift        # 全局搜索
│   │   ├── PlayerView.swift        # 播放页
│   │   ├── AddSourceView.swift     # 添加自定义源
│   │   ├── SettingsView.swift      # 设置
│   │   └── Theme.swift             # 配色
│   ├── Resources/sources.json      # 内置源
│   ├── Assets.xcassets/            # AppIcon / AccentColor
│   └── Info.plist
└── .github/workflows/build-ipa.yml # 云端编译并发布 IPA
```

## 本地开发（需要 Mac）

```bash
# 1. 安装 XcodeGen
brew install xcodegen

# 2. 生成 Xcode 工程
xcodegen generate

# 3. 打开工程
open DouDouVideo.xcodeproj
```

在 Xcode 中选择你的 Development Team 即可真机运行。

### 一键出未签名 IPA

```bash
bash build_ipa.sh
# 输出：build/DouDouVideo-unsigned.ipa
```

### 出已签名 IPA

```bash
DEVELOPMENT_TEAM=你的TeamID BUNDLE_ID=com.yourname.doudouvideo bash build_ipa.sh
```

## 云端自动编译

`.github/workflows/build-ipa.yml` 会在每次 push 到 `main` 或手动触发时：

1. 在 `macos-26` 运行器上安装 XcodeGen 并生成工程
2. `xcodebuild archive`（Release，无签名，iOS 15.0 部署目标）
3. 打包 `DouDouVideo-x.y.z-unsigned.ipa`
4. 上传 Actions Artifact 并创建 / 更新 GitHub Release

## 免责声明

- 本软件仅提供播放界面、源配置管理和本地播放能力，**不预置、不内置、不提供**任何影视内容。
- 内置源均来自公开 GitHub 仓库，内容合法性由源提供方负责；用户自行添加的源由用户自行判断并承担责任。
- 本项目为学习与自用性质，请在遵守所在地法律法规的前提下使用。

## 致谢

- 设计灵感：[CatTV](https://github.com/cx342662/CatTV)（作者：曹逗逗）
- 公开源：fanmingming/live、YanG-1989/m3u、iptv-org/iptv

---

作者：曹逗逗 · GitHub [@s1098559453](https://github.com/s1098559453)
