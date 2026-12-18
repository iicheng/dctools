# GitHub 推送 + 免费出包操作清单

## 0. 本机已经完成

- 项目已初始化为 Git 仓库，分支 `main`
- 初始代码已提交（Flutter 源码 + 工作流 + 说明文档）

## 1. 在 GitHub 网页创建仓库

1. 打开 https://github.com → 右上角 `+` → `New repository`
2. Repository name 填 `local_toolbox`
3. **选 `Public`**（公开仓库才能免费使用 macOS Runner 编译 iOS）
4. 不要勾选 `Add a README file`、`.gitignore`、`license`（保持空仓库）
5. 点 `Create repository`

## 2. 关联远程仓库并推送

在本项目目录执行（把 `YOUR_USERNAME` 换成你的 GitHub 用户名）：

```bash
git remote add origin https://github.com/YOUR_USERNAME/local_toolbox.git
git branch -M main
git push -u origin main
```

如果推送时要求认证：GitHub 已不支持账号密码，需用 Personal Access Token（PAT）：

1. GitHub → 头像 → `Settings` → `Developer settings` → `Personal access tokens` → `Tokens (classic)`
2. `Generate new token (classic)` → 勾选 `repo` 权限 → 生成并复制 token
3. 推送时用户名填 GitHub 用户名，密码处粘贴 token

如果之前缓存过旧凭据：Windows 控制面板 → 凭据管理器 → Windows 凭据 → 删除 `github.com` 条目后重试。

后续每次改完代码：

```bash
git add .
git commit -m "改动说明"
git push
```

## 3. 云端构建 IPA

1. 打开仓库页面 → `Actions` 标签
2. 左侧选 `Build unsigned IPA (free)` → `Run workflow` → 分支选 `main` → 点绿色按钮
3. 等任务跑完（约几分钟），点开这次运行记录
4. 页面底部 `Artifacts` → 下载 `local_toolbox-unsigned-ipa`（zip）
5. 解压得到 `local_toolbox.ipa`

如果 Actions 页面看不到 workflow，确认 `.github/workflows/build-ipa.yml` 已推送到 `main` 分支。

## 4. 巨魔安装

1. 把 `local_toolbox.ipa` 传到 iPhone：AirDrop / 网盘 / 数据线导入「文件」App
2. 在「文件」App 点 IPA → 分享 → 选 **TrollStore**
3. 或打开 TrollStore → `Files` 标签页 → 点选 IPA 安装
4. 安装后在 TrollStore → `Apps` 页管理；卸载也要在这里操作

## 5. 注意事项

- 源码会公开，本项目没有敏感信息，可以接受
- 不要升级到 TrollStore 不支持的 iOS 版本，否则会失去兼容
- 下载 Artifact 需要登录 GitHub（免费账号即可）
- 构建失败时点开 Actions 的运行日志查看具体报错
