# WordLens

拍照学英语单词的 iOS MVP，基于本地 Qwen3-VL-2B、llama.cpp 和 SwiftUI。

## 运行

1. 安装 XcodeGen：`brew install xcodegen`
2. 在项目目录执行：`xcodegen generate`
3. 打开 `WordLens.xcodeproj`
4. 选择 iOS Simulator 或真机运行
5. 首次点击右上角芯片按钮，下载约 1.6 GB 的 Qwen3-VL-2B 模型和视觉组件

模型默认从 ModelScope 下载，文件保存在 App 的 Application Support/Models 目录，不会被 iCloud 备份。

## 当前 MVP

- 相机拍照和相册选图
- 本地 Qwen3-VL-2B 图片识别
- 英文单词、中文释义、音标和发音
- 本地单词本，保存图片和识别结果
- 内存警告时卸载模型

本地模型层参考 PaperReader 的 `llama.xcframework`、`mtmd` 图片输入和 GGUF 管理实现。

## 隐私与支持

- [隐私政策](PRIVACY_POLICY.md)
- [支持页面](SUPPORT.md)
- [提交问题](https://github.com/fayjlu-tech/WordLens/issues)
