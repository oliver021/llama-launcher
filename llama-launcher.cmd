@echo off
setlocal EnableDelayedExpansion
chcp 65001 >nul 2>&1

:: ============================================================
::  llama-launcher — interactive llama-server config wizard
::  Zero dependencies · pure CMD · Windows 7+
:: ============================================================

goto :main

:: ── helpers ──────────────────────────────────────────────────

:hr
echo ============================================
goto :eof

:hdr
cls
echo.
echo   ██╗     ██╗      █████╗ ███╗   ███╗ █████╗
echo   ██║     ██║     ██╔══██╗████╗ ████║██╔══██╗
echo   ██║     ██║     ███████║██╔████╔██║███████║
echo   ██║     ██║     ██╔══██║██║╚██╔╝██║██╔══██║
echo   ███████╗███████╗██║  ██║██║  ╚═╝ ██║██║  ██║
echo   ╚══════╝╚══════╝╚═╝  ╚═╝╚═╝     ╚═╝╚═╝  ╚═╝
echo   llama-server configuration wizard
echo.
call :hr
echo.
goto :eof

:: ── step 1: model ─────────────────────────────────────────────

:step_model
call :hdr
echo   STEP 1 / 6 -- Model
call :hr
echo.
echo   Paste the full path to your .gguf model file.
echo   Example: C:\models\llama-3.1-8b-q4_k_m.gguf
echo.

:model_input
set "MODEL_PATH="
set /p "MODEL_PATH=  Path: "
if "%MODEL_PATH%"=="" (
  echo   [!] Path cannot be empty.
  goto :model_input
)

:: quant info from filename
echo.
echo   Filename: %MODEL_PATH%
echo %MODEL_PATH% | findstr /i "q4_k_m"  >nul && echo   Quant info: Q4_K_M  -- good balance, ~4.8 bpw
echo %MODEL_PATH% | findstr /i "q5_k_m"  >nul && echo   Quant info: Q5_K_M  -- higher quality, ~5.7 bpw
echo %MODEL_PATH% | findstr /i "q8_0"    >nul && echo   Quant info: Q8_0    -- near-lossless, ~8.5 bpw
echo %MODEL_PATH% | findstr /i "q2_k"    >nul && echo   Quant info: Q2_K    -- very small, lower quality
echo %MODEL_PATH% | findstr /i "q6_k"    >nul && echo   Quant info: Q6_K    -- high quality, large
echo %MODEL_PATH% | findstr /i "f16"     >nul && echo   Quant info: F16     -- full precision, large
echo %MODEL_PATH% | findstr /i "iq4_xs"  >nul && echo   Quant info: IQ4_XS  -- imatrix 4-bit, efficient
echo.
goto :eof

:: ── step 2: backend ───────────────────────────────────────────

:step_backend
call :hdr
echo   STEP 2 / 6 -- Compute backend
call :hr
echo.
echo   Choose the GPU/CPU backend your llama.cpp build was compiled for.
echo.
echo   1) CPU only              (no GPU, -t threads)
echo   2) CUDA                  (NVIDIA GPU, requires CUDA build)
echo   3) Metal                 (Apple Silicon / macOS)
echo   4) Vulkan                (cross-platform GPU)
echo   5) OpenCL / CLBlast      (older AMD / Intel)
echo   6) SYCL / Intel oneAPI   (Intel Arc / Data Center)
echo.

:backend_input
choice /C 123456 /N /M "  Choice [1-6]: "
if errorlevel 6 ( set "BACKEND=sycl"   & echo   Selected: SYCL / Intel oneAPI   & goto :backend_done )
if errorlevel 5 ( set "BACKEND=opencl" & echo   Selected: OpenCL / CLBlast      & goto :backend_done )
if errorlevel 4 ( set "BACKEND=vulkan" & echo   Selected: Vulkan                & goto :backend_done )
if errorlevel 3 ( set "BACKEND=metal"  & echo   Selected: Metal                 & goto :backend_done )
if errorlevel 2 ( set "BACKEND=cuda"   & echo   Selected: CUDA                  & goto :backend_done )
if errorlevel 1 ( set "BACKEND=cpu"    & echo   Selected: CPU only              & goto :backend_done )
:backend_done
echo.
goto :eof

:: ── step 3: server & context ──────────────────────────────────

:step_server
call :hdr
echo   STEP 3 / 6 -- Server and context
call :hr
echo.

set "HOST=127.0.0.1"
set /p "HOST=  Host to bind [default: 127.0.0.1]: "
if "%HOST%"=="" set "HOST=127.0.0.1"
echo   Set: %HOST%
echo.

set "PORT=8080"
set /p "PORT=  Port [default: 8080]: "
if "%PORT%"=="" set "PORT=8080"
echo   Set: %PORT%
echo.

