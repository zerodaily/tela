#!/usr/bin/env bash
# Upscale a video on the NAS with RelayVSR x2.
# Usage: bash scripts/nas/upscale.sh <input.mp4> [output-name]
set -euo pipefail

TELA_NAS_ROOT="${TELA_NAS_ROOT:-/vol2/1000/zerodaily_home/tela}"
INPUT="${1:-}"

if [[ -z "$INPUT" ]]; then
  echo "Usage: bash scripts/nas/upscale.sh <input.mp4> [output-name]" >&2
  exit 2
fi
if [[ ! -f "$INPUT" ]]; then
  echo "Input not found: $INPUT" >&2
  exit 1
fi
if [[ "$INPUT" != /* ]]; then
  INPUT="$PWD/$INPUT"
fi

for model in \
  "$TELA_NAS_ROOT/models/diffusion_models/relayvsr_x2_lightx2v_int8_convrot.safetensors" \
  "$TELA_NAS_ROOT/models/vae/relayvsr_flash_vae_x2_fp32.safetensors"; do
  if [[ ! -f "$model" ]]; then
    echo "RelayVSR model file not found: $model" >&2
    exit 1
  fi
done

mkdir -p "$TELA_NAS_ROOT/work"
OUTPUT_NAME="${2:-$(basename "$INPUT" .mp4)}"
cp -f "$INPUT" "$TELA_NAS_ROOT/work/_up_in.mp4"

echo "=== RelayVSR x2: $(basename "$INPUT") -> $OUTPUT_NAME ==="
/usr/bin/time -f "WALL %e s" \
  bash "$TELA_NAS_ROOT/tela.sh" render \
    -i /work/_up_in.mp4 \
    --upscaler relayvsr:x2 \
    -o "/out/$OUTPUT_NAME.mp4"
echo "Output: $TELA_NAS_ROOT/out/$OUTPUT_NAME.mp4"
ls -lh "$TELA_NAS_ROOT/out/$OUTPUT_NAME.mp4"
