# 两个人的桌角

换上两张头像，让你家那两位在桌面上一起摸鱼吧 ♡

**[下载 Mac 版](https://github.com/huangsherry666/duo-pets/releases/download/v0.2.0-beta.1/DuoPets-Mac.zip)**

解压打开，选好两张图，点「放到桌面」就好啦。

<details>
<summary>怎么玩？</summary>

双击换头像，拖走一位，另一位会跟上。右键能选动作、调大小或切换置顶。窗口上方留点空隙，他们偶尔会探头。

支持 macOS 13 及以上。体验版未经 Apple 公证，遇到系统拦截请保留安全设置。头像只保存在本机。

</details>

<details>
<summary>自己构建</summary>

在 Mac 上安装 Xcode 命令行工具，在仓库根目录运行 `bash build.sh`。程序和压缩包在 `build/` 下。运行 `build/两个人的桌角.app/Contents/MacOS/Corner --check` 检查桌宠，测试使用临时头像配置。

桌面程序使用 main.swift、corner.html、editor.html、art.js 和 Info.plist。index.html 和 dance.html 是早期网页原型。

</details>
