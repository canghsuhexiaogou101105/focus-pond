# 专注鱼塘 Web 部署说明

## 线上地址

- 游戏：https://canghsuhexiaogou101105.github.io/focus-pond/
- 仓库：https://github.com/canghsuhexiaogou101105/focus-pond

## 发布结构

- `main` 分支：Godot 桌面工程、原生 Web 轻量版、测试和导出配置。
- `gh-pages` 分支：原生 Canvas 2D 轻量版静态网站，由 GitHub Pages 直接托管。
- Pages 发布目录为 `gh-pages` 分支根目录，HTTPS 已开启。

## 性能优化

Godot Web 版本需要加载约 10.25 MB 的压缩 WASM 和约 0.98 MB 的游戏包，实测首屏传输约 11.3 MB，加载约 5.1 秒。

为了改善客户访问速度，线上 Pages 使用 `web-lite/` 原生版本：

- 无 Godot WebAssembly。
- 无第三方前端框架。
- 池塘、钓手、鱼、小树全部使用 Canvas 2D 实时绘制。
- 中文字体按页面实际用字裁剪。
- 任务和专注状态通过 `localStorage` 持久化。
- 桌面与手机共用同一套响应式界面。

优化后首屏传输约 47 KB，首次内容绘制约 24 ms。

## Godot Web 导出

Godot Web 版本仍保留为桌面源码的可选导出方式，使用 Godot 4.7.2 单线程模板：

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

- 桌面浏览器视口 `1440×900` 正常加载。
- 手机浏览器视口 `390×844` 正常加载。
- 手机端可切换「池塘 / 今日任务」页面。
- 任务添加、勾选、小树成长正常。
- 30 秒专注、自动上鱼和鱼获弹窗正常。
- 浏览器控制台无运行错误。
- 自动测试输出 `PASS: focus pond smoke test`。

轻量网页源码位于：

```text
focus-pond/web-lite/
```

## 平台限制

浏览器不允许普通网页强制使用系统级“始终置顶”，因此网页版隐藏了该按钮；Godot 桌面版仍保留默认置顶和置顶开关。

最后更新:2026-11-30
