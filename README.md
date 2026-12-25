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

## 版本规则

版本号从 `1.0.0` 开始，后续按 `1.0.1`、`1.0.2` 递增（当前 `1.0.12`）；发版时只需修改仓库根目录的 `VERSION` 文件并推送，云端会自动打出对应版本号的新 IPA 并创建 Release。

## 功能特性

- **界面**：浅色主题（参考猫猫影视风格）
- **首页**：搜索栏 + 顶部分类 Tab（首页 / 电影 / 剧集 / 综艺 / 动漫 / 短剧 / 纪录片）+ 筛选条（最新/最热/好评、类型、地区、语言、年份）+ 3 列海报网格；「首页」Tab 展示轮播推荐、热播榜、最新更新、为你推荐
- **底部导航**：首页 / 排行榜 / 我的，支持左右滑动切换
- **排行榜**：热播榜 / 最新榜
- **详情 / 选集**：右滑返回
- **详情页**：顶部内嵌播放器（视频/讨论、换源/下载/收藏/分享、选集、详情介绍、作品信息、演职人员）；内嵌播放器左右滑动快进快退；全屏后从当前进度继续播放并显示弹幕；选集横排 + 「共N集」打开「全部剧集」两列网格面板（排序 / 关闭）
- **全屏播放器**：倍速（0.5x-2x）、片头/尾、播放源、选集、画质、弹幕开关、弹幕设置（字号 / 透明度）、发弹幕、画中画
- **弹幕**：内嵌播放器和全屏播放器都会显示弹幕，支持发送弹幕
- **播放页**：按视频比例自动横竖屏（竖版短剧保持竖屏，横版影视自动横屏，也可手动切换），左右拖动快进快退（带时间 HUD）、画质选择（始终可用：清晰度变体 + 片源画质 4K/HD 等，4K 优先）、源选择（线路切换）、选集面板、进度条、画中画、自动下一集
- **搜索**：关键词搜索（聚合全部线路，任意线路下都能搜到并播放）、搜索历史、热门搜索
- **我的**：我的收藏、观看历史、设置（线路切换 / 清空数据 / 关于）
- **免费观看**：聚合公开网络影视资源，无需会员、无广告
- **数据本地化**：收藏、历史、搜索记录全部保存在本机，不收集任何用户数据

## 内置线路

| 名称 | 接口 |
| --- | --- |
| 暴风资源（推荐） | `https://api.apibdzy.com/api.php/provide/vod/` |
| 聚量资源（备用） | `https://api.juliang.live/api/provide/vod/` |
| 360资源（备用） | `https://360zy.com/api.php/provide/vod/` |
| 魔都资源（备用） | `https://caiji.moduapi.cc/api.php/provide/vod/` |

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
├── DouDouVideo.xcodeproj/          # 已提交的 Xcode 工程（含共享 Scheme）
├── project.yml                     # XcodeGen 配置（可选，仅作参考）
├── VERSION                         # 版本号（CI 读取，当前 1.0.0）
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
│   │   ├── HomeView.swift          # 首页（搜索 + 分类 Tab + 筛选 + 网格）
│   │   ├── RankingView.swift       # 排行榜
│   │   ├── DetailView.swift        # 详情（内嵌播放器 + 选集 + 信息）
│   │   ├── PlayerView.swift        # 播放（应用内横屏）
│   │   ├── SearchView.swift        # 搜索
│   │   ├── ProfileView.swift       # 我的
│   │   ├── SettingsView.swift      # 设置
│   │   ├── Components.swift        # 海报卡片等组件
│   │   └── Theme.swift             # 配色
│   ├── Assets.xcassets/            # AppIcon / AccentColor
│   └── Info.plist
├── tools/
│   ├── make_icon.py                # 生成 App 图标
│   └── gen_xcodeproj.py            # 生成 Xcode 工程文件
└── .github/workflows/build-ipa.yml # 云端编译并发布 IPA
```

## 本地开发（需要 Mac）

```bash
# 直接打开工程（无需安装 XcodeGen）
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

1. 在 `macos-15-intel` 运行器上直接使用仓库内已提交的 `DouDouVideo.xcodeproj`
2. `xcodebuild archive`（Release，无签名，iOS 15.0 部署目标）
3. 打包 `DouDouVideo-x.y.z-unsigned.ipa`
4. 上传 Actions Artifact 并创建 / 更新 GitHub Release

## 免责声明

- 本软件为影视聚合播放器，仅提供播放界面与资源解析能力，不存储、不制作、不分发任何视频内容。
- 所有内容均来自第三方公开网络接口，相关权利归原权利人所有；用户自行判断并承担责任。
- 本项目为学习与自用性质，请在遵守所在地法律法规的前提下使用。

---

作者：曹逗逗 · GitHub [@s1098559453](https://github.com/s1098559453)
