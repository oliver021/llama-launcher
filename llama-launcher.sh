#!/usr/bin/env bash
# ============================================================
#  llama-launcher — interactive llama-server config wizard
#  Zero dependencies · pure bash · Unix / macOS / WSL
# ============================================================

# ── colours ─────────────────────────────────────────────────
if [[ -t 1 ]]; then
  R='\033[0;31m'  G='\033[0;32m'  Y='\033[0;33m'
  B='\033[0;34m'  C='\033[0;36m'  W='\033[1;37m'
  D='\033[2m'     N='\033[0m'
else
  R='' G='' Y='' B='' C='' W='' D='' N=''
fi

# ── helpers ──────────────────────────────────────────────────
hr()  { printf "${D}%s${N}\n" "────────────────────────────────────────────"; }
hdr() {
  clear
  printf "\n${G}  ██╗     ██╗      █████╗ ███╗   ███╗ █████╗ ${N}\n"
  printf "${G}  ██║     ██║     ██╔══██╗████╗ ████║██╔══██╗${N}\n"
  printf "${G}  ██║     ██║     ███████║██╔████╔██║███████║${N}\n"
  printf "${G}  ██║     ██║     ██╔══██║██║╚██╔╝██║██╔══██║${N}\n"
  printf "${G}  ███████╗███████╗██║  ██║██║ ╚═╝ ██║██║  ██║${N}\n"
  printf "${G}  ╚══════╝╚══════╝╚═╝  ╚═╝╚═╝     ╚═╝╚═╝  ╚═╝${N}\n"
  printf "  ${C}llama-server configuration wizard${N}\n\n"
  hr; echo
}

