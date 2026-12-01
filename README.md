# UniMusic v2（液态玻璃适配 + 官方网页版/OAuth 登录）

## v2 升级内容
1. **iOS 26 液态玻璃（Liquid Glass）适配**：
   - 自动检测 Xcode 26 / iOS 26 SDK 并启用原生 `.glassEffect(.regular, in: ...)`，在旧版 SDK 下自动降级为高光半透明毛玻璃，确保 GitHub Actions 稳定通过编译。
   - 底栏（「首页」/「我的」）与上方迷你播放器升级为**悬浮液态玻璃胶囊布局**，页面内容可在玻璃后方透出滚动。
2. **网易云 / QQ音乐 / 酷狗官方网页版内嵌登录**：
   - 在「我的」中点击对应平台即可直接打开官方网页版登录你自己的账号，Cookie 持久化保存；在首页搜索时也可以一键在对应平台官方网页中搜索并播放。
3. **Spotify 一键 OAuth PKCE 登录**：
   - 在 Spotify Developer Dashboard 免费创建应用并添加 Redirect URI `unimusic://spotify-callback`，填入 Client ID 后点一键跳转授权即可登录。
4. **本地曲库**：直接从 iPhone「文件」导入 MP3 / M4A / FLAC / WAV，支持后台播放与锁屏控制。

## 更新到 GitHub 重新打包
将本压缩包解压后的文件覆盖上传到你原来的 GitHub 仓库根目录（记得保留 `.github/workflows/build-ipa.yml`），提交后 Actions 会自动编译出新版 `UniMusic.ipa`。
