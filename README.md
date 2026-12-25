# 豆豆视频（DouDouVideo）

> 随心乐享，每一天。

曹逗逗原创 iOS 影视播放器，腾讯视频 / 爱奇艺风格手机端布局，原生 SwiftUI + AVPlayer，兼容 iOS 15 - iOS 27。

## 下载安装

每次推送代码后，GitHub Actions 会自动在 macOS 云端编译并发布未签名 IPA：

👉 **[Releases](../../releases)** 页面下载最新 `DouDouVideo-x.y.z-unsigned.ipa`

未签名 IPA 用以下任意工具自签后安装：

- 爱思助手（Windows / macOS）
- 轻松签 / 全能签（iOS 端自签）
- Sideloadly / AltStore（Windows / macOS）
- TrollStore（巨魔，支持的系统可直接安装）

## 功能特性

- **首页**：顶部搜索、轮播推荐、分类快捷入口、热播榜（带排名）、最新更新、为你推荐
- **频道**：电影 / 电视剧 / 综艺 / 动漫 / 短剧 / 纪录片 分类，子分类筛选，上拉加载更多
- **详情页**：海报、评分、类型、年份、地区、主演、导演、简介展开、选集网格、播放线路切换、猜你喜欢
- **播放页**：AVPlayer 原生控制条、画中画、自动下一集、选集面板、线路切换
- **搜索**：关键词搜索、搜索历史、热门搜索
- **我的**：我的收藏、观看历史、设置（线路切换 / 清空数据 / 关于）
- **免费观看**：聚合公开网络影视资源，无需会员、无广告
- **数据本地化**：收藏、历史、搜索记录全部保存在本机，不收集任何用户数据

## 内置线路

| 名称 | 接口 |
| --- | --- |
| 暴风资源（推荐） | `https://api.apibdzy.com/api.php/provide/vod/` |
| 无尽资源（备用） | `https://api.wujinapi.me/api.php/provide/vod/` |
| 最达资源（备用） | `https://api.zuidapi.com/api.php/provide/vod/` |

> 所有内容均来自第三方公开接口，本应用不存储、不分发任何视频文件。接口失效时可在「我的 → 设置」切换线路，或首页下拉刷新。

## 技术栈

- Swift 5 + SwiftUI
- AVPlayer / AVPlayerViewController（原生播放、画中画）
- Combine（播放状态监听）
- UserDefaults + JSON（收藏、历史、搜索记录持久化）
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
│   ├── Models/Models.swift         # 影视条目、选集、历史、分类
│   ├── Services/
│   │   ├── VideoAPI.swift          # 资源接口客户端
│   │   ├── VideoStore.swift        # 首页数据
│   │   ├── FavoritesStore.swift    # 收藏
│   │   └── HistoryStore.swift      # 观看历史
│   ├── UI/
│   │   ├── RootView.swift          # 底部三栏
│   │   ├── HomeView.swift          # 首页
│   │   ├── ChannelView.swift       # 频道
│   │   ├── DetailView.swift        # 详情
│   │   ├── PlayerView.swift        # 播放
│   │   ├── SearchView.swift        # 搜索
│   │   ├── ProfileView.swift       # 我的
│   │   ├── SettingsView.swift      # 设置
│   │   ├── Components.swift        # 海报卡片等组件
│   │   └── Theme.swift             # 配色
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

- 本软件为影视聚合播放器，仅提供播放界面与资源解析能力，不存储、不制作、不分发任何视频内容。
- 所有内容均来自第三方公开网络接口，相关权利归原权利人所有；用户自行判断并承担责任。
- 本项目为学习与自用性质，请在遵守所在地法律法规的前提下使用。

---

作者：曹逗逗 · GitHub [@s1098559453](https://github.com/s1098559453)
