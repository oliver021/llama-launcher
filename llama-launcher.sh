#!/usr/bin/env bash
# ============================================================
#  llama-launcher — interactive llama-server config wizard
#  Zero dependencies · pure bash · Unix / macOS / WSL
# ============================================================

# ── colours ─────────────────────────────────────────────────
if [[ -t 1 ]]; then
  R=$'\033[0;31m'  G=$'\033[0;32m'  Y=$'\033[0;33m'
  C=$'\033[0;36m'  W=$'\033[1;37m'
  D=$'\033[2m'     N=$'\033[0m'
else
  R='' G='' Y='' C='' W='' D='' N=''
fi

# ── helpers ──────────────────────────────────────────────────
hr() {
  printf '%s\n' "${D}────────────────────────────────────────────${N}"
}

hdr() {
  clear
  printf '\n'
  printf '%s\n' "${G}  ██╗     ██╗      █████╗ ███╗   ███╗ █████╗ ${N}"
  printf '%s\n' "${G}  ██║     ██║     ██╔══██╗████╗ ████║██╔══██╗${N}"
  printf '%s\n' "${G}  ██║     ██║     ███████║██╔████╔██║███████║${N}"
  printf '%s\n' "${G}  ██║     ██║     ██╔══██║██║╚██╔╝██║██╔══██║${N}"
  printf '%s\n' "${G}  ███████╗███████╗██║  ██║██║ ╚═╝ ██║██║  ██║${N}"
  printf '%s\n' "${G}  ╚══════╝╚══════╝╚═╝  ╚═╝╚═╝     ╚═╝╚═╝  ╚═╝${N}"
  printf '%s\n\n' "  ${C}llama-server configuration wizard${N}"
  hr
  echo
}

