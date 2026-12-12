# iOS 真机键盘无法收起：升级排查与修复

日期：2026-12-11。

## 环境与结论边界

- 用户报告：iPhone 17、iOS 27.2.1、系统自带键盘；点击 ✅ 或空白无法收起。
- 本地 SDK：Flutter 3.35.0 / Dart 3.9.0。
- 可操作设备：iPhone 17 Simulator / iOS 26.4。当前未连接可调试的真机。
- 旧代码在 Simulator 上点击屏幕键盘的 ✅ 可以收起，因此没有在相同 OS 的真机上确认完整根因。下面两项代码缺口已在本项目自动化测试中复现并修复，不能用它们替代真机验收。

## 上次修复遗漏了什么

1. `KeyboardDismissRegion` 的父级 `GestureDetector.onTap` 只接收没有被子组件赢走的点击。空白区域若属于另一个有点击处理的组件，父级不会执行 `unfocus()`。新增测试在旧代码上失败。
2. 本地 Flutter SDK 的 `TextInputConnection.connectionClosedReceived()` 仅将 Dart 的当前连接置空。原生主动关闭连接后，后续 `unfocus()` 不会再发送 `TextInput.clearClient` / `TextInput.hide`。新增测试在旧代码上观察到平台通道记录为空。这个清理缺口也见于 [Flutter #189263](https://github.com/flutter/flutter/issues/189263)；它是此次真机现象的候选原因，尚未获得该真机的运行日志确认。

以前的 `testTextInput.receiveAction(done)` 直接注入 Flutter 事件，`isVisible` 只代表测试替身的状态；它不会运行 UIKit，也不覆盖原生连接失效。Simulator 还可能连接 Mac 硬件键盘，输入框有焦点但不显示软键盘。

## 实现

- 继续在 `MaterialApp.builder` 中统一包住 Navigator，覆盖普通页面、弹窗和底部弹层。
- 通过 Flutter 的 `EditableTextTapOutsideIntent` / `EditableTextTapUpOutsideIntent` 处理轻点；只在抬手且没有超过移动阈值时结束输入，不抢占按钮或滚动手势。输入框和后缀按钮使用框架的 `TextFieldTapRegion` 分组排除。
- 点空白先结束 composing range，保留当前文字，再释放焦点。✅ / 搜索继续使用 Flutter 默认的完成输入流程。
- iOS 退出输入焦点、恢复前台以及出现无输入焦点的键盘 inset 时，在帧结束后检查焦点。只有仍没有输入框获得焦点，才顺序发送 `TextInput.clearClient`、`TextInput.hide`。两条消息之间没有异步等待，避免清理过程夹入新的输入连接。
- Android / Web 不执行这项 iOS 原生兜底；没有修改 SDK、添加插件或使用 UIKit 私有 API。
- 补齐搜索、用户名、验证码等字段的明确键盘 action；需要换行的字段保留换行。iOS 电话/纯数字键盘可能不提供完成键，仍可点空白结束输入。

## 已完成验证

- 新增 `test/keyboard_dismiss_region_test.dart` 共 12 项：被处理的空白点击、原生连接关闭、切换字段、拖动、后缀按钮、延迟清理与新焦点竞态、恢复前台、无焦点键盘 inset、中文 composing、Android 隔离、done/search。
- 新测试在旧代码上确认两项失败，修复后全部通过；原有底部弹层和保存按钮回归仍通过。
- `flutter analyze`：无问题。
- `flutter test --reporter expanded`：82 项全部通过。
- 修复版 iOS Simulator Debug 构建并启动成功。实际使用屏幕键盘验证：英文输入 → ✅ 收起；再次点输入框 → 唤起；名称 → 描述切换时键盘保持；输入描述 → 点“照片（选填）”空白标签收起；切换系统简体拼音 → 输入 ni → 选择“你” → 完成收起。内容均保留，测试表单关闭且未保存到服务端。
- `flutter build ios --release --no-codesign --dart-define-from-file=config.json --dart-define=PICPAC_ENV=prod`：通过，产物为 `build/ios/iphoneos/Runner.app`。这是未签名的编译验证产物，不是可直接安装的 IPA。

## 真机验收

通过项目原有签名/安装流程完整构建新版，例如 `make release-prod` 后安装新包，或用 Xcode 的 Runner workspace 构建安装。冷启动 App；无需删除 App 数据。

在 iPhone 17 / iOS 27.2.1 的系统英文和中文拼音键盘上验证：

1. 添加/编辑物品、修改套组名称、修改清单名称、用户名与密码、搜索输入：输入后点 ✅ / 搜索或空白，键盘收起且内容保留。
2. 名称和描述之间切换，键盘持续可用；后缀清空/显隐按钮正常；滚动不被识别成轻点。
3. 中文候选字输入、候选尚未确认时点空白、多行换行，检查内容没有丢失。
4. 键盘打开时回桌面或锁屏，再回到 App；关闭弹层、点空白、重新点字段，检查没有残留键盘且可重新输入。
5. 电话/验证码数字键盘没有 ✅ 时，用空白收起。

若仅真机仍失败，需要在连接该设备的同一 Release 包上记录焦点状态、输入连接关闭事件与键盘 inset，区分“完成事件没有送达”和“原生键盘残留”；不要记录用户输入文本或密码。当前没有将 Simulator 结果标记为真机通过。
