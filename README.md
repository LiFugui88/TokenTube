# TokenTube

把 Mac 桌面变成一台复古显像管电视。**天才 ＝ 1% 灵感 ＋ 99% Token**。每隔 2.6 秒，屏幕上的 Token 会短暂错位、闪成一个 AI 品牌标志，再切回原文。五个标志轮换一圈共 13 秒。

[下载安装包](https://github.com/LiFugui88/TokenTube/releases/latest) · [中文安装与卸载指南](docs/INSTALL.md) · [从源码构建](#从源码构建) · [MIT 许可](LICENSE)

> 扫描光带从上到下扫过整个显像管，Token 切换时会短暂闪烁和错位。下方预览为 12 帧/秒，实际桌面为 24 帧/秒。

![奶油色电视机的屏幕上，Token 轮流切换为 Codex、Claude、Google Antigravity、DeepSeek 和 Qwen](docs/crt-scan.gif)

## 选哪个安装包？

两个组件相互独立，按需安装。预编译包面向 **Apple Silicon Mac**，无需安装 FFmpeg。构建目标为 macOS 13 及以上，实际验证环境为 macOS 27.3，其他系统版本和 Intel Mac 尚未验证。

| 想要的效果 | 下载 v2.3.0 | 安装后怎么用 |
| --- | --- | --- |
| 使用电脑时，桌面图标下方播放动画 | [TokenTubeDesktop.app](https://github.com/LiFugui88/TokenTube/releases/download/v2.3.0/TokenTubeDesktop-v2.3.0-macOS-arm64.zip) | 解压后拖到 `~/Applications/`，双击启动。在菜单栏电视图标中暂停或退出。 |
| 闲置或移动鼠标到屏幕角落时播放动画 | [TokenTubeClassic.saver](https://github.com/LiFugui88/TokenTube/releases/download/v2.3.0/TokenTubeClassic-v2.3.0-macOS-arm64.zip) | 解压后拖到 `~/Library/Screen Savers/`，在「系统设置 → 墙纸 → 屏幕保护程序 → 自定义 → 其他」中选用。 |

在访达按 **⇧⌘G** 可以输入上面的目录。安装包仅使用本地签名，未经 Apple 公证。请先阅读[首次打开时的安全提示](docs/INSTALL.md#首次打开时的安全提示)，也可以自行构建。

### 桌面、屏保和锁屏

- **动态桌面**在每块显示器上独立循环播放本地视频。菜单栏可控制播放，退出后恢复原墙纸。视频按比例显示，部分屏幕可能留边。
- **屏保**实时绘制电视画面。多显示器共用系统时钟，较晚启动的屏幕会跟上当前动画进度。内建屏和外接屏各有预渲染底图，其他比例按需绘制。
- **锁屏**由 macOS 管理。按 `⌃⌘Q` 不会启动这段动画。想在离开时显示动画并要求解锁，可以把触发角设为「启动屏幕保护程序」，再将屏保启动后需要密码设为「立即」。[查看具体步骤](docs/INSTALL.md#可选的触发角与解锁验证)

程序使用本地资源，不需要登录或联网，不改写系统航拍视频。安装包不会自动更改登录项、触发角或密码策略。

## 从源码构建

使用 Apple Silicon Mac，在已登录图形桌面的终端里运行。需要 Xcode 或 Xcode Command Line Tools。只构建屏保时无需第三方工具。

```sh
# 尚未安装开发工具时先运行 xcode-select --install，等待安装完成
git clone https://github.com/LiFugui88/TokenTube.git
cd TokenTube
make saver
make test
```

桌面应用还需要支持 `hevc_videotoolbox` 的 FFmpeg。已使用 Homebrew 的用户可运行 `brew install ffmpeg`。构建会在本机渲染两段视频，耗时较长。

```sh
ffmpeg -hide_banner -encoders | grep hevc_videotoolbox
make desktop
```

| 命令 | 结果 |
| --- | --- |
| `make build` | 一次构建 `build/TokenTubeClassic.saver` 和 `build/TokenTubeDesktop.app` |
| `make test` | 构建屏保后，在两种尺寸的离屏画布检查六种文字与标志画面 |
| `make package` | 两个组件均已构建后，生成 `dist/` 下的 ZIP 和 SHA-256 摘要 |
| `make clean` | 删除本地 `build/` 目录 |

构建不会安装或运行桌面应用。把构建产物按[安装指南](docs/INSTALL.md)放到相应目录即可。

## 修改画面

- [src/Tube.m](src/Tube.m) 绘制弧面玻璃、文字、扫描线和故障动画。修改后运行 `make clean && make build`，重新生成两套视频和屏保底图。
- [src/controls.h](src/controls.h) 绘制旋钮、刻度和扬声器。[src/icon.m](src/icon.m) 生成应用图标。
- [assets](assets) 包含五张透明底标志图。可替换为同名的 1040 × 460 PNG，保留周围的透明边距。
- [src/Desk.m](src/Desk.m) 管理桌面窗口、显示器变化和菜单栏播放控制。

## 许可与致谢

项目代码采用 [MIT 许可](LICENSE)。品牌图形与字标改编自 [Lobe Icons](https://github.com/lobehub/lobe-icons)，详见[素材说明和许可](ThirdParty/README.md)。各品牌名称和标志归其权利人所有。本项目独立开发，与所展示的品牌无隶属或背书关系。
