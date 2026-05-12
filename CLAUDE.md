# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What This Is

`llama-launcher` is a zero-dependency interactive CLI wizard that generates optimized `llama-server` (llama.cpp) launch commands. It walks the user through 6 configuration steps and either runs the server immediately or saves a ready-to-use launch script.

Two script files implement identical logic for each platform:
- `llama-launcher.sh` — Bash (Unix/Linux/macOS/WSL)
- `llama-launcher.cmd` — Windows CMD (batch)

No build step, no dependencies, no tests. Run directly:

```
# Unix
./llama-launcher.sh

# Windows
llama-launcher.cmd
```

## Architecture

Both scripts follow the same sequential wizard flow, assembling a `llama-server` command string step by step:

1. **Model** — path to `.gguf` file; auto-detects quantization type from filename (Q4_K_M, Q8_0, F16, etc.) and shows quality notes
2. **Compute backend** — menu: CPU / CUDA / Metal / Vulkan / OpenCL / SYCL
3. **Server & context** — host, port, context size (`-c`), parallel slots (`--parallel`), GPU layers (`-ngl`)
4. **Threading & batching** — CPU threads (`-t`, `--threads-batch`), logical/physical batch sizes (`-b`, `--ubatch-size`); auto-detects core count via `nproc`/`sysctl` (Bash) or `%NUMBER_OF_PROCESSORS%` (CMD)
5. **KV cache** — key/value cache types (`--cache-type-k/v`: f16/q8_0/q4_0), flash attention, cache reuse
6. **Extras** — continuous batching, Prometheus metrics endpoint, verbose logging, free-form extra flags

After collecting all options, a summary table is printed and the user picks: run immediately, save script, both, or exit.

## Key Implementation Patterns

### Bash (`llama-launcher.sh`)
- Helper functions: `ask_menu()`, `ask_text()`, `ask_yn()`, `hr()`, `hdr()`
- ANSI color variables (`R`, `G`, `Y`, `B`, `C`, `W`, `D`) set conditionally based on terminal detection
- Command assembled as a string, then either `eval`'d or written to `llama-server-launch.sh` (with `chmod +x`)

### CMD (`llama-launcher.cmd`)
- No ANSI color (removed for compatibility)
- Uses `choice` for menu input and `ERRORLEVEL` for branching
- Arithmetic via `set /a`
- Output saved as `llama-server-launch.bat` (with `pause` appended)

When modifying: keep both scripts in sync. Any new wizard step or flag added to one must be added to the other with equivalent logic adapted for the platform's constraints.
