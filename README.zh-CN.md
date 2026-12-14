# Luma

[English](README.md) | [简体中文](README.zh-CN.md)

Luma 是一款面向 Apple Silicon Mac 的原生菜单栏工具，通过色温、亮度和变暗调节，以及按日间、晚间和就寝时段自动切换的显示配置，调整屏幕观感。项目采用独立实现。

这是 KevinLeeeee323 基于 [Connor Hountalas 的 Luma](https://github.com/chountalas/Luma) 独立维护的 fork。发布标签使用 `-fork.N` 区分版本，并保留上游的 MIT 版权与许可声明。

<p align="center">
  <img src="docs/luma-panel-20261212.png" alt="Luma 菜单栏面板，显示日夜时间图、预置菜单以及色温、亮度和变暗滑块" width="360">
</p>

Luma 不使用 Iris 的源代码、素材、许可机制或私有应用数据，与 Iris、iristech.co 及其他 Iris 产品均无关联。

你可以在右上角菜单选择“清透、轻柔、柔和、均衡、较强、深度、阅读、深夜、自定义”等方案。每个预置会同时更新日间、晚间和就寝三组显示配置；手动调整滑块后会切换为“自定义”。

自定义配置会独立保存。从预置方案切回自定义时，即使重启过 Luma，也会恢复之前的自定义参数。在预置方案上拖动滑块，会生成更新后的自定义配置。切换预置不会改变日程时间和过渡时长。

## 功能

- 从菜单栏调节色温（暖色）、亮度和变暗程度
- 自动切换日间、晚间和就寝配置
- 八个内置预置方案，以及通过滑块编辑的自定义方案
- 根据经纬度计算日出日落，或手动设置时间
- 可选择从现有 Iris 偏好设置中一次性导入显示和日程参数
- 优先通过 CoreGraphics 伽马曲线调节屏幕；显示器不支持时，使用不拦截鼠标点击的遮罩作为备用方式

## 语言

Luma 支持英文和简体中文，默认跟随 Mac 的应用首选语言。在支持单独设置应用语言的 macOS 中，也可以前往“系统设置 → 通用 → 语言与地区 → 应用程序”，为 Luma 选择语言，然后重新启动 Luma。切换语言不会改变预置、自定义配置或日程。

## 日程如何工作

所有日程时间都采用 Mac 的本地时区。手动模式定义一个可以跨越午夜的晚间时段。日照模式则根据日落、日出确定晚间时段；经纬度无效或当天无法计算日出日落时，使用手动备用时间。

启用就寝配置后，就寝时段具有最高优先级，即使其中一部分延伸到了日间，也会使用就寝配置。其余时间在晚间时段内使用晚间配置，其他时间使用日间配置。每个时段包含开始时间、不包含结束时间；开始与结束相同表示该时段为空。“设置 → 显示”会显示今天实际生效且互不重叠的划分，并提示空时段、就寝覆盖日间或晚间被完全覆盖的情况。

“显示”中预置方案下方的“今日安排”与菜单栏使用同一个原生矢量时间图，包含时段图例和当前时间标记。日间、晚间和就寝各自将三项显示滑块放在上方、对应时间放在下方。预览会随设置实时更新，并跟随系统切换亮暗外观。展开“全部时间范围”可查看精确边界。使用日照模式时，预览也会标明当前是否正在采用备用时间。

时间范围描述的是时段切换点。屏幕效果会在切换点前后逐渐过渡：例如，四小时过渡从切换点前两小时开始，到切换点后两小时完成。相邻切换点较近时，过渡窗口会自动缩短，以避免重叠和跳变。日照模式下，日间与晚间的效果随太阳高度渐变；就寝仍使用设定的过渡时长。

## 亮度与变暗强度

两者都在软件层调整画面，不改变显示器的硬件背光。在正常的伽马调节路径中，亮度缩放颜色信号，变暗强度再作一次衰减。在支持的参数范围内，两者合成后的信号系数为 `(亮度 / 100) × (1 - 变暗强度 / 100)`。例如，同一色温下，“亮度 80%＋变暗强度 25%”与“亮度 60%＋变暗强度 0%”会产生相同的伽马表。

目前的遮罩备用方式使用色温和变暗强度来确定遮罩颜色与浓度，没有使用亮度值。因此，这两个控件在备用方式下的表现有所不同。将鼠标停在滑块上可查看简要说明。

## 系统要求

- macOS 14.0 或更高版本
- Apple Silicon Mac

## 下载与安装

从[本 fork 的 Releases](https://github.com/KevinLeeeee323/Luma/releases) 下载 DMG 或 ZIP。退出正在运行的 Luma，将 `Luma.app` 放入 `/Applications`（应用程序），再从新位置启动。应用标识保持一致，替换已有版本会保留设置；同一时间只运行一份 Luma。

本 fork 的构建采用**临时签名，未经 Apple 公证**。macOS 可能拦截首次启动；确认下载来源后，可按 [Apple 的说明](https://support.apple.com/en-us/102445)，在“隐私与安全性”中允许打开。每次发布均附带 `checksums.txt`、`LICENSE.txt` 和 `NOTICE.md`。

如需原作者的版本，可前往[上游 Releases](https://github.com/chountalas/Luma/releases)，或运行 `brew install --cask chountalas/tap/luma`。上游采用自己的签名与发布流程，该 Homebrew 安装命令不会安装本 fork 的新增改动。

## 隐私

Luma 将自身设置保存在本机的 macOS 应用偏好设置中。可选的 Iris 导入功能只读取当前用户的本地 Iris 偏好设置 plist，并转换其中的显示参数，不读取 Iris 源代码、许可数据、账户数据或其他私有应用数据。

## 编译与运行

安装 Xcode 和 XcodeGen，然后运行：

```bash
./script/build_and_run.sh --verify
```

在 macOS 允许时，应用使用 CoreGraphics 伽马表调节屏幕；显示器拒绝直接调节时，会改用不拦截鼠标点击的遮罩。

日常使用 Luma 前，请退出其他屏幕滤镜应用，避免多个应用同时修改显示效果、相互覆盖。

## 打包应用

```bash
RELEASE_LABEL=0.1.11-fork.1 BUILD_NUMBER=2 ./script/package_release.sh
```

生成文件：

- `dist/Luma-0.1.11-fork.1-arm64.dmg`
- `dist/Luma-0.1.11-fork.1-arm64.zip`
- `dist/checksums.txt`
- `dist/LICENSE.txt` 和 `dist/NOTICE.md`，同时包含在应用和 DMG 内

应用内的数字版本来自 `project.yml`，`RELEASE_LABEL` 用于区分 fork 下载版本。本地默认采用临时签名。如需公证，请准备自己的 `CODE_SIGN_IDENTITY` 和 `NOTARY_PROFILE`，然后使用 `script/release.sh`。

## 自动发布 fork 版本

在 `codex/fork-releases` 分支中，先新增 `docs/releases/<标签>.md` 发布说明并提交，再推送形如 `v0.1.11-fork.2` 的附注标签，数字版本须与 `project.yml` 一致。[发布工作流](.github/workflows/build-release.yml) 会运行测试，构建并验证 arm64 DMG/ZIP，保存 Actions 产物，最后发布到本仓库的 GitHub Releases。流程使用 GitHub 内置令牌和临时签名。

只构建、不发布时，可运行 `gh workflow run build-release.yml --ref codex/fork-releases`，然后在对应的 Actions 运行记录中下载文件。标签构建必须有对应的发布说明，所有检查及附件上传成功后才会公开发布。

## 参与贡献

欢迎通过 issue 或 pull request 提交错误修复、兼容性改进和小范围易用性改进。请保持修改集中，并尽可能附上本地构建或测试结果。

安全问题请参阅 [SECURITY.md](SECURITY.md)。

## 许可证

Luma 采用 MIT 许可证，详见 [LICENSE](LICENSE)。
