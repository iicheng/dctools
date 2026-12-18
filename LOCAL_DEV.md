# 本地开发 + 浏览器实时预览（国内可用，全程免费）

zapp.run 等在线工具在国内可能访问不了。本地方案不依赖外网，用 Flutter SDK + Chrome 即可做到保存即预览。

> 本机已完成安装：Flutter **3.50.3** 位于 `D:\dev\flutter`，国内镜像与 PATH 已配置，项目 `web/` 平台文件已生成。以下步骤仅重装或换机器时需要。

## 1. 设置国内镜像（PowerShell，永久生效）

```powershell
[Environment]::SetEnvironmentVariable("PUB_HOSTED_URL","https://pub.flutter-io.cn","User")
[Environment]::SetEnvironmentVariable("FLUTTER_STORAGE_BASE_URL","https://storage.flutter-io.cn","User")
```

备选镜像（清华 TUNA，上面不行就换这组）：

```powershell
[Environment]::SetEnvironmentVariable("PUB_HOSTED_URL","https://mirrors.tuna.tsinghua.edu.cn/dart-pub","User")
[Environment]::SetEnvironmentVariable("FLUTTER_STORAGE_BASE_URL","https://mirrors.tuna.tsinghua.edu.cn/flutter","User")
```

设置后关掉 PowerShell 重新打开，让环境变量生效。

## 2. 下载并安装 Flutter SDK

1. 浏览器打开版本列表：https://storage.flutter-io.cn/flutter_infra_release/releases/releases_windows.json
2. 找到 `current_release/stable/windows` 对应的 zip 文件名（例如 `flutter_windows_x.x.x-stable.zip`）
3. 下载链接拼法：`https://storage.flutter-io.cn/flutter_infra_release/releases/stable/windows/<上一步的文件名>`
4. 解压到 `D:\dev\flutter`（路径不要有中文和空格）

把 Flutter 加入 PATH：

```powershell
$old = [Environment]::GetEnvironmentVariable("Path","User")
[Environment]::SetEnvironmentVariable("Path","$old;D:\dev\flutter\bin","User")
```

重新打开终端，验证：

```bash
flutter doctor
```

`Flutter` 和 `Chrome` 两项打勾即可，Android/iOS 相关项不用管（我们只用 Web 预览 + GitHub Actions 出 iOS 包）。

## 3. 给项目开启 Web 支持

在项目目录执行（仓库已提交，放心跑；出问题可 `git checkout .` 还原）：

```bash
flutter pub get
flutter create --platforms=web .
```

## 4. 实时预览

最省事：双击项目根目录的 `run_web.bat`，它会先切到项目目录再启动 Chrome 预览。

命令行方式：

```bash
flutter run -d chrome
```

Flutter 3.32+ 想保留页面状态时可加：

```bash
flutter run -d chrome --web-experimental-hot-reload
```

改代码保存后，在终端按 `r` 热重载，或按 `R` 热重启。

## 5. VS Code 方案（推荐）

本机已安装 VS Code 及 `Flutter` / `Dart` 扩展，并配好 `.vscode/launch.json`。

1. 用 VS Code 打开 `local_toolbox` 文件夹（**打开文件夹，不是单个文件**）
2. 按 `F5`，选择 `local_toolbox (Chrome)` 配置启动
3. 保存 `.dart` 文件即自动热重载（也可用调试栏的闪电按钮）

想要 iPhone 边框效果，可再装 VS Code 扩展 **FlutterFrame**：命令面板运行 `FlutterFrame: Start Emulator`，会在编辑器内嵌一个 iPhone 15 Pro 预览面板，支持自动热重载。

## 6. 日常开发循环

1. 本地改代码 → Chrome / FlutterFrame 里秒级看效果
2. 改完确认没问题：

```bash
git add .
git commit -m "改动说明"
git push
```

3. GitHub Actions 出 IPA → 巨魔安装，做真机验证

## 注意

- Web 预览与 iOS 原生有细微渲染差异，但布局、交互、业务逻辑一致
- 不要升级到巨魔不支持的 iOS 版本
