# Tela on Turing GPUs · RTX 20 系列适配实测

[English](#english) · [简体中文](#简体中文) · [Upstream Tela project](https://github.com/sfumato-ai/tela)

This fork records a Turing (`sm_75`) build and deployment profile for **RTX 2060 12GB** and **RTX 2080 Ti 22GB**. The NAS production path is **MiniMax H3 video generation + RelayVSR ×2**. The 2080 Ti work is still experimental; see the exact validation status below.

Tela's full product overview, upstream features, and canonical documentation live in the [upstream Tela README](https://github.com/sfumato-ai/tela#readme). This fork keeps its own README focused on our hardware tests, measured timings, and demos.

## English

### What this fork adds

- A tested NAS workflow for running Tela on an **RTX 2060 12GB** with RelayVSR ×2.
- A `sm_75` source-build record for the **RTX 2080 Ti 22GB**, including the kernels tested and the remaining end-to-end blockers.
- A NAS wrapper fixed to RelayVSR, plus public MP4 demos and measured timings.

The upstream project currently lists `sm_75` / RTX 20-series GPUs as unsupported. These results are local experiments and do not change upstream's support status.

### Hardware validation

| GPU | Status | Evidence |
|---|---|---|
| RTX 2060 12GB · NAS · `sm_75` | **End-to-end video path verified** | 10.125 s / 243-frame H3 generation, followed by RelayVSR ×2; output audio, 24 fps, and duration preserved. |
| RTX 2080 Ti 22GB · Windows · `sm_75` | **Experimental / partial** | Built a local `sm_75` binary and verified its cubin. Ten selected GPU test groups passed. Full H3 video generation has not been verified. |

The 2080 Ti run is blocked by the available text encoder being incompatible with that GPU and a Spark attention path requiring more opt-in shared memory than the device provides. We therefore publish no 2080 Ti end-to-end speed or video demo yet.

### RTX 2060 performance

Measured on the NAS RTX 2060 12GB with the same 10.125-second prompt job (243 frames at 24 fps). The 480p and 720p generations use different latent grids, so they produce **different clips** even with the same prompt and seed.

| Path | Generation | RelayVSR ×2 | Total | Output |
|---|---:|---:|---:|---|
| Native 480p | 395.9 s | — | 395.9 s · 6.6 min | 832 × 480 |
| 480p + ×2 | 395.9 s | 104.2 s | **500.1 s · 8.3 min** | **1664 × 960** |
| Native 720 profile | 1457.6 s | — | 1457.6 s · 24.3 min | 1280 × 704 |
| 720 profile + ×2 | 1457.6 s | 247.4 s | 1705.0 s · 28.4 min | 2560 × 1408 |

The 480p + ×2 path finished about **2.9× sooner** than native 720p and produced a larger pixel grid. Because the two H3 generations have different compositions, this is a throughput comparison, not a same-frame quality comparison. A separate persistent-service run completed the 480p + ×2 job in **544.1 s (9.1 min)**.

### Demo videos

All samples below were rendered on the NAS RTX 2060. Each clip is 10.125 seconds, 24 fps, and includes audio.

| Demo | Result | MP4 |
|---|---|---|
| Native 480p | 832 × 480 | [Watch](https://github.com/zerodaily/tela/releases/download/nas-gpu-demos-v1/rtx2060-native-480p.mp4) |
| Native 720 profile | 1280 × 704 | [Watch](https://github.com/zerodaily/tela/releases/download/nas-gpu-demos-v1/rtx2060-native-720p.mp4) |
| 480p + RelayVSR ×2 · controlled CLI | 1664 × 960 · 8.3 min | [Watch](https://github.com/zerodaily/tela/releases/download/nas-gpu-demos-v1/rtx2060-relayvsr-480p-to-960p-cli.mp4) |
| 480p + RelayVSR ×2 · persistent service | 1664 × 960 · 9.1 min | [Watch](https://github.com/zerodaily/tela/releases/download/nas-gpu-demos-v1/rtx2060-relayvsr-480p-to-960p.mp4) |
| 720 profile + RelayVSR ×2 | 2560 × 1408 · 28.4 min measured pipeline | [Watch](https://github.com/zerodaily/tela/releases/download/nas-gpu-demos-v1/rtx2060-relayvsr-720p-to-2k.mp4) |

### NAS workflow

The wrapper is [`scripts/nas/upscale.sh`](scripts/nas/upscale.sh); it checks for the RelayVSR model files and always selects `relayvsr:x2`.

```bash
bash scripts/nas/upscale.sh /path/to/input.mp4 [output-name]
```

See [`scripts/nas/README.md`](scripts/nas/README.md) for model paths and the `TELA_NAS_ROOT` override.

## 简体中文

### 项目定位

这个 fork 记录并整理了 Tela 在 **RTX 2060 12GB** 和 **RTX 2080 Ti 22GB** 上的 Turing（`sm_75`）构建与运行实测。NAS 上已经跑通的生产链路是 **MiniMax H3 生成视频 + RelayVSR ×2 超分**；2080 Ti 仍处于实验阶段，具体状态见下表。

Tela 的完整项目介绍、上游功能和正式文档请看[上游 Tela README](https://github.com/sfumato-ai/tela#readme)。这里不重复上游简介，只记录我们自己的显卡适配状态、实测性能和 demo。

### 这个 fork 维护的内容

- NAS RTX 2060 12GB 上已验证的 Tela + RelayVSR ×2 工作流。
- Windows RTX 2080 Ti 22GB 的 `sm_75` 源码构建记录、已测内核和端到端阻塞项。
- 固定使用 RelayVSR 的 NAS 脚本、公开 MP4 demo 和实测耗时。

上游目前将 `sm_75` / RTX 20 系列标记为不支持。以下结果是本地实验验证，**不代表上游已经正式支持 Turing**。

### 显卡验证状态

| 显卡 | 状态 | 实测证据 |
|---|---|---|
| RTX 2060 12GB · NAS · `sm_75` | **完整视频链路已跑通** | H3 生成 10.125 秒 / 243 帧，再接 RelayVSR ×2；音频、24 fps 和时长均保留。 |
| RTX 2080 Ti 22GB · Windows · `sm_75` | **实验性 / 部分验证** | 已构建本地 `sm_75` 版本并确认包含对应 cubin；10 组已选 GPU 内核测试通过。H3 完整视频生成尚未验证。 |

2080 Ti 当前卡在两处：本机可用的文本编码器与该显卡不兼容；Spark 注意力路径需要的 opt-in shared memory 超出设备能力。因此目前没有 2080 Ti 的端到端速度数据或视频 demo。

### RTX 2060 性能

NAS RTX 2060 12GB 实测，同一组 10.125 秒生成任务（243 帧、24 fps）。480p 和 720p 的 latent 网格不同，即使 prompt 和 seed 相同，生成的也会是**不同构图的片子**。

| 路径 | 生成耗时 | RelayVSR ×2 | 总耗时 | 输出分辨率 |
|---|---:|---:|---:|---|
| 原生 480p | 395.9 秒 | — | 395.9 秒 · 6.6 分钟 | 832 × 480 |
| 480p + ×2 | 395.9 秒 | 104.2 秒 | **500.1 秒 · 8.3 分钟** | **1664 × 960** |
| 原生 720 profile | 1457.6 秒 | — | 1457.6 秒 · 24.3 分钟 | 1280 × 704 |
| 720 profile + ×2 | 1457.6 秒 | 247.4 秒 | 1705.0 秒 · 28.4 分钟 | 2560 × 1408 |

480p + ×2 比原生 720p **快约 2.9 倍**，输出像素尺寸更大。但两档生成的构图不同，所以这个数字对比的是生产耗时，不是同一帧的画质差异。另一次使用常驻服务跑完整 480p + ×2 流程，实测 **544.1 秒（9.1 分钟）**。

### Demo 视频

以下样片均由 NAS RTX 2060 生成，时长 10.125 秒、24 fps，并保留音频。

| Demo | 输出规格 | MP4 |
|---|---|---|
| 原生 480p | 832 × 480 | [观看](https://github.com/zerodaily/tela/releases/download/nas-gpu-demos-v1/rtx2060-native-480p.mp4) |
| 原生 720 profile | 1280 × 704 | [观看](https://github.com/zerodaily/tela/releases/download/nas-gpu-demos-v1/rtx2060-native-720p.mp4) |
| 480p + RelayVSR ×2 · 对照 CLI | 1664 × 960 · 8.3 分钟 | [观看](https://github.com/zerodaily/tela/releases/download/nas-gpu-demos-v1/rtx2060-relayvsr-480p-to-960p-cli.mp4) |
| 480p + RelayVSR ×2 · 常驻服务 | 1664 × 960 · 9.1 分钟 | [观看](https://github.com/zerodaily/tela/releases/download/nas-gpu-demos-v1/rtx2060-relayvsr-480p-to-960p.mp4) |
| 720 profile + RelayVSR ×2 | 2560 × 1408 · 实测链路 28.4 分钟 | [观看](https://github.com/zerodaily/tela/releases/download/nas-gpu-demos-v1/rtx2060-relayvsr-720p-to-2k.mp4) |

### NAS 使用

[`scripts/nas/upscale.sh`](scripts/nas/upscale.sh) 会检查 RelayVSR 权重，并固定调用 `relayvsr:x2`：

```bash
bash scripts/nas/upscale.sh /path/to/input.mp4 [output-name]
```

模型目录和 `TELA_NAS_ROOT` 覆盖方式见 [`scripts/nas/README.md`](scripts/nas/README.md)。

## License and attribution

Tela source and its license are maintained by the [upstream project](https://github.com/sfumato-ai/tela). See the upstream [`LICENSE`](https://github.com/sfumato-ai/tela/blob/main/LICENSE) before use.
