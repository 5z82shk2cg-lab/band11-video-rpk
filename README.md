# Band 11 Video → RPK Converter

把任意视频转换成小米手环 11（Xiaomi Smart Band 11）可安装播放的快应用 `.rpk` 文件。

Convert any video into an installable `.rpk` quick app that plays on the Xiaomi Smart Band 11.

## 功能 Features

- 浏览器版工具（`index.html`）：纯前端把视频逐帧抽成帧序列，生成快应用工程
- 命令行管线（`build.sh`）：ffmpeg 抽帧 → 官方 aiot-toolkit 编译签名 → 结构正确的 `.rpk`
- 针对手环 11 的屏幕（212 × 520）和性能做了优化：
  - 自动按目标体积（默认 5 MB）调节帧质量与帧率
  - 帧率、起始时间、时长、应用名都可调
  - 第一帧自动裁切生成应用图标

## 使用 Usage

### 命令行管线

依赖：`ffmpeg`、Node.js、官方 `aiot-toolkit` 2.0.5 及一个 Vela 快应用模板工程。

```bash
./build.sh <视频文件> [fps=12] [目标MB=5] [起始秒=0] [时长秒] [应用名]
# 例：./build.sh demo.mp4 12 5 0 30 我的视频
```

产物为 `out/band11-video.rpk`，通过小米运动健康的快应用调试/安装通道装入手环。

### 浏览器版

直接用浏览器打开 `index.html`，上传视频即可在本地生成帧序列工程，全程不上传服务器。

## 说明 Notes

- 手环 11 运行 Vela 快应用（`.rpk`），包内是编译后的 `app.js` 与单个 `META-INF/CERT` 签名文件，请勿手工拼包。
- 本项目为个人学习用途，与小米无关。

## License

MIT
