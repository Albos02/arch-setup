#!/usr/bin/env bash
if command -v nvidia-smi >/dev/null && nvidia-smi -L >/dev/null 2>&1; then
  if [[ ${1:-} == --details ]]; then
    nvidia-smi
    exit
  fi
  stats=$(nvidia-smi --query-gpu=utilization.gpu,temperature.gpu --format=csv,noheader,nounits -i 0 2>/dev/null) || exit 0
  IFS=, read -r load temp <<< "$stats"
  load=${load// /}
  temp=${temp// /}
  printf '{"text":"%s%% ","tooltip":"NVIDIA GPU: %s%%, %s°C"}\n' "$load" "$load" "$temp"
  exit
fi

for path in /sys/class/drm/card*/gt_cur_freq_mhz; do
  [[ -r $path ]] || continue
  card=${path%/gt_cur_freq_mhz}
  cur=$(<"$path")
  max=$(<"$card/gt_max_freq_mhz")
  if [[ ${1:-} == --details ]]; then
    printf 'Intel GPU: %s MHz / %s MHz\n' "$cur" "$max"
  elif [[ $max =~ ^[0-9]+$ && $max -gt 0 ]]; then
    printf '{"text":"%s%% ","tooltip":"Intel GPU: %s MHz / %s MHz"}\n' "$((cur * 100 / max))" "$cur" "$max"
  fi
  exit
done
[[ ${1:-} == --details ]] && echo 'GPU statistics unavailable' || echo '{"text":"N/A ","tooltip":"GPU statistics unavailable"}'
