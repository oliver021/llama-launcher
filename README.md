# llama-launcher

![llama-launcher](assets/main-image-logo.png)

An interactive CLI wizard that generates optimized [`llama-server`](https://github.com/ggml-org/llama.cpp) launch commands. **Zero dependencies. Pure shell scripting.** No Python, no Node, no package manager, no config files.

It walks you through 6 steps, then either runs the server immediately or saves a ready-to-use launch script.

## Why llama-launcher?

### Zero Dependencies
- **No runtime dependencies.** Works on any system with Bash or CMD — no Python, Node, Go, or Rust installation required.
- **No package manager overhead.** Skip `pip install`, `npm install`, `brew install`. Single shell script, instant run.
- **Smaller footprint.** Pure shell is ~10 KB. Compare to Python tools (50+ MB with dependencies), Node (200+ MB), Go binaries (5-15 MB).
- **No version conflicts.** No dependency hell, no security patches to manage, no transitive dependency breakage.
- **Universal compatibility.** Works in minimal Docker images (Alpine with just `sh`), embedded systems, air-gapped networks, legacy servers.

### Shell-Only Design
- **Transparent execution.** Read the entire source in minutes. No hidden imports, no black-box libraries. You understand exactly what flags are being assembled.
- **Easy to fork and customize.** Need custom backend detection? Different quantization logic? Just edit the script — no language barrier, no build step.
- **Minimal attack surface.** No interpreters to exploit, no package registry vulnerabilities. The code you see is the code that runs.
- **Works everywhere Bash/CMD exists.** Linux, macOS, WSL, Git Bash, MSYS2, Cygwin — same tool, same behavior.

### Practical Benefits
- **Fast startup.** No interpreter boot time. Wizard runs instantly.
- **Easy distribution.** Include in Docker images, CI/CD pipelines, release archives without bloating them.
- **No environment issues.** Different Python versions? Missing PYTHONPATH? Not your problem.
- **Perfect for infrastructure.** System administrators trust shell scripts. Deploy alongside llama.cpp without adding fragile dependencies.
- **Educational.** Want to see how to build an interactive CLI? Study the code — it's a complete, working example in pure shell.

Use llama-launcher if you value **simplicity, portability, and transparency** over frameworks. It's the Unix philosophy applied to LLM deployment.

## Prerequisites

You need `llama-server` on your PATH. Grab a prebuilt binary for your platform from the [llama.cpp releases page](https://github.com/ggml-org/llama.cpp/releases) and add it to your PATH, or build from source.

A `.gguf` model file is also required. Good sources: [HuggingFace](https://huggingface.co/models?search=gguf), [TheBloke](https://huggingface.co/TheBloke).

## Quick Start

**Linux / macOS / WSL:**
```bash
git clone https://github.com/YOUR_USERNAME/llama-launcher
cd llama-launcher
chmod +x llama-launcher.sh
./llama-launcher.sh
```

**Windows:**
```cmd
git clone https://github.com/oliver021/llama-launcher
cd llama-launcher
llama-launcher.cmd
```

## What the Wizard Configures

The wizard guides you through every meaningful knob that affects performance, VRAM usage, and throughput. Each step prompts for sane defaults based on your hardware (auto-detected CPU cores, VRAM-optimized cache settings, etc.), but you can override anything.

| Step | What it sets |
|------|-------------|
| 1. Model | Path to `.gguf` file — quant type auto-detected and shown |
| 2. Backend | CPU / CUDA / Metal / Vulkan / OpenCL / SYCL |
| 3. Server & context | Host, port, context size (`-c`), parallel slots, GPU layers (`-ngl`) |
| 4. Threading & batching | CPU threads, batch sizes (`-b`, `--ubatch-size`) — core count auto-detected |
| 5. KV cache | Cache types (f16 / q8_0 / q4_0), flash attention, cache reuse |
| 6. Extras | Continuous batching, Prometheus metrics, verbose logging, custom flags |

At the end you choose: **run now**, **save script**, **both**, or **exit** (command is printed regardless).

## Generated Output

- Linux/macOS: `llama-server-launch.sh` (executable)
- Windows: `llama-server-launch.bat`

Both contain the fully assembled command with all your chosen flags, ready to re-run any time.

## Performance Tuning Guide

### GPU Layers (`-ngl`)
- Start with `999` (offload everything to GPU). This is the fastest path.
- If you hit "out of memory" errors, lower it incrementally (80, 60, 40, 20) until it fits.
- Rule of thumb: Larger models need more layers offloaded to avoid CPU bottleneck. Smaller models (7B) can run on fewer layers.

### Context Size (`-c`)
- **8192+:** Useful for long documents, chat histories. Trade-off: more VRAM, slower generation.
- **4096:** Safe default. Fits most workloads, won't saturate typical GPUs.
- **2048:** For tight VRAM budgets or very fast inference on CPU-only setups.

### KV Cache Quantization (`--cache-type-k/v`)
- `f16` (default): Full precision. Best quality, uses ~2x VRAM per token.
- `q8_0`: 8-bit quantization. 75% VRAM savings, negligible quality loss. **Recommended.**
- `q4_0`: 4-bit. 87% savings, slight quality reduction. Use for 70B+ models on small GPUs.

### Flash Attention (`--flash-attn`)
- Enable if your GPU supports it (NVIDIA RTX/H100, Apple M-series, newer AMD). Saves 20-30% VRAM on long contexts.
- Speeds up inference slightly. No quality impact.

### Parallel Slots (`--parallel`)
- Set to 1 if you serve one client at a time (typical use).
- Increase to 2-4 if you're running a public API and expect concurrent requests.
- Warning: Each additional slot reserves a full KV cache. Doubles VRAM per slot.

### Threading (`-t` and `--threads-batch`)
- `--threads-batch -t` balance CPU work between prompt processing and token generation.
- On systems with many cores (32+), experiment with reducing these — diminishing returns after 12-16 threads.
- CPU-only? Use 4-8 threads if you want responsive generation (not just throughput).

### Batch Sizes (`-b` and `--ubatch-size`)
- `--ubatch-size ≤ -b`: Physical batch must fit in GPU memory.
- Increase both for throughput (more tokens per forward pass), decrease for lower latency.
- Powers of 2 (`512`, `1024`) often perform best due to GPU scheduling.

## Common Scenarios

**I have a gaming GPU and want to run a 7B model locally**
- Backend: CUDA
- GPU layers: 999
- KV cache: q8_0
- Context: 4096
- Result: ~30-40 tok/s on RTX 3060 / 4080

**I'm deploying to production on a bare metal server**
- Backend: CUDA or Metal
- GPU layers: Start high, tune down if OOM
- KV cache: q4_0 for 70B models
- Parallel slots: 2-4 for concurrent clients
- Enable metrics for Prometheus monitoring

**I'm running on a Mac with M3/M4**
- Backend: Metal
- GPU layers: 999 (Metal auto-optimizes)
- Context: 8192 (M3/M4 have good VRAM)
- Flash attention: Enable
- Result: Very efficient, great battery life on M-series

**I need CPU-only inference (no GPU)**
- Backend: CPU
- GPU layers: 0
- Threads: 8 (adjust based on core count)
- Batch size: 256 (smaller = lower latency)
- Result: Slow but works anywhere

**I'm containerizing for Docker**
- Shell script fits in minimal images (Alpine)
- Generate the launch script with `./llama-launcher.sh` (save option)
- Bake the script into your image
- No dependencies to install, faster builds, smaller final image

## Contributing

### Linting

The Bash script is validated with [ShellCheck](https://www.shellcheck.net/). No local install needed — just Docker:

```bash
# Default check (matches CI):
./check.sh

# Strict mode — includes style and all optional warnings:
./check.sh --strict
```

`check.sh` will pull the ShellCheck Docker image automatically on first run. CI runs the default check on every push and PR — make sure `./check.sh` passes before submitting.

The Windows script (`llama-launcher.cmd`) is validated on a `windows-latest` runner in CI.

### Keeping Both Scripts in Sync

Every wizard step, flag, and default exists in both `llama-launcher.sh` and `llama-launcher.cmd`. When modifying one, always update the other to match.

## License

MIT
