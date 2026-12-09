# 轻云 App 启动图标

与登录页图标同款：纯白底、居中 Material `Icons.cloud` 云朵、云宽占图标约 60%、
垂直渐变 `#4C8DFF`（顶）→ `#2F6BFF`（底），无光晕、无文字、无预绘圆角，
系统遮罩负责切圆角。

## 设计源文件

`docs/assets/app-icon-master.png` —— 1024×1024、不透明、纯白底，云宽 60% 居中。
这是唯一母版，重出任何尺寸都从它缩放。

## 落地结构

### Android
| 资源 | 说明 |
| --- | --- |
| `mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png` | 48/72/96/144/192 legacy 图标，纯白底、云宽 60% |
| `mipmap-anydpi-v26/ic_launcher.xml` | API 26+ 自适应图标 |
| `values/colors.xml` 的 `ic_launcher_background` | 自适应背景层，纯白 `#FFFFFFFF` |
| `mipmap-{...}/ic_launcher_foreground.png` | 108/162/216/324/432 前景层，透明底；云宽占画布 40%，经 72/108 可见区裁切后在桌面呈现约 60% |

### iOS
`ios/Runner/Assets.xcassets/AppIcon.appiconset/icon-1024.png` 与母版一致（纯白底、云宽 60%、不透明）。

## 更换流程

1. 按上表比例重新生成母版、5 个密度 legacy + foreground、iOS 1024
2. 云形为 Material filled cloud 路径（24×24 viewport，实际轮廓 24×16），不要拉成正方形
3. 渐变或底色改了，同步更新本文与 `colors.xml`
