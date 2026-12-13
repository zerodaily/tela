# Tela on Turing GPUs · RTX 20 系列适配实测

[English](#english) · [简体中文](#简体中文) · [Upstream Tela project](https://github.com/sfumato-ai/tela)

This fork records a Turing (`sm_75`) build and deployment profile for **RTX 2060 12GB** and **RTX 2080 Ti 22GB**. The NAS production path is **MiniMax H3 video generation + RelayVSR ×2**. A local 2080 Ti run now completes that 10-second path too, while the broader Turing GPU suite remains partial.

Tela's full product overview, upstream features, and canonical documentation live in the [upstream Tela README](https://github.com/sfumato-ai/tela#readme). This fork keeps its own README focused on our hardware tests, measured timings, and demos.

## English

### What this fork adds

- A tested NAS workflow for running Tela on an **RTX 2060 12GB** with RelayVSR ×2.
- A tested `sm_75` source-build and 10-second H3 + RelayVSR demo for the **RTX 2080 Ti 22GB**, plus the remaining GPU-test failures.
- A NAS wrapper fixed to RelayVSR, plus public MP4 demos and measured timings.

The upstream project currently lists `sm_75` / RTX 20-series GPUs as unsupported. These results are local experiments and do not change upstream's support status.

### Hardware validation

| GPU | Status | Evidence |
|---|---|---|
| RTX 2060 12GB · NAS · `sm_75` | **End-to-end video path verified** | 10.125 s / 243-frame H3 generation, followed by RelayVSR ×2; output audio, 24 fps, and duration preserved. |
| RTX 2080 Ti 22GB · Windows · `sm_75` | **End-to-end path verified; broader suite partial** | Built with `CMAKE_CUDA_ARCHITECTURES=75`. H3 generated 10.125 s / 243 frames at 832 × 480; RelayVSR ×2 produced 1664 × 960. Runtime used the INT8 ConvRot text encoder and `--spark off`. |

The 2080 Ti build still reports `untested` in `tela doctor`. All 68 CPU tests passed; the L0 GPU suite is not green: 44/56 passed, 10 failed, and 2 FP4 tests skipped. L1 testing stopped at `text_encoder_weights`, which consumed 19.7 GiB of host RAM; the real H3 path succeeds with an explicit 12 GB RAM budget. The verified H3 path uses `--spark off`; Spark reblock tests still exceed this GPU's opt-in shared-memory limit. The separate L1 convolution test also failed its locked INT8 hash, although its measured errors were near the FP64 rounding floor.

### RTX 2060 performance

Measured on the NAS RTX 2060 12GB with the same 10.125-second prompt job (243 frames at 24 fps). The 480p and 720p generations use different latent grids, so they produce **different clips** even with the same prompt and seed.

| Path | Generation | RelayVSR ×2 | Total | Output |
|---|---:|---:|---:|---|
| Native 480p | 395.9 s | — | 395.9 s · 6.6 min | 832 × 480 |
| 480p + ×2 | 395.9 s | 104.2 s | **500.1 s · 8.3 min** | **1664 × 960** |
| Native 720 profile | 1457.6 s | — | 1457.6 s · 24.3 min | 1280 × 704 |
| 720 profile + ×2 | 1457.6 s | 247.4 s | 1705.0 s · 28.4 min | 2560 × 1408 |

The 480p + ×2 path finished about **2.9× sooner** than native 720p and produced a larger pixel grid. Because the two H3 generations have different compositions, this is a throughput comparison, not a same-frame quality comparison. A separate persistent-service run completed the 480p + ×2 job in **544.1 s (9.1 min)**.

### RTX 2080 Ti performance

Measured on the local RTX 2080 Ti 22GB with the same prompt, seed, 8-step LoRA, 832 × 480 size, 243 frames, and `--spark off`. This test used Tela v0.5.20 built with `CMAKE_CUDA_ARCHITECTURES=75`, the INT8 ConvRot text encoder downloaded from ModelScope, `--vram-budget 18gb`, and `--ram-budget 12gb`.

| Stage | Wall time | Tela stage timings | Output |
|---|---:|---:|---|
| H3 generation | **283.7 s** | 221.4 s total: DiT 205.1 s, VAE 14.2 s, encode 0.35 s | 832 × 480 · 10.125 s |
| RelayVSR ×2 | **71.1 s** | 66.6 s total: DiT 29.3 s, VAE 37.3 s | 1664 × 960 |
| H3 + RelayVSR ×2 | **354.8 s · 5.9 min** | End-to-end wall time | 1664 × 960 · 24 fps |

The full H3 + RelayVSR path took about **1.4× less wall time** than the NAS RTX 2060 two-pass CLI result (500.1 s). This is not a strict GPU-only comparison: the NAS used NVFP4 text weights and a 7 GB VRAM budget; the 2080 Ti used INT8 text weights and an 18 GB VRAM budget. The prompt encoding was cached from the preceding smoke test; that cold 22-frame smoke needed 48.7 s for text encoding.

The 2080 Ti L0 failures include `head_group_attn` and `kernels_attn_reblock_large` (opt-in shared memory limit), `kernels_linear_norm` (dynamic shared-memory attribute rejected), and `kernels_fuzz` (BF16 oracle mismatch). Other failures were `seedvr2_color_fix`, `ideogram4_attn_d256`, `core_io`, `model_weight_backing`, `nn_primitives`, and `heap_fold_spill_under_cgroup`.

### RTX 2080 Ti performance

Measured on the local RTX 2080 Ti 22GB using the same prompt, seed, 8-step LoRA, 832 × 480 size, 243 frames, and `--spark off`. The run used `--quant text=int8`, `--vram-budget 18gb`, and `--ram-budget 12gb`; the text prompt was already cached from the smoke test.

| Stage | Wall time | Tela stage timings | Output |
|---|---:|---:|---|
| H3 generation | **283.7 s** | 221.4 s total: DiT 205.1 s, VAE 14.2 s, encode 0.35 s | 832 × 480 · 10.125 s |
| RelayVSR ×2 | **71.1 s** | 66.6 s total: DiT 29.3 s, VAE 37.3 s | 1664 × 960 |
| H3 + RelayVSR ×2 | **354.8 s · 5.9 min** | End-to-end wall time | 1664 × 960 · 24 fps |

The NAS RTX 2060's two-pass CLI run took 500.1 s, so this 2080 Ti run was about **1.4× faster end to end**. It is not a strict GPU-only comparison: the 2060 run used an NVFP4 text encoder and a 7 GB VRAM budget; the 2080 Ti run used an INT8 text encoder and an 18 GB VRAM budget. A cold 22-frame smoke run on the 2080 Ti spent 48.7 s encoding the prompt; the 10-second run reused that cached encoding.

### Demo videos / Demo 视频

Each link below is an inline GitHub video player. The 2060 samples were rendered on the NAS; the 2080 Ti samples were rendered locally. The H3 generations are 10.125 seconds / 243 frames at 24 fps. RelayVSR keeps all 243 video frames and the audio track; its MP4 container duration may include AAC padding. / 以下链接会直接显示 GitHub 视频播放器。2060 样片在 NAS 上生成，2080 Ti 样片在本机生成。H3 原片为 10.125 秒、243 帧、24 fps；RelayVSR 保留全部视频帧和音轨，MP4 容器时长可能包含 AAC padding。

#### RTX 2080 Ti · H3 480p / 2080 Ti · H3 原生 480p

https://github.com/user-attachments/assets/1b885fd9-0c3f-4fc9-81fa-c212235230ae

#### RTX 2080 Ti · H3 480p + RelayVSR ×2 / 2080 Ti · H3 480p + RelayVSR ×2

https://github.com/user-attachments/assets/ff8f71cd-9d7a-4020-abe4-1534e8635baf

#### RTX 2080 Ti · H3 480p / 2080 Ti · H3 原生 480p

https://github.com/user-attachments/assets/1b885fd9-0c3f-4fc9-81fa-c212235230ae

#### RTX 2080 Ti · H3 480p + RelayVSR ×2 / 2080 Ti · H3 480p + RelayVSR ×2

https://github.com/user-attachments/assets/ff8f71cd-9d7a-4020-abe4-1534e8635baf

#### Native 480p · 832 × 480 / 原生 480p

https://github.com/user-attachments/assets/dbbbafb7-908b-4409-b13e-18447607c041

#### Native 720 profile · 1280 × 704 / 原生 720 profile

https://github.com/user-attachments/assets/377bdd24-d98c-4e5b-bdf6-ed8ed7213122

#### 480p + RelayVSR ×2 · controlled CLI · 8.3 min / 对照 CLI · 8.3 分钟

https://github.com/user-attachments/assets/a22c579f-d3f3-4c32-b74b-b9a9de0a309d

#### 480p + RelayVSR ×2 · persistent service · 9.1 min / 常驻服务 · 9.1 分钟

https://github.com/user-attachments/assets/b4f4c941-87ae-41fc-9db9-1d6e936a17f2

#### 720 profile + RelayVSR ×2 · 2560 × 1408 · 28.4 min / 28.4 分钟

https://github.com/user-attachments/assets/5a3aa601-d5be-44da-881a-a1ac8e32a22a

### NAS workflow

The wrapper is [`scripts/nas/upscale.sh`](scripts/nas/upscale.sh); it checks for the RelayVSR model files and always selects `relayvsr:x2`.

```bash
bash scripts/nas/upscale.sh /path/to/input.mp4 [output-name]
```

See [`scripts/nas/README.md`](scripts/nas/README.md) for model paths and the `TELA_NAS_ROOT` override.

## 简体中文

### 项目定位

这个 fork 记录并整理了 Tela 在 **RTX 2060 12GB** 和 **RTX 2080 Ti 22GB** 上的 Turing（`sm_75`）构建与运行实测。NAS 生产链路已跑通；本机 2080 Ti 也完成了 10 秒的 **MiniMax H3 生成 + RelayVSR ×2 超分**。Turing 的完整 GPU 测试仍未全通过，详见下表。

Tela 的完整项目介绍、上游功能和正式文档请看[上游 Tela README](https://github.com/sfumato-ai/tela#readme)。这里不重复上游简介，只记录我们自己的显卡适配状态、实测性能和 demo。

### 这个 fork 维护的内容

- NAS RTX 2060 12GB 上已验证的 Tela + RelayVSR ×2 工作流。
- Windows RTX 2080 Ti 22GB 的 `sm_75` 源码构建、10 秒 H3 + RelayVSR demo 和剩余 GPU 测试失败项。
- 固定使用 RelayVSR 的 NAS 脚本、公开 MP4 demo 和实测耗时。

上游目前将 `sm_75` / RTX 20 系列标记为不支持。以下结果是本地实验验证，**不代表上游已经正式支持 Turing**。

### 显卡验证状态

| 显卡 | 状态 | 实测证据 |
|---|---|---|
| RTX 2060 12GB · NAS · `sm_75` | **完整视频链路已跑通** | H3 生成 10.125 秒 / 243 帧，再接 RelayVSR ×2；音频、24 fps 和时长均保留。 |
| RTX 2080 Ti 22GB · Windows · `sm_75` | **端到端链路已验证，完整套件仍部分通过** | 使用 `CMAKE_CUDA_ARCHITECTURES=75` 构建。H3 生成 10.125 秒 / 243 帧、832 × 480，再由 RelayVSR ×2 输出 1664 × 960；使用 INT8 ConvRot 文本编码器并关闭 Spark。 |

2080 Ti 构建在 `tela doctor` 中仍标为 `untested`。68 项 CPU 测试全部通过；L0 GPU 套件未全绿：56 项中 44 项通过、10 项失败、2 项 FP4 测试跳过。L1 测试在 `text_encoder_weights` 处停止，因为该用例占用 19.7 GiB 主机内存；真实 H3 流程使用显式 12 GB RAM 预算后已跑通。单独的 L1 卷积测试未通过锁定 INT8 哈希，不过实测误差接近 FP64 舍入下限。已验证的 H3 流程使用 `--spark off`；Spark reblock 测试仍超过该卡可申请的共享内存上限。

### RTX 2060 性能

NAS RTX 2060 12GB 实测，同一组 10.125 秒生成任务（243 帧、24 fps）。480p 和 720p 的 latent 网格不同，即使 prompt 和 seed 相同，生成的也会是**不同构图的片子**。

| 路径 | 生成耗时 | RelayVSR ×2 | 总耗时 | 输出分辨率 |
|---|---:|---:|---:|---|
| 原生 480p | 395.9 秒 | — | 395.9 秒 · 6.6 分钟 | 832 × 480 |
| 480p + ×2 | 395.9 秒 | 104.2 秒 | **500.1 秒 · 8.3 分钟** | **1664 × 960** |
| 原生 720 profile | 1457.6 秒 | — | 1457.6 秒 · 24.3 分钟 | 1280 × 704 |
| 720 profile + ×2 | 1457.6 秒 | 247.4 秒 | 1705.0 秒 · 28.4 分钟 | 2560 × 1408 |

480p + ×2 比原生 720p **快约 2.9 倍**，输出像素尺寸更大。但两档生成的构图不同，所以这个数字对比的是生产耗时，不是同一帧的画质差异。另一次使用常驻服务跑完整 480p + ×2 流程，实测 **544.1 秒（9.1 分钟）**。

### RTX 2080 Ti 性能

本机 RTX 2080 Ti 22GB 实测使用同一 prompt、seed、8 步 LoRA、832 × 480、243 帧，并关闭 Spark。使用 Tela v0.5.20（`CMAKE_CUDA_ARCHITECTURES=75`）、ModelScope 下载的 INT8 ConvRot 文本编码器、`--vram-budget 18gb` 和 `--ram-budget 12gb`。

| 阶段 | 墙钟耗时 | Tela 阶段计时 | 输出 |
|---|---:|---:|---|
| H3 生成 | **283.7 秒** | 总计 221.4 秒：DiT 205.1 秒、VAE 14.2 秒、编码 0.35 秒 | 832 × 480 · 10.125 秒 |
| RelayVSR ×2 | **71.1 秒** | 总计 66.6 秒：DiT 29.3 秒、VAE 37.3 秒 | 1664 × 960 |
| H3 + RelayVSR ×2 | **354.8 秒 · 5.9 分钟** | 完整链路墙钟耗时 | 1664 × 960 · 24 fps |

这次 2080 Ti 完整链路比 NAS RTX 2060 两步 CLI 实测（500.1 秒）约**快 1.4 倍**。这不是纯 GPU 同配置对比：NAS 使用 NVFP4 文本权重和 7GB 显存预算；2080 Ti 使用 INT8 文本权重和 18GB 显存预算。完整 H3 测试复用了冒烟测试的 prompt cache；22 帧冷启动冒烟的文本编码耗时 48.7 秒。

2080 Ti L0 失败项包括 `head_group_attn` 和 `kernels_attn_reblock_large`（opt-in shared memory 不足）、`kernels_linear_norm`（动态共享内存属性设置被拒）、`kernels_fuzz`（BF16 oracle mismatch）。其余失败项：`seedvr2_color_fix`、`ideogram4_attn_d256`、`core_io`、`model_weight_backing`、`nn_primitives` 和 `heap_fold_spill_under_cgroup`。

### RTX 2080 Ti 性能

本机 RTX 2080 Ti 实测使用同一 prompt、seed、8 步 LoRA、832 × 480、243 帧，并关闭 Spark。运行配置为 `--quant text=int8`、`--vram-budget 18gb`、`--ram-budget 12gb`；10 秒测试复用了冒烟测试生成的文本缓存。

| 阶段 | 墙钟耗时 | Tela 阶段计时 | 输出 |
|---|---:|---:|---|
| H3 生成 | **283.7 秒** | 内部总计 221.4 秒：DiT 205.1 秒、VAE 14.2 秒、编码 0.35 秒 | 832 × 480 · 10.125 秒 |
| RelayVSR ×2 | **71.1 秒** | 内部总计 66.6 秒：DiT 29.3 秒、VAE 37.3 秒 | 1664 × 960 |
| H3 + RelayVSR ×2 | **354.8 秒 · 5.9 分钟** | 完整链路墙钟耗时 | 1664 × 960 · 24 fps |

NAS RTX 2060 两步 CLI 实测为 500.1 秒，因此本次 2080 Ti 完整链路约**快 1.4 倍**。这不是纯 GPU 同配置对比：2060 使用 NVFP4 文本编码器和 7GB 显存预算，2080 Ti 使用 INT8 文本编码器和 18GB 显存预算。2080 Ti 的 22 帧冷启动冒烟测试中，文本编码耗时 48.7 秒；10 秒测试复用了该编码缓存。

### Demo 视频

本页面上方的 **Demo videos / Demo 视频** 区块已经内嵌七段播放器，2060 和 2080 Ti 的样片都可直接点播放。/ Seven inline players for both GPUs are embedded in the **Demo videos / Demo 视频** section above.

### NAS 使用

[`scripts/nas/upscale.sh`](scripts/nas/upscale.sh) 会检查 RelayVSR 权重，并固定调用 `relayvsr:x2`：

```bash
bash scripts/nas/upscale.sh /path/to/input.mp4 [output-name]
```

模型目录和 `TELA_NAS_ROOT` 覆盖方式见 [`scripts/nas/README.md`](scripts/nas/README.md)。

## License and attribution

Tela source and its license are maintained by the [upstream project](https://github.com/sfumato-ai/tela). See the upstream [`LICENSE`](https://github.com/sfumato-ai/tela/blob/main/LICENSE) before use.
