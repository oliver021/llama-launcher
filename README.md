# llama-launcher

An interactive CLI wizard that generates optimized [`llama-server`](https://github.com/ggml-org/llama.cpp) launch commands. No config files, no Python, no Node — just a shell script.

It walks you through 6 steps, then either runs the server immediately or saves a ready-to-use launch script.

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
git clone https://github.com/YOUR_USERNAME/llama-launcher
cd llama-launcher
llama-launcher.cmd
```

## What the Wizard Configures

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

## Tips

- **GPU offload:** Set GPU layers (`-ngl`) to `999` to offload everything (default). Lower it if you run out of VRAM.
- **KV cache quantization:** Switching from `f16` to `q8_0` cuts KV cache VRAM roughly in half with minimal quality loss.
- **Flash attention:** Saves VRAM on longer contexts; enable it in step 5.
- **Parallel slots:** Increase `--parallel` only if you're serving multiple simultaneous clients.

## License

MIT
