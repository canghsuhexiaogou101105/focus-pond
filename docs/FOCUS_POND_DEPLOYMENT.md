# 专注鱼塘 Web 部署说明

## 线上地址

- 游戏：https://canghsuhexiaogou101105.github.io/focus-pond/
- 仓库：https://github.com/canghsuhexiaogou101105/focus-pond

## 发布结构

- `main` 分支：Godot 工程源码、测试、Web 导出预设和页面模板。
- `gh-pages` 分支：Godot 导出的静态网站文件，由 GitHub Pages 直接托管。
- Pages 发布目录为 `gh-pages` 分支根目录，HTTPS 已开启。

## Web 导出

项目使用 Godot 4.7.2 的单线程 Web 模板，避免 GitHub Pages 对跨源隔离响应头的额外要求。

```bash
"/Applications/Godot.app/Contents/MacOS/Godot" \
  --headless \
  --path "/Users/cangshuhexiaogou/Desktop/图片/focus-pond" \
  --export-release Web build/web/index.html
```

导出核心文件：

```text
build/web/
├── index.html
├── index.js
├── index.pck
├── index.wasm
├── index.audio.position.worklet.js
├── index.audio.worklet.js
├── index.apple-touch-icon.png
├── index.icon.png
└── index.png
```

## 已验证

- 线上 HTTP 返回 `200`。
- 桌面浏览器视口 `1440×900` 正常加载。
- 手机浏览器视口 `390×844` 正常加载。
- 手机端可切换「池塘 / 今日任务」页面。
- 浏览器控制台无运行错误。
- 自动测试输出 `PASS: focus pond smoke test`。

## 平台限制

浏览器不允许普通网页强制使用系统级“始终置顶”，因此网页版隐藏了该按钮；Godot 桌面版仍保留默认置顶和置顶开关。

最后更新:2026-11-30