set "CTX_SIZE=4096"
set /p "CTX_SIZE=  Context size -c [default: 4096]: "
if "%CTX_SIZE%"=="" set "CTX_SIZE=4096"
echo   Set: %CTX_SIZE%
echo.

set "PARALLEL=1"
set /p "PARALLEL=  Parallel slots --parallel [default: 1]: "
if "%PARALLEL%"=="" set "PARALLEL=1"
echo   Set: %PARALLEL%
echo.
echo   Tip: slots x context = total KV cache memory.
echo.

set "NGL=999"
set /p "NGL=  GPU layers -ngl [0=CPU only, 999=all, default: 999]: "
if "%NGL%"=="" set "NGL=999"
echo   Set: %NGL%
echo.
goto :eof

:: ── step 4: threading & batching ──────────────────────────────

:step_threads
call :hdr
echo   STEP 4 / 6 -- Threading and batching
call :hr
echo.

:: detect CPU count
set "NCPU=%NUMBER_OF_PROCESSORS%"
echo   Logical CPU cores detected: %NCPU%
echo.

set /a "DEFAULT_T=%NCPU% / 2"
if %DEFAULT_T% LSS 1 set "DEFAULT_T=4"

set "THREADS=%DEFAULT_T%"
set /p "THREADS=  CPU threads for generation -t [default: %DEFAULT_T%]: "
if "%THREADS%"=="" set "THREADS=%DEFAULT_T%"
echo   Set: %THREADS%
echo.

set "THREADS_BATCH=%THREADS%"
set /p "THREADS_BATCH=  CPU threads for prompt --threads-batch [default: %THREADS%]: "
if "%THREADS_BATCH%"=="" set "THREADS_BATCH=%THREADS%"
echo   Set: %THREADS_BATCH%
echo.

set "BATCH=512"
set /p "BATCH=  Logical batch size -b (power of 2) [default: 512]: "
if "%BATCH%"=="" set "BATCH=512"
echo   Set: %BATCH%
echo.

set "UBATCH=512"
set /p "UBATCH=  Physical batch --ubatch-size (<=b) [default: 512]: "
if "%UBATCH%"=="" set "UBATCH=512"
echo   Set: %UBATCH%
echo.
goto :eof

:: ── step 5: kv cache ──────────────────────────────────────────

:step_kvcache
call :hdr
echo   STEP 5 / 6 -- KV cache
call :hr
echo.
echo   KV cache stores attention keys/values. Type affects VRAM vs quality.
echo.
echo   Key type (--cache-type-k):
echo   1) f16   -- default full precision
echo   2) q8_0  -- 8-bit quantized (~50%% VRAM, minimal quality loss)
echo   3) q4_0  -- 4-bit quantized (~25%% VRAM, small quality loss)
echo.

:kvk_input
choice /C 123 /N /M "  Choice [1-3]: "
if errorlevel 3 ( set "KV_TYPE_K=q4_0" & echo   Selected: q4_0 & goto :kvk_done )
if errorlevel 2 ( set "KV_TYPE_K=q8_0" & echo   Selected: q8_0 & goto :kvk_done )
if errorlevel 1 ( set "KV_TYPE_K=f16"  & echo   Selected: f16  & goto :kvk_done )
:kvk_done
echo.

echo   Value type (--cache-type-v):
echo   1) f16   -- default full precision
echo   2) q8_0  -- 8-bit quantized
echo   3) q4_0  -- 4-bit quantized
echo.

:kvv_input
choice /C 123 /N /M "  Choice [1-3]: "
if errorlevel 3 ( set "KV_TYPE_V=q4_0" & echo   Selected: q4_0 & goto :kvv_done )
if errorlevel 2 ( set "KV_TYPE_V=q8_0" & echo   Selected: q8_0 & goto :kvv_done )
if errorlevel 1 ( set "KV_TYPE_V=f16"  & echo   Selected: f16  & goto :kvv_done )
:kvv_done
echo.

set "FLASH_ATTN=false"
echo   Enable flash attention --flash-attn?
echo   (Reduces VRAM; requires fa-compatible build)
choice /C YN /N /M "  [Y/N]: "
if errorlevel 2 ( set "FLASH_ATTN=false" ) else ( set "FLASH_ATTN=true" )
echo.

set "CACHE_REUSE=false"
echo   Enable KV cache reuse across slots --cache-reuse?
echo   (Good for shared system-prompt workloads)
choice /C YN /N /M "  [Y/N]: "
if errorlevel 2 ( set "CACHE_REUSE=false" ) else ( set "CACHE_REUSE=true" )
echo.
goto :eof

:: ── step 6: extras ────────────────────────────────────────────

:step_misc
call :hdr
echo   STEP 6 / 6 -- Extras
call :hr
echo.

set "CONT_BATCHING=true"
echo   Enable continuous batching --cont-batching?
echo   (Recommended for multi-slot setups)
choice /C YN /N /M "  [Y/N] (default Y): "
if errorlevel 2 ( set "CONT_BATCHING=false" ) else ( set "CONT_BATCHING=true" )
echo.

