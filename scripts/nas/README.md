# NAS RelayVSR workflow

This wrapper runs Tela's RelayVSR x2 video upscaler on the NAS. The upscaler is
fixed to RelayVSR; this workflow does not configure or download SeedVR2.

## Requirements

The NAS Tela directory must contain:

- `tela.sh`
- `models/diffusion_models/relayvsr_x2_lightx2v_int8_convrot.safetensors`
- `models/vae/relayvsr_flash_vae_x2_fp32.safetensors`

The default directory is `/vol2/1000/zerodaily_home/tela`. Set
`TELA_NAS_ROOT` to override it.

## Run

```bash
bash scripts/nas/upscale.sh /path/to/input.mp4 [output-name]
```

The output is written to `$TELA_NAS_ROOT/out/<output-name>.mp4`. If no output
name is given, Tela uses the input filename stem.
