# 到期提醒（local_toolbox）

解决「券或事项快过期、怕忘记」的问题：记下来，设好过期时间，再选每天 / 隔天 / 每周提醒，到点就提醒你。数据全部保存在手机本地，不联网、不上传。

## 已实现功能（v1.4.0）

| 功能 | 说明 |
| --- | --- |
| 新增提醒 | 选 emoji 或上传图片做图标、填标题备注、选分类（优惠券 / 事项 / 其他）、设到期日期时间、挑卡片颜色，编辑页顶部实时预览、保存按钮吸底 |
| 全部汇总 | 底部导航新增「全部」页，优惠券/事项/其他分类统一汇总，副标题显示待办与 7 天内到期数 |
| 记账编辑 | 点账目卡片可编辑，记一笔按钮上移避开底部导航 |
| 重复提醒频率 | 仅到期日 / 每天 / 隔天 / 每 3 天 / 每周，并可指定每天几点提醒；同一天只提醒一次，过期后不再提醒 |
| 卡片式清单 | 参考打卡 App 的马卡龙色卡片；按「即将过期 / 以后到期 / 已过期 / 已完成」分组 |
| 多维筛选 | 顶部胶囊按时间筛（全部 / 7 天内到期 / 已过期），底部导航按分类筛（清单 / 优惠券 / 事项 / 已完成） |
| 到期提醒 | Web 端每 5 秒轮询弹窗；iOS / Android 按频率批量调度本地通知，App 没打开也能收到 |
| 效果图预览 | 右上角菜单 →「预览提醒效果」，不用等时间到就能看到弹窗长什么样 |

## 当前状态

本目录是 **Flutter 源码工程**，只含 Dart 代码和依赖配置，尚未生成 iOS 原生工程（`ios/` 目录）。
编译步骤必须在 macOS + Xcode 环境完成，但可以用 GitHub Actions 的云端 Mac，不需要本地有 Mac。

本地开发时想实时看预览效果，见 `LOCAL_DEV.md`（Flutter SDK + Chrome，国内镜像可用，免费）。

## 全程免费方案（TrollStore，无 Mac、无 Apple ID）

你的手机已装 TrollStore，签名和证书完全不用考虑：TrollStore 直接安装未签名 IPA，装一次永久有效，没有 7 天过期和 3 个 App 的限制。

1. 把本项目推到 **公开 GitHub 仓库**（公开仓库的 macOS Runner 免费；私有仓库 macOS 分钟数按 10 倍计费）
2. 推到默认分支（通常是 `main`）后，在 Actions 页面手动触发 `.github/workflows/build-ipa.yml`
3. 云端 Mac 执行 `flutter build ios --release --no-codesign`，产出**未签名 IPA**
4. 下载构建产物 `local_toolbox.ipa`，传到 iPhone（AirDrop / 网盘 / 数据线 / 存进「文件」App）
5. 在「文件」App 点 IPA → 分享 → 选 TrollStore；或打开 TrollStore 本体，在 Files 标签页里点选 IPA 安装
6. 安装后在 TrollStore 的 Apps 页管理；卸载也要在 TrollStore 里操作，系统设置里没有删除入口

补充：

- 如果 IPA 有可直接访问的 URL，TrollStore 1.3+ 支持在 Safari 打开 `apple-magnifier://install?url=<IPA直链>` 直接安装
- 不要升级到 TrollStore 不支持的 iOS 版本，否则会失去兼容
- 此方案不走 App Store / TestFlight，也不需要 Apple ID、AltServer、开发者模式

## 在 Mac 上生成 IPA 的步骤

### 1. 准备环境

- 安装 Xcode（App Store 或苹果开发者网站）
- 安装 Flutter SDK（稳定版），并将 `flutter/bin` 加入 PATH
- 验证：`flutter doctor`，确保 iOS 相关项全部打勾

### 2. 生成平台工程并导入源码

```bash
# 新建一个空项目，让它自动生成 ios / android 目录
mkdir toolbox_build && cd toolbox_build
flutter create --org com.yourname --project-name local_toolbox .

# 把本目录的源码覆盖进去（把路径换成你实际放置的位置）
cp -R /path/to/local_toolbox/lib ./lib
cp /path/to/local_toolbox/pubspec.yaml ./pubspec.yaml

# 安装依赖
flutter pub get
```

### 3. 真机调试

```bash
flutter run
```

或用 Xcode 打开 `ios/Runner.xcworkspace`，选择目标设备后点击运行。

### 4. 签名配置

在 Xcode 中打开 `ios/Runner.xcworkspace` → 选中 `Runner` target → `Signing & Capabilities`：

- 勾选 `Automatically manage signing`
- 选择你的 Apple ID 团队（个人免费账号即可用于真机调试）
- 修改 `Bundle Identifier` 为唯一值，例如 `com.yourname.localtoolbox`

### 5. 打包 IPA

```bash
# Ad Hoc / Development 分发（个人使用）
flutter build ipa

# 上架或 TestFlight（需要付费开发者账号）
flutter build ipa --export-method app-store
```

产物位置：`build/ios/ipa/local_toolbox.ipa`

- 个人免费签名：IPA 有效期 7 天，到期需重装
- TestFlight：需要 688 元/年的开发者账号，用 Transporter 上传 IPA
- App Store 上架：同样需要付费账号，且要通过审核（本项目不上架）

## 后续可调整

- 修改配色：编辑 `lib/main.dart` 中的 `seedColor`
- 调整提醒检测频率：`lib/screens/home_screen.dart` 里的 `Timer.periodic`
- 修改通知铃声 / 渠道：`lib/services/notification_service.dart` 里的 `NotificationDetails`
- 接入后端：目前无网络请求，如需连接现有 WebAPI 可在 `lib/services/` 增加 API 服务

## 技术栈

Flutter（Dart）+ shared_preferences（本地存储）+ flutter_local_notifications（本地通知）+ timezone（时区）