# ask a numbered menu; sets REPLY to the chosen value
# Usage: ask_menu "Question" VAR val1 "label1" val2 "label2" ...
ask_menu() {
  local question="$1"; local -n _ref="$2"; shift 2
  local vals=() labels=()
  while (( $# >= 2 )); do vals+=("$1"); labels+=("$2"); shift 2; done

  printf "${W}%s${N}\n" "$question"
  local i
  for i in "${!vals[@]}"; do
    printf "  ${C}%d)${N} ${labels[$i]}\n" $(( i + 1 ))
  done
  printf "\n"

  while true; do
    printf "${Y}›${N} Enter number [1-%d]: " "${#vals[@]}"
    read -r choice
    if [[ "$choice" =~ ^[0-9]+$ ]] && (( choice >= 1 && choice <= ${#vals[@]} )); then
      _ref="${vals[$(( choice - 1 ))]}"
      printf "${G}  ✔ %s${N}\n\n" "${labels[$(( choice - 1 ))]}"
      return
    fi
    printf "${R}  Invalid choice. Try again.${N}\n"
  done
}

# ask a free-text question with optional default
ask_text() {
  local question="$1" default="$2"
  local -n _tref="$3"
  if [[ -n "$default" ]]; then
    printf "${W}%s${N} ${D}[default: %s]${N}\n" "$question" "$default"
  else
    printf "${W}%s${N}\n" "$question"
  fi
  printf "${Y}›${N} "
  read -r _tref
  [[ -z "$_tref" && -n "$default" ]] && _tref="$default"
  printf "${G}  ✔ %s${N}\n\n" "$_tref"
}

# ask yes/no; sets result to "true"/"false"
ask_yn() {
  local question="$1" default="${2:-y}"
  local -n _ynref="$3"
  local prompt
  [[ "$default" == "y" ]] && prompt="[Y/n]" || prompt="[y/N]"
  printf "${W}%s${N} ${D}%s${N} " "$question" "$prompt"
  read -r yn
  [[ -z "$yn" ]] && yn="$default"
  [[ "${yn,,}" == "y" ]] && _ynref="true" || _ynref="false"
  printf "\n"
}

# ── wizard steps ─────────────────────────────────────────────

step_model() {
  hdr
  printf "${W}STEP 1 / 6 — Model${N}\n"; hr; echo

  printf "${D}Paste the full path to your .gguf model file.${N}\n"
  printf "${D}Example: /home/user/models/llama-3.1-8b-q4_k_m.gguf${N}\n\n"

  while true; do
    ask_text "Model path:" "" MODEL_PATH
    if [[ -z "$MODEL_PATH" ]]; then
      printf "${R}  Path cannot be empty.${N}\n\n"
    elif [[ ! -f "$MODEL_PATH" ]]; then
      printf "${Y}  Warning: file not found at that path. Continue anyway?${N} [y/N] "
      read -r cont
      [[ "${cont,,}" == "y" ]] && break
    else
      break
    fi
  done

  # show quant info derived from filename (informational only)
  local fname
  fname=$(basename "$MODEL_PATH")
  printf "${D}  Detected filename: %s${N}\n" "$fname"
  if   echo "$fname" | grep -qi "q4_k_m";  then printf "${D}  Quant: Q4_K_M  — good balance, ~4.8 bpw${N}\n"
  elif echo "$fname" | grep -qi "q5_k_m";  then printf "${D}  Quant: Q5_K_M  — higher quality, ~5.7 bpw${N}\n"
  elif echo "$fname" | grep -qi "q8_0";    then printf "${D}  Quant: Q8_0    — near-lossless, ~8.5 bpw${N}\n"
  elif echo "$fname" | grep -qi "q2_k";    then printf "${D}  Quant: Q2_K    — very small, lower quality${N}\n"
  elif echo "$fname" | grep -qi "q6_k";    then printf "${D}  Quant: Q6_K    — high quality, large${N}\n"
  elif echo "$fname" | grep -qi "f16";     then printf "${D}  Quant: F16     — full precision, large${N}\n"
  elif echo "$fname" | grep -qi "iq4_xs";  then printf "${D}  Quant: IQ4_XS  — imatrix 4-bit, efficient${N}\n"
  fi
  echo
}

step_backend() {
  hdr
  printf "${W}STEP 2 / 6 — Compute backend${N}\n"; hr; echo
  printf "${D}Choose the GPU/CPU backend your llama.cpp build was compiled for.${N}\n\n"

  ask_menu "Backend:" BACKEND \
    "cpu"    "CPU only              (no GPU, -t threads)" \
    "cuda"   "CUDA                  (NVIDIA GPU, requires CUDA build)" \
    "metal"  "Metal                 (Apple Silicon / macOS)" \
    "vulkan" "Vulkan                (cross-platform GPU)" \
    "opencl" "OpenCL / CLBlast      (older AMD / Intel)" \
    "sycl"   "SYCL / Intel oneAPI   (Intel Arc / Data Center)"
}

step_server() {
  hdr
  printf "${W}STEP 3 / 6 — Server & context${N}\n"; hr; echo

  ask_text "Host to bind:" "127.0.0.1" HOST
  ask_text "Port:" "8080" PORT
  ask_text "Context size (-c):" "4096" CTX_SIZE
  ask_text "Parallel slots — simultaneous requests (--parallel):" "1" PARALLEL

  printf "${D}  Tip: slots × context = total KV cache memory.${N}\n\n"

  ask_text "GPU layers to offload (-ngl)  [0 = CPU only, 999 = all]:" "999" NGL
}

step_threads() {
  hdr
  printf "${W}STEP 4 / 6 — Threading & batching${N}\n"; hr; echo

  local ncpu
  ncpu=$(nproc 2>/dev/null || sysctl -n hw.logicalcpu 2>/dev/null || echo "?")
  printf "${D}  Logical CPU cores detected: %s${N}\n\n" "$ncpu"

  ask_text "CPU threads for generation (-t):" "$(( ncpu > 0 ? ncpu / 2 : 4 ))" THREADS
  ask_text "CPU threads for prompt processing (--threads-batch)  [Enter to match -t]:" "$THREADS" THREADS_BATCH
  ask_text "Logical batch size (-b)  [token capacity per decode step, power of 2]:" "512" BATCH

  # Validate ubatch <= batch
  while true; do
    ask_text "Physical batch size (--ubatch-size)  [tokens processed per chunk, ≤ -b]:" "512" UBATCH
    if (( UBATCH <= BATCH )); then
      break
    fi
    printf "${R}Error:${N} --ubatch-size (%d) must be ≤ -b (%d)\n" "$UBATCH" "$BATCH"
    echo
  done
}

step_kvcache() {
  hdr
  printf "${W}STEP 5 / 6 — KV cache${N}\n"; hr; echo
  printf "${D}  KV cache stores attention keys/values. Type affects VRAM vs quality.${N}\n\n"

  ask_menu "KV cache type — keys (--cache-type-k):" KV_TYPE_K \
    "f16"  "f16   — default full precision" \
    "q8_0" "q8_0  — 8-bit quantized (~50% VRAM, minimal quality loss)" \
    "q4_0" "q4_0  — 4-bit quantized (~25% VRAM, small quality loss)"

  ask_menu "KV cache type — values (--cache-type-v):" KV_TYPE_V \
    "f16"  "f16   — default full precision" \
    "q8_0" "q8_0  — 8-bit quantized" \
    "q4_0" "q4_0  — 4-bit quantized"

  ask_yn "Enable flash attention (--flash-attn)?  [Reduces VRAM; requires fa-compatible build]" "y" FLASH_ATTN

  ask_yn "Enable KV cache reuse across slots (--cache-reuse)?  [Good for shared system-prompt workloads]" "n" CACHE_REUSE
}

step_misc() {
  hdr
  printf "${W}STEP 6 / 6 — Extras${N}\n"; hr; echo

  ask_yn "Enable continuous batching (--cont-batching)?  [Recommended for multi-slot setups]" "y" CONT_BATCHING
  ask_yn "Enable metrics endpoint (--metrics)?  [Exposes /metrics for Prometheus]" "n" METRICS
  ask_yn "Log verbose output (--verbose)?" "n" VERBOSE

  ask_text "Custom extra flags (leave blank for none):" "" EXTRA_FLAGS
}

# ── build command ─────────────────────────────────────────────
build_cmd() {
  CMD="llama-server"
  CMD+=" -m \"$MODEL_PATH\""
  CMD+=" --host $HOST --port $PORT"
  CMD+=" -c $CTX_SIZE"
  CMD+=" --parallel $PARALLEL"
  CMD+=" -ngl $NGL"
  CMD+=" -t $THREADS"
  CMD+=" --threads-batch $THREADS_BATCH"
  CMD+=" -b $BATCH"
  CMD+=" --ubatch-size $UBATCH"
  CMD+=" --cache-type-k $KV_TYPE_K"
  CMD+=" --cache-type-v $KV_TYPE_V"
  [[ "$FLASH_ATTN"    == "true" ]] && CMD+=" --flash-attn"
  [[ "$CACHE_REUSE"   == "true" ]] && CMD+=" --cache-reuse 256"
  [[ "$CONT_BATCHING" == "true" ]] && CMD+=" --cont-batching"
  [[ "$METRICS"       == "true" ]] && CMD+=" --metrics"
  [[ "$VERBOSE"       == "true" ]] && CMD+=" --verbose"
  [[ -n "$EXTRA_FLAGS"          ]] && CMD+=" $EXTRA_FLAGS"
}

# ── summary screen ────────────────────────────────────────────
show_summary() {
  hdr
  printf "${W}Configuration summary${N}\n"; hr; echo

  printf "  ${C}%-22s${N} %s\n"  "Model:"         "$MODEL_PATH"
  printf "  ${C}%-22s${N} %s\n"  "Backend:"        "$BACKEND"
  printf "  ${C}%-22s${N} %s\n"  "Host:Port:"      "$HOST:$PORT"
  printf "  ${C}%-22s${N} %s\n"  "Context size:"   "$CTX_SIZE"
  printf "  ${C}%-22s${N} %s\n"  "Parallel slots:" "$PARALLEL"
  printf "  ${C}%-22s${N} %s\n"  "GPU layers:"     "$NGL"
  printf "  ${C}%-22s${N} %s\n"  "Threads (-t):"   "$THREADS"
  printf "  ${C}%-22s${N} %s\n"  "Batch (-b):"     "$BATCH / ubatch $UBATCH"
  printf "  ${C}%-22s${N} %s\n"  "KV cache k/v:"   "$KV_TYPE_K / $KV_TYPE_V"
  printf "  ${C}%-22s${N} %s\n"  "Flash attn:"     "$FLASH_ATTN"
  printf "  ${C}%-22s${N} %s\n"  "Cache reuse:"    "$CACHE_REUSE"
  printf "  ${C}%-22s${N} %s\n"  "Cont-batching:"  "$CONT_BATCHING"
  echo
  hr
  printf "\n${W}Command:${N}\n\n"
  printf "  ${G}%s${N}\n\n" "$CMD"
  hr; echo
}

# ── final actions ─────────────────────────────────────────────
final_actions() {
  printf "${W}What would you like to do?${N}\n\n"
  printf "  ${C}1)${N} Run llama-server now\n"
  printf "  ${C}2)${N} Save as launch script (llama-server-launch.sh)\n"
  printf "  ${C}3)${N} Both — save then run\n"
  printf "  ${C}4)${N} Exit (command printed above)\n\n"

  while true; do
    printf "${Y}›${N} Enter choice [1-4]: "
    read -r choice
    case "$choice" in
      1) do_run; break ;;
      2) do_save; break ;;
      3) do_save; do_run; break ;;
      4) printf "\n${G}Done. Copy the command above to run manually.${N}\n\n"; exit 0 ;;
      *) printf "${R}  Invalid. Enter 1–4.${N}\n" ;;
    esac
  done
}

do_save() {
  local outfile="llama-server-launch.sh"
  {
    printf "#!/usr/bin/env bash\n"
    printf "# Generated by llama-launcher\n"
    printf "# Backend: %s\n\n" "$BACKEND"
    printf "%s\n" "$CMD"
  } > "$outfile"
  chmod +x "$outfile"
  printf "${G}  ✔ Saved: %s/%s${N}\n\n" "$(pwd)" "$outfile"
}

do_run() {
  printf "\n${G}Starting llama-server…${N}\n\n"
  hr
  eval "$CMD"
}

# ── main ──────────────────────────────────────────────────────
main() {
  step_model
  step_backend
  step_server
  step_threads
  step_kvcache
  step_misc
  build_cmd
  show_summary
  final_actions
}

# ── prerequisite check ────────────────────────────────────────
if ! command -v llama-server &>/dev/null; then
  printf "${R}Error:${N} 'llama-server' not found on PATH.\n"
  printf "Download llama.cpp from https://github.com/ggml-org/llama.cpp/releases\n"
  printf "and make sure the binary is in your PATH before running this wizard.\n"
  exit 1
fi

main
