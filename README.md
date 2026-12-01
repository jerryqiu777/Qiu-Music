# UniMusic（自用聚合音乐播放器 iOS 工程）

纯 SwiftUI 编写（iOS 16+，零第三方依赖），内置 GitHub Actions 云端自动编译脚本，**不需要 Mac** 即可生成 `.ipa` 并自签安装到 iPhone。

## 功能概览
- **底栏仅保留「首页」和「我的」**，迷你播放器固定悬浮在底栏上方，点击可展开全屏播放页。
- **首页顶部搜索**：支持按平台筛选（全部平台 / 网易云 / QQ音乐 / 酷狗 / Apple Music / Spotify / 本地）选择对应歌曲。
- **各平台推荐歌单**：首页按平台分组展示推荐歌单，点击可查看歌单曲目并一键播放全部。
- **「我的」账号管理**：支持授权 Apple Music、配置 Spotify Access Token、接入你自建的网易云 / QQ音乐 / 酷狗 API 服务与 Cookie，以及直接从「文件」导入本地 MP3 / M4A / FLAC / WAV 音频。
- **完整音频引擎**：支持后台播放、锁屏与控制中心切歌/拖动进度、顺序/随机/单曲循环、统一收藏与最近播放。

## 零 Mac 云端打包 `.ipa` 步骤

1. 在 GitHub 新建一个仓库（公开或私有均可）。
2. 解压本压缩包，将里面的全部文件（包含隐藏目录 `.github/workflows/build-ipa.yml`）上传到仓库根目录。
3. 打开仓库的 **Actions** 页面，选择 **Build Unsigned iOS IPA**，点击 **Run workflow**（或推送到 `main` 分支自动触发）。
4. 等待约 2–4 分钟编译完成后，在本次运行页面的 **Artifacts** 中下载 **UniMusic-IPA**，解压即得 `UniMusic.ipa`。
5. 使用 **AltStore / SideStore / Sideloadly / TrollStore** 将 `UniMusic.ipa` 签名并安装到你的 iPhone。

## 接入在线音源接口规范（网易云 / QQ音乐 / 酷狗）

在「我的」中填入你自建的 API 服务地址（`https://your-api.com`）后，App 会请求以下两个标准 JSON 接口（请求头自动附带 `Authorization` 和 `X-Music-Cookie`）：

- `GET /recommendations?platform=netease|qq|kugou`
  返回格式：`{"playlists": [{"id": "...", "title": "...", "subtitle": "...", "coverUrl": "...", "tracks": [...]}]}`
- `GET /search?platform=netease|qq|kugou&q=关键词`
  返回格式：`{"tracks": [{"id": "...", "title": "...", "artist": "...", "album": "...", "duration": 220, "artworkUrl": "...", "streamUrl": "https://..."}]}`

> **提示**：免费 Apple ID 自签安装包不支持开启付费开发者才有的 MusicKit 权限，因此 Apple Music 实时曲库授权需要付费苹果开发者账号；本地音频、Spotify API 与自建 HTTP 音源在免费自签环境下均可正常使用。