set "METRICS=false"
echo   Enable metrics endpoint --metrics?
echo   (Exposes /metrics for Prometheus)
choice /C YN /N /M "  [Y/N] (default N): "
if errorlevel 2 ( set "METRICS=false" ) else ( set "METRICS=true" )
echo.

set "VERBOSE=false"
echo   Log verbose output --verbose?
choice /C YN /N /M "  [Y/N] (default N): "
if errorlevel 2 ( set "VERBOSE=false" ) else ( set "VERBOSE=true" )
echo.

set "EXTRA_FLAGS="
set /p "EXTRA_FLAGS=  Extra flags (leave blank for none): "
echo.
goto :eof

:: ── build command ─────────────────────────────────────────────

:build_cmd
set "CMD=llama-server"
set "CMD=%CMD% -m "%MODEL_PATH%""
set "CMD=%CMD% --host %HOST% --port %PORT%"
set "CMD=%CMD% -c %CTX_SIZE%"
set "CMD=%CMD% --parallel %PARALLEL%"
set "CMD=%CMD% -ngl %NGL%"
set "CMD=%CMD% -t %THREADS%"
set "CMD=%CMD% --threads-batch %THREADS_BATCH%"
set "CMD=%CMD% -b %BATCH%"
set "CMD=%CMD% --ubatch-size %UBATCH%"
set "CMD=%CMD% --cache-type-k %KV_TYPE_K%"
set "CMD=%CMD% --cache-type-v %KV_TYPE_V%"
if "%FLASH_ATTN%"=="true"    set "CMD=%CMD% --flash-attn"
if "%CACHE_REUSE%"=="true"   set "CMD=%CMD% --cache-reuse 256"
if "%CONT_BATCHING%"=="true" set "CMD=%CMD% --cont-batching"
if "%METRICS%"=="true"       set "CMD=%CMD% --metrics"
if "%VERBOSE%"=="true"       set "CMD=%CMD% --verbose"
if not "%EXTRA_FLAGS%"==""   set "CMD=%CMD% %EXTRA_FLAGS%"
goto :eof

:: ── summary ───────────────────────────────────────────────────

:show_summary
call :hdr
echo   Configuration summary
call :hr
echo.
echo   Model          : %MODEL_PATH%
echo   Backend        : %BACKEND%
echo   Host:Port      : %HOST%:%PORT%
echo   Context size   : %CTX_SIZE%
echo   Parallel slots : %PARALLEL%
echo   GPU layers     : %NGL%
echo   Threads (-t)   : %THREADS%
echo   Batch (-b)     : %BATCH% / ubatch %UBATCH%
echo   KV cache k/v   : %KV_TYPE_K% / %KV_TYPE_V%
echo   Flash attn     : %FLASH_ATTN%
echo   Cache reuse    : %CACHE_REUSE%
echo   Cont-batching  : %CONT_BATCHING%
echo.
call :hr
echo.
echo   Command:
echo.
echo   %CMD%
echo.
call :hr
echo.
goto :eof

:: ── final actions ─────────────────────────────────────────────

:final_actions
echo   What would you like to do?
echo.
echo   1) Run llama-server now
echo   2) Save as launch script (llama-server-launch.bat)
echo   3) Both -- save then run
echo   4) Exit (command printed above)
echo.

:final_input
choice /C 1234 /N /M "  Choice [1-4]: "
if errorlevel 4 goto :exit_only
if errorlevel 3 ( call :do_save & call :do_run & goto :final_done )
if errorlevel 2 ( call :do_save & goto :final_done )
if errorlevel 1 ( call :do_run  & goto :final_done )
:final_done
goto :eof

:exit_only
echo.
echo   Done. Copy the command above to run manually.
echo.
exit /b 0

:do_save
set "OUTFILE=llama-server-launch.bat"
(
  echo @echo off
  echo :: Generated by llama-launcher
  echo :: Backend: %BACKEND%
  echo.
  echo %CMD%
  echo pause
) > "%OUTFILE%"
echo   Saved: %CD%\%OUTFILE%
echo.
goto :eof

:do_run
echo.
echo   Starting llama-server...
echo.
call :hr
%CMD%
goto :eof

:: ── main ──────────────────────────────────────────────────────

:main
:: prerequisite check
where llama-server >nul 2>&1
if errorlevel 1 (
  echo Error: 'llama-server' not found on PATH.
  echo Download llama.cpp from https://github.com/ggml-org/llama.cpp/releases
  echo and make sure the binary is in your PATH before running this wizard.
  pause
  exit /b 1
)

call :step_model
call :step_backend
call :step_server
call :step_threads
call :step_kvcache
call :step_misc
call :build_cmd
call :show_summary
call :final_actions
endlocal