# ask a numbered menu; sets variable named by $2 to the chosen value
# Usage: ask_menu "Question" VAR val1 "label1" val2 "label2" ...
ask_menu() {
  local question="$1"
  local -n _ref="$2"
  shift 2
  local vals=() labels=()
  while (( $# >= 2 )); do
    vals+=("$1")
    labels+=("$2")
    shift 2
  done

  printf '%s\n' "${W}${question}${N}"
  local i
  for i in "${!vals[@]}"; do
    printf '  %s%d)%s %s\n' "${C}" "$(( i + 1 ))" "${N}" "${labels[${i}]}"
  done
  printf '\n'

  local choice
  while true; do
    printf '%s' "${Y}›${N} Enter number [1-${#vals[@]}]: "
    read -r choice
    if [[ "${choice}" =~ ^[0-9]+$ ]] && (( choice >= 1 && choice <= ${#vals[@]} )); then
      _ref="${vals[$(( choice - 1 ))]}"
      printf '%s\n\n' "${G}  ✔ ${labels[$(( choice - 1 ))]}${N}"
      return
    fi
    printf '%s\n' "${R}  Invalid choice. Try again.${N}"
  done
}

# ask a free-text question with optional default
ask_text() {
  local question="$1" default="$2"
  local -n _tref="$3"
  if [[ -n "${default}" ]]; then
    printf '%s %s\n' "${W}${question}${N}" "${D}[default: ${default}]${N}"
  else
    printf '%s\n' "${W}${question}${N}"
  fi
  printf '%s' "${Y}›${N} "
  read -r _tref
  [[ -z "${_tref}" && -n "${default}" ]] && _tref="${default}"
  printf '%s\n\n' "${G}  ✔ ${_tref}${N}"
}

# ask yes/no; sets result to "true"/"false"
ask_yn() {
  local question="$1" default="${2:-y}"
  local -n _ynref="$3"
  local prompt yn
  if [[ "${default}" == "y" ]]; then
    prompt="[Y/n]"
  else
    prompt="[y/N]"
  fi
  printf '%s %s ' "${W}${question}${N}" "${D}${prompt}${N}"
  read -r yn
  [[ -z "${yn}" ]] && yn="${default}"
  if [[ "${yn,,}" == "y" ]]; then
    _ynref="true"
  else
    _ynref="false"
  fi
  printf '\n'
}

# ── wizard state ─────────────────────────────────────────────
# Declared here so ShellCheck can track assignments made via nameref in helpers
MODEL_PATH='' BACKEND='' HOST='' PORT='' CTX_SIZE='' PARALLEL='' NGL=''
THREADS='' THREADS_BATCH='' BATCH='' UBATCH=''
KV_TYPE_K='' KV_TYPE_V='' FLASH_ATTN='' CACHE_REUSE=''
CONT_BATCHING='' METRICS='' VERBOSE='' EXTRA_FLAGS='' CMD=''

# ── wizard steps ─────────────────────────────────────────────

step_model() {
  hdr
  printf '%s\n' "${W}STEP 1 / 6 — Model${N}"
  hr
  echo

  printf '%s\n' "${D}Paste the full path to your .gguf model file.${N}"
  printf '%s\n\n' "${D}Example: /home/user/models/llama-3.1-8b-q4_k_m.gguf${N}"

  local cont
  while true; do
    ask_text "Model path:" "" MODEL_PATH
    if [[ -z "${MODEL_PATH}" ]]; then
      printf '%s\n\n' "${R}  Path cannot be empty.${N}"
    elif [[ ! -f "${MODEL_PATH}" ]]; then
      printf '%s [y/N] ' "${Y}  Warning: file not found at that path. Continue anyway?${N}"
      read -r cont
      [[ "${cont,,}" == "y" ]] && break
    else
      break
    fi
  done

  # show quant info derived from filename (informational only)
  local fname
  fname=$(basename "${MODEL_PATH}")
  printf '%s\n' "${D}  Detected filename: ${fname}${N}"
  if   echo "${fname}" | grep -qi "q4_k_m";  then printf '%s\n' "${D}  Quant: Q4_K_M  — good balance, ~4.8 bpw${N}"
  elif echo "${fname}" | grep -qi "q5_k_m";  then printf '%s\n' "${D}  Quant: Q5_K_M  — higher quality, ~5.7 bpw${N}"
  elif echo "${fname}" | grep -qi "q8_0";    then printf '%s\n' "${D}  Quant: Q8_0    — near-lossless, ~8.5 bpw${N}"
  elif echo "${fname}" | grep -qi "q2_k";    then printf '%s\n' "${D}  Quant: Q2_K    — very small, lower quality${N}"
  elif echo "${fname}" | grep -qi "q6_k";    then printf '%s\n' "${D}  Quant: Q6_K    — high quality, large${N}"
  elif echo "${fname}" | grep -qi "f16";     then printf '%s\n' "${D}  Quant: F16     — full precision, large${N}"
  elif echo "${fname}" | grep -qi "iq4_xs";  then printf '%s\n' "${D}  Quant: IQ4_XS  — imatrix 4-bit, efficient${N}"
  fi
  echo
}

step_backend() {
  hdr
  printf '%s\n' "${W}STEP 2 / 6 — Compute backend${N}"
  hr
  echo
  printf '%s\n\n' "${D}Choose the GPU/CPU backend your llama.cpp build was compiled for.${N}"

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
  printf '%s\n' "${W}STEP 3 / 6 — Server & context${N}"
  hr
  echo

  ask_text "Host to bind:" "127.0.0.1" HOST
  ask_text "Port:" "8080" PORT
  ask_text "Context size (-c):" "4096" CTX_SIZE
  ask_text "Parallel slots — simultaneous requests (--parallel):" "1" PARALLEL

  printf '%s\n\n' "${D}  Tip: slots × context = total KV cache memory.${N}"

  ask_text "GPU layers to offload (-ngl)  [0 = CPU only, 999 = all]:" "999" NGL
}

step_threads() {
  hdr
  printf '%s\n' "${W}STEP 4 / 6 — Threading & batching${N}"
  hr
  echo

  local ncpu
  ncpu=$(nproc 2>/dev/null || sysctl -n hw.logicalcpu 2>/dev/null || echo "?")
  printf '%s\n\n' "${D}  Logical CPU cores detected: ${ncpu}${N}"

  ask_text "CPU threads for generation (-t):" "$(( ncpu > 0 ? ncpu / 2 : 4 ))" THREADS
  ask_text "CPU threads for prompt processing (--threads-batch)  [Enter to match -t]:" "${THREADS}" THREADS_BATCH
  ask_text "Logical batch size (-b)  [token capacity per decode step, power of 2]:" "512" BATCH

  # Validate ubatch <= batch
  while true; do
    ask_text "Physical batch size (--ubatch-size)  [tokens processed per chunk, ≤ -b]:" "512" UBATCH
    if (( UBATCH <= BATCH )); then
      break
    fi
    printf '%s\n\n' "${R}Error:${N} --ubatch-size (${UBATCH}) must be ≤ -b (${BATCH})"
  done
}

step_kvcache() {
  hdr
  printf '%s\n' "${W}STEP 5 / 6 — KV cache${N}"
  hr
  echo
  printf '%s\n\n' "${D}  KV cache stores attention keys/values. Type affects VRAM vs quality.${N}"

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
  printf '%s\n' "${W}STEP 6 / 6 — Extras${N}"
  hr
  echo

  ask_yn "Enable continuous batching (--cont-batching)?  [Recommended for multi-slot setups]" "y" CONT_BATCHING
  ask_yn "Enable metrics endpoint (--metrics)?  [Exposes /metrics for Prometheus]" "n" METRICS
  ask_yn "Log verbose output (--verbose)?" "n" VERBOSE

  ask_text "Custom extra flags (leave blank for none):" "" EXTRA_FLAGS
}

# ── build command ─────────────────────────────────────────────
build_cmd() {
  CMD="llama-server"
  CMD+=" -m \"${MODEL_PATH}\""
  CMD+=" --host ${HOST} --port ${PORT}"
  CMD+=" -c ${CTX_SIZE}"
  CMD+=" --parallel ${PARALLEL}"
  CMD+=" -ngl ${NGL}"
  CMD+=" -t ${THREADS}"
  CMD+=" --threads-batch ${THREADS_BATCH}"
  CMD+=" -b ${BATCH}"
  CMD+=" --ubatch-size ${UBATCH}"
  CMD+=" --cache-type-k ${KV_TYPE_K}"
  CMD+=" --cache-type-v ${KV_TYPE_V}"
  [[ "${FLASH_ATTN}"    == "true" ]] && CMD+=" --flash-attn"
  [[ "${CACHE_REUSE}"   == "true" ]] && CMD+=" --cache-reuse 256"
  [[ "${CONT_BATCHING}" == "true" ]] && CMD+=" --cont-batching"
  [[ "${METRICS}"       == "true" ]] && CMD+=" --metrics"
  [[ "${VERBOSE}"       == "true" ]] && CMD+=" --verbose"
  [[ -n "${EXTRA_FLAGS}"          ]] && CMD+=" ${EXTRA_FLAGS}"
}

# ── summary screen ────────────────────────────────────────────
show_summary() {
  hdr
  printf '%s\n' "${W}Configuration summary${N}"
  hr
  echo

  printf '  %s%-22s%s %s\n' "${C}" "Model:"          "${N}" "${MODEL_PATH}"
  printf '  %s%-22s%s %s\n' "${C}" "Backend:"        "${N}" "${BACKEND}"
  printf '  %s%-22s%s %s\n' "${C}" "Host:Port:"      "${N}" "${HOST}:${PORT}"
  printf '  %s%-22s%s %s\n' "${C}" "Context size:"   "${N}" "${CTX_SIZE}"
  printf '  %s%-22s%s %s\n' "${C}" "Parallel slots:" "${N}" "${PARALLEL}"
  printf '  %s%-22s%s %s\n' "${C}" "GPU layers:"     "${N}" "${NGL}"
  printf '  %s%-22s%s %s\n' "${C}" "Threads (-t):"   "${N}" "${THREADS}"
  printf '  %s%-22s%s %s\n' "${C}" "Batch (-b):"     "${N}" "${BATCH} / ubatch ${UBATCH}"
  printf '  %s%-22s%s %s\n' "${C}" "KV cache k/v:"   "${N}" "${KV_TYPE_K} / ${KV_TYPE_V}"
  printf '  %s%-22s%s %s\n' "${C}" "Flash attn:"     "${N}" "${FLASH_ATTN}"
  printf '  %s%-22s%s %s\n' "${C}" "Cache reuse:"    "${N}" "${CACHE_REUSE}"
  printf '  %s%-22s%s %s\n' "${C}" "Cont-batching:"  "${N}" "${CONT_BATCHING}"
  echo
  hr
  printf '\n%s\n\n' "${W}Command:${N}"
  printf '  %s\n\n' "${G}${CMD}${N}"
  hr
  echo
}

# ── final actions ─────────────────────────────────────────────
final_actions() {
  printf '%s\n\n' "${W}What would you like to do?${N}"
  printf '  %s1)%s Run llama-server now\n' "${C}" "${N}"
  printf '  %s2)%s Save as launch script (llama-server-launch.sh)\n' "${C}" "${N}"
  printf '  %s3)%s Both — save then run\n' "${C}" "${N}"
  printf '  %s4)%s Exit (command printed above)\n\n' "${C}" "${N}"

  local choice
  while true; do
    printf '%s' "${Y}›${N} Enter choice [1-4]: "
    read -r choice
    case "${choice}" in
      1) do_run; break ;;
      2) do_save; break ;;
      3) do_save; do_run; break ;;
      4) printf '\n%s\n\n' "${G}Done. Copy the command above to run manually.${N}"; exit 0 ;;
      *) printf '%s\n' "${R}  Invalid. Enter 1–4.${N}" ;;
    esac
  done
}

do_save() {
  local outfile="llama-server-launch.sh"
  local saved_dir
  saved_dir=$(pwd)
  {
    printf '#!/usr/bin/env bash\n'
    printf '# Generated by llama-launcher\n'
    printf '# Backend: %s\n\n' "${BACKEND}"
    printf '%s\n' "${CMD}"
  } > "${outfile}"
  chmod +x "${outfile}"
  printf '%s\n\n' "${G}  ✔ Saved: ${saved_dir}/${outfile}${N}"
}

do_run() {
  printf '\n%s\n\n' "${G}Starting llama-server…${N}"
  hr
  eval "${CMD}"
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
  printf '%s\n' "${R}Error:${N} 'llama-server' not found on PATH."
  printf 'Download llama.cpp from https://github.com/ggml-org/llama.cpp/releases\n'
  printf 'and make sure the binary is in your PATH before running this wizard.\n'
  exit 1
fi

main
