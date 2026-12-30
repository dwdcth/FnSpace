# FnSpace

macOS 小工具：以编程方式触发系统听写（Fn+Space）。

通过 `CGEvent` 合成 Fn ↓ → Space ↓/↑（带 fn 修饰标志）→ Fn ↑ 的按键序列，效果等同于手动按下 Fn+Space，用于在脚本、快捷指令或其他程序中唤起 macOS 听写。

## 特性

- 无界面后台运行（`LSBackgroundOnly`），启动即触发一次
- 命令行模式 `--fire`：输出 `FIRED` / `NOT_TRUSTED` / `POST_FAILED`，便于脚本集成与判断结果
- 通过 `/tmp` 锁文件（`flock`）防止并发重复触发
- 图标由 `make_icon.m` 用 AppKit 程序化生成，无需美术资源

## 环境要求

- macOS 14+（Apple Silicon，arm64）
- Xcode Command Line Tools（`clang` / `iconutil` / `codesign`）

## 构建

```sh
./build.sh
```

脚本会编译 `main.c` 与图标生成器 `make_icon.m`，生成 `/Applications/FnSpace.app` 并完成 ad-hoc 签名（标识符 `local.fnspace.voicekey`）。

## 使用

先在 **系统设置 → 隐私与安全性 → 辅助功能** 中允许 FnSpace（未授权时程序会主动弹出授权提示）。

- **图形方式**：双击 `FnSpace.app` 即触发一次听写按键
- **命令行方式**：

```sh
/Applications/FnSpace.app/Contents/MacOS/FnSpace --fire
```

退出码：`0` 成功，`2` 未获辅助功能权限，`1` 事件发送失败。

## 目录结构

| 文件 | 说明 |
| --- | --- |
| `main.c` | 主程序：按键序列合成、权限检查、并发锁 |
| `make_icon.m` | 应用图标生成器（AppKit 绘制 → iconset → icns） |
| `Info.plist` | Bundle 配置 |
| `build.sh` | 构建与签名脚本 |

## 许可证

[MIT](LICENSE)
