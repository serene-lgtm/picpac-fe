# picpac Frontend Guide

本项目是 picpac 手机端 Flutter 前端，只保留 Android 与 iOS 平台工程。

## 目录架构

```text
lib/
  main.dart
  app/
  core/
  features/
assets/
docs/
test/
android/
ios/
```

### `lib/main.dart`

Flutter 入口文件，只负责启动 `PicpacApp`。

### `lib/app/`

应用级配置。

- `app.dart`: 创建 `MaterialApp`，挂载首页和全局依赖
- `theme.dart`: 全局主题、颜色、输入框和 AppBar 样式

### `lib/core/`

跨业务复用的底层能力，不依赖具体功能模块。

- `config/`: 环境配置，例如 API base URL
- `network/`: HTTP client、multipart 请求、统一异常

### `lib/features/`

按业务功能拆分代码。当前已有：

- `items/`: 物品资产功能

`items/` 内部结构：

```text
items/
  data/
    item.dart
    item_repository.dart
  presentation/
    pages/
    widgets/
```

- `data/`: Item model 与 API repository
- `presentation/pages/`: 完整页面
- `presentation/widgets/`: 页面内组件

### `assets/`

App 使用的本地图片和图标在 `pubspec.yaml` 中按文件或目录注册。[页面参考图](../assets/pages/) 供 [界面实现指南](implementation_guide/) 使用，保留原路径，不随 App 打包。

### `docs/`

项目文档。

- `design.md`: 产品和领域概念
- `api.md`: 后端 API 契约
- `frontend.md`: 当前文档

### `android/` / `ios/`

手机端平台工程。业务代码不写在这里，只有平台权限、打包配置、原生能力接入时才修改。

## 当前已接入接口

后端默认端口为 `9090`。

```text
GET  /api/v1/item
POST /api/v1/item
```

`GET /api/v1/item` 用于加载 Items 列表。返回空数组时显示空状态。

`POST /api/v1/item` 用于添加 Item。请求类型为 `multipart/form-data`，字段包括：

- `name`: 必填
- `description`: 可选
- `image`: 可选

## 启动方法

先安装依赖：

```bash
flutter pub get
```

查看可用设备：

```bash
flutter devices
```

### 环境配置与 Makefile

统一使用根目录的 `config.json`，包含 `LOCAL_API_BASE_URL` 和
`PROD_API_BASE_URL` 两个字段。首次克隆项目时执行：

```bash
cp config.example.json config.json
```

填写地址后运行以下命令（需要 Flutter、make 和 Python 3）：

```bash
make run-local       # local 环境启动，默认 debug
make run-prod        # prod 环境启动，默认 debug
make release-local   # local 环境构建 iOS Release IPA
make release-prod    # prod 环境构建 iOS Release IPA
make xcode-local     # 生成 local 的 Xcode Release 配置
make xcode-prod      # 生成 prod 的 Xcode Release 配置
```

可用 `flutter devices` 查看设备，再用 `make run-local DEVICE=设备ID` 指定设备。
也支持 `make run ENV=prod`、`make release ENV=prod`、`make xcode ENV=prod`。
直接执行 `make` 显示帮助。IPA 构建需要有效的 Apple 签名配置，产物在
`build/ios/ipa/`，Archive 在 `build/ios/archive/`。

`make xcode-prod` 完成后，打开 `ios/Runner.xcworkspace`，在 Xcode 中 Archive。
Xcode 沿用最近生成的 Flutter 配置；切换环境后务必重新执行对应命令。
不要手动修改 `Generated.xcconfig`。地址在编译时注入，切换环境需要重新构建，
hot reload 不会切换环境。

local 地址按设备选择：

- iOS 模拟器：`http://localhost:9090`。
- Android 模拟器：`http://10.0.2.2:9090`。
- 手机真机：Mac 当前局域网 IP，例如 `http://192.168.31.176:9090`。
  手机和 Mac 需要网络互通，后端须启动并监听局域网接口，而不是仅监听回环地址。

prod 必须填写真实的 HTTP 或 HTTPS API 地址；示例留空，Makefile 会在构建前阻止缺失或
无效的配置。`local / prod` 与 `debug / release` 独立，Release 不会自动选择 prod。
`config.json` 已被 Git 忽略，仓库只保存示例；配置仅放公开地址，不放密钥。

这些命令等价于传入 `--dart-define-from-file=config.json` 和
`--dart-define=PICPAC_ENV=local`（或 `prod`）。旧的
`--dart-define=PICPAC_API_BASE_URL=...` 仍可显式覆盖地址。
直接 `flutter run` 不会自动读取 JSON；未传参数时仍使用 local 的 localhost 默认值。

## 验证命令

### 静态启动页

- 启动时展示约 2 秒插画，同时读取本地会话。两者完成后进入登录页或物品页，不请求 `GET /api/v1/app/launch-screen`，没有倒计时或跳过按钮。
- 两端使用 `assets/launch-screen.png`，居中等比例铺满，边缘可能裁切。iOS 保留原生启动图。Android 先显示同色背景，由 Flutter 展示完整插画。Android 12 及以上使用透明占位图标，避免系统显示应用图标。
- 替换素材后在项目根目录运行 `flutter pub get` 和 `make splash`，提交原图和生成的原生资源。
- 重新构建安装后从桌面冷启动验证。Hot reload 和 hot restart 均不会更新原生启动画面。

### 自动检查

- 登录续期：受保护接口的 access token 过期时先调用 `/api/v1/auth/refresh`，成功后保留用户资料并保存新 token、重试原请求。并发失败共享一次刷新；刷新返回 400/401/403/404 才清理会话，临时网络/服务错误保留会话。密码错误不会触发续期或退出登录。
- iOS 图片预览只限制一个解码维度以保留比例；物品原图支持左右翻页。未设置头像时，缩略图和全屏预览都直接显示本地默认头像。用户上传的头像加载失败时也使用本地图。
- 默认头像使用 [default_avatar.png](../assets/common/default_avatar.png)，物品盲盒使用 [透明底](../assets/common/cover.webp) 和 [彩底](../assets/common/cover_tile.webp) 两个版本，空套组使用 [open_box.webp](../assets/preset_avatars/pack/open_box.webp)。这些资源随 App 打包。

```bash
flutter analyze
flutter test
```

## Figma 连接代理

如果需要通过 MCP / agent 连接 Figma，先确认本机代理已开启，并在当前终端设置代理端口。

示例：

```bash
export HTTPS_PROXY=http://127.0.0.1:6268
export HTTP_PROXY=http://127.0.0.1:6268
export ALL_PROXY=socks5h://127.0.0.1:6268
```

端口号以本机代理软件实际显示为准。
