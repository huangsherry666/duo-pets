# 两个人的桌角

换上两张头像，让你家那两位在桌面上一起摸鱼吧 ♡

**[下载 Mac 版](https://github.com/huangsherry666/duo-pets/releases/download/v0.2.0-beta.1/DuoPets-Mac.zip)　 · 　[下载 Windows 版](https://github.com/huangsherry666/duo-pets/releases/download/v0.2.0-beta.1/DuoPets-Windows.zip)**

解压打开，选好两张图，点「放到桌面」就好啦。

<details>
<summary>第一次打开？</summary>

双击换头像，拖走一位，另一位会跟上。右键能选动作、调大小或切换置顶。

Windows 请先「全部解压」，再打开文件夹里的 DuoPets.exe。需要 64 位 Windows、.NET Framework 4.8 和 Edge WebView2 运行时。Windows 版未签名，待真机验证。

Mac 请打开「两个人的桌角」。需要 macOS 13 或更新版本，体验版未经 Apple 公证。遇到系统拦截请保留安全设置。

</details>

<details>
<summary>构建和测试</summary>

Windows 请使用主分支的 DuoPets.csproj，在安装了 .NET Framework 4.8 开发工具的 Visual Studio 中还原 NuGet 包并生成 x64 版本。

Mac 安装 Xcode 命令行工具，在仓库根目录运行 `bash build.sh`，应用和压缩包会保存在 build 文件夹。体验版未经 Apple 公证。

运行 `node check.cjs` 检查随机动作。运行 `build/两个人的桌角.app/Contents/MacOS/Corner --check` 使用临时头像测试桌宠。

桌面程序使用 main.swift、corner.html、editor.html、art.js 和 Info.plist。index.html 和 dance.html 是早期网页原型。

</details>
