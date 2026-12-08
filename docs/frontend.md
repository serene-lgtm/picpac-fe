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

本地 SVG 和图片资源。已在 `pubspec.yaml` 中注册整个 `assets/` 目录。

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

### 启动页排查

- 启动页在冷启动或 hot restart 时请求 `GET /api/v1/app/launch-screen`；hot reload 和从后台回到前台不会再次展示。终端 `flutter run` 中按大写 `R` 可热重启。
- 调试日志以 `[picpac.launch]` 开头，依次记录实际请求地址、配置、图片加载结果和展示结束。不会打印 OSS signed URL。
- 配置请求最多等待 3 秒，远程图片最多等待 10 秒；失败后显示内置图片。远程图片加载完成后才开始计算 `duration_ms`。
- 加载配置和远程图片期间仅显示纯色背景，不提前显示内置插画；失败或未启用配置时显示同色背景上的 picpac 标识，不显示 me_cover 插画。原生 LaunchScreen 同样显示 picpac 标识。
- `skip_enabled=true` 时右上角显示“跳过”，包括图片下载期间；否则隐藏。
- 电脑端 curl 成功仅说明电脑能访问后端；模拟器和真机应在 `config.json` 中配置对应的 `LOCAL_API_BASE_URL`。

### 自动检查

- 登录续期：受保护接口的 access token 过期时先调用 `/api/v1/auth/refresh`，成功后保留用户资料并保存新 token、重试原请求。并发失败共享一次刷新；刷新返回 400/401/403/404 才清理会话，临时网络/服务错误保留会话。密码错误不会触发续期或退出登录。
- iOS 图片预览只限制一个解码维度以保留比例；物品原图支持左右翻页。默认头像原图加载失败时使用本地默认头像。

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

启动图使用 `BoxFit.cover` 等比例铺满屏幕，可能裁切上下或左右边缘；文字、人物等关键内容应留在素材安全区域。原生启动页和 Flutter 加载背景统一为 `#FCF8F5`，修改原生配置后需要重新构建安装，hot restart 不会更新原生启动画面。
