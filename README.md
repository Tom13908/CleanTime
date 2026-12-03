# CleanTime

擦屏幕时锁住所有输入，屏幕变纯黑，方便看出灰尘和污渍。

Locks all input while you wipe the screen. The screen turns black so dust and smudges stand out.

---

## 中文

### 使用

1. 双击 `CleanTime.app`
2. 点「进入CleanTime」
3. 首次运行按提示授予「辅助功能」权限

**退出：同时按住 `⌃ ⌥ ⌘ ⇧ Q` 两秒。** 中途松开任意一个键即取消。

屏幕右下角有一个呼吸的绿点，表示程序仍在运行。按住退出组合键时绿点变黄，并在下方显示进度条。

### 权限

拦截输入依赖「辅助功能」权限。**重新构建后权限会失效**，因为二进制哈希变了。
这时在引导窗口点「重置权限并重试」，再打开系统设置里的开关即可。

### 多语言

跟随系统语言，内置 12 种：简体中文、繁體中文、English、日本語、한국어、Français、Deutsch、Español、Português、Русский、Italiano、Nederlands。

应用名 `CleanTime` 不翻译，所有语言都显示英文。

### 构建

```bash
./build.sh
```

产物是 `dist/CleanTime.app`，通用二进制，Intel 与 Apple 芯片都能运行，约 857 KB。

需要 macOS 14 及以上与命令行工具（`swiftc`）。

### 已知限制

- 多指手势（调度中心、启动台）由系统直接处理，拦不住
- 电源键强制关机是硬件级的，拦不住
- 远程会话（VNC、屏幕共享）里不要用，输入会被一起拦掉

---

## English

### Usage

1. Open `CleanTime.app`
2. Click **Start CleanTime**
3. Grant Accessibility permission when asked

**To exit: hold `⌃ ⌥ ⌘ ⇧ Q` together for two seconds.** Release any key to cancel.

A green dot breathes in the bottom-right corner while the app is running. It turns yellow and shows a progress bar while you hold the exit shortcut.

### Permission

Input interception needs Accessibility permission. **Rebuilding the app invalidates it**, because the binary hash changes. Click **Reset permission and retry** in the guide window, then turn the switch back on in System Settings.

### Languages

Follows the system language. 12 languages included:

简体中文 · 繁體中文 · English · 日本語 · 한국어 · Français · Deutsch · Español · Português · Русский · Italiano · Nederlands

The app name `CleanTime` is not translated.

### Build

```bash
./build.sh
```

Output: `dist/CleanTime.app`. A universal binary that runs on both Intel and Apple silicon, about 857 KB.

Requires macOS 14 or later and the command line tools (`swiftc`).

### Known limits

- Multi-finger gestures (Mission Control, Launchpad) are handled by the system and cannot be blocked
- The power button cannot be blocked; a long press is the hardware way out
- Do not use over VNC or screen sharing: input is blocked there too

---

Version 1.0
