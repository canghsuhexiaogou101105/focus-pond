# 专注鱼塘最小可玩版

一个使用 Godot 4.7 制作的 2D 像素桌面陪伴小游戏。窗口采用无系统边框设计，默认置顶；左侧是一片会呼吸的小池塘，右侧记录今日任务并让小树随完成进度成长。

## 在线地址

Web 版已经发布到 GitHub Pages。线上版本使用原生 HTML、CSS 和 Canvas 2D 实现，避免下载约 38 MB 的 Godot WebAssembly：

```text
https://canghsuhexiaogou101105.github.io/focus-pond/
```

源码仓库：

```text
https://github.com/canghsuhexiaogou101105/focus-pond
```

## 运行方式

```bash
open -a Godot "/Users/cangshuhexiaogou/Desktop/图片/focus-pond/project.godot"
```

在 Godot 编辑器顶部按 `F6`，或在命令行运行：

```bash
"/Applications/Godot.app/Contents/MacOS/Godot" --path "/Users/cangshuhexiaogou/Desktop/图片/focus-pond"
```

## 已实现玩法

- 选择 30 秒或 1 分钟专注时长，点击「甩杆」开始倒计时。
- 倒计时结束后自动触发上鱼动画，并从 6 种鱼中随机获得一条。
- 在右侧输入并添加今日任务，勾选后小树成长；取消勾选会同步回退成长阶段。
- 任务、鱼篓数量和最近鱼获会写入本地存档。
- 专注进行中关闭再打开游戏，倒计时会根据结束时间继续。
- 小树共有 7 个视觉阶段：幼芽、新叶、小树、舒展、开花、结果、满枝。
- 顶部像素标题栏支持拖动窗口、切换置顶、最小化和关闭。
- 中英文界面统一使用 Fusion Pixel 12px 简体中文像素字体，界面采用方形边框、硬阴影和 0 圆角。
- Web 版在窄屏下切换为「池塘 / 今日任务」双页面布局，手机竖屏可正常操作。
- Web 版与 Godot 桌面版共享相同的玩法、存档逻辑和像素视觉，但 Web 端不依赖 WASM。

## 工程结构

```text
focus-pond/
├── project.godot
├── icon.svg
├── assets/
│   └── fonts/
│       ├── fusion-pixel-12px-proportional-zh_hans.woff2
│       └── OFL.txt
├── scenes/
│   └── main.tscn
├── scripts/
│   ├── main.gd
│   ├── pond_view.gd
│   ├── tree_view.gd
│   └── fish_icon.gd
├── web/
│   └── shell.html
├── web-lite/
│   ├── index.html
│   ├── styles.css
│   ├── app.js
│   ├── icon.svg
│   └── assets/
└── tests/
    ├── smoke_test.gd
    └── capture_catch.gd
```

- `main.gd`：界面、任务、倒计时、鱼获和存档逻辑。
- `pond_view.gd`：池塘、水面涟漪、钓手、鱼线和鱼获动画。
- `tree_view.gd`：任务进度对应的小树绘制。
- `tests/smoke_test.gd`：无界面自动回归测试。

## 存档位置

macOS 下的存档路径为：

```text
~/Library/Application Support/Godot/app_userdata/专注鱼塘/focus_pond_save.json
```

测试脚本使用独立的 `focus_pond_test_save.json`，运行结束后会自动清理。

## 验证命令

```bash
"/Applications/Godot.app/Contents/MacOS/Godot" --headless --path "/Users/cangshuhexiaogou/Desktop/图片/focus-pond" --script res://tests/smoke_test.gd
```

成功时会输出 `PASS: focus pond smoke test`。

最后更新:2026-11-30
