#!/bin/sh
# cpu%|ram%|cpu_temp|gpu_util, gpu_temp, vram_used, vram_total
ctemp_file=""
for h in /sys/class/hwmon/hwmon*; do
  case "$(cat $h/name 2>/dev/null)" in
    coretemp|k10temp) ctemp_file="$h/temp1_input"; break;;
  esac
done
pt=0; pi=0
while true; do
  read -r _ u n s i w irq sirq st _ < /proc/stat
  t=$((u+n+s+i+w+irq+sirq+st)); id=$((i+w))
  dt=$((t-pt)); di=$((id-pi))
  if [ "$dt" -gt 0 ]; then cpu=$(( (100*(dt-di))/dt )); else cpu=0; fi
  pt=$t; pi=$id
  ram=$(awk '/MemTotal/{t=$2}/MemAvailable/{a=$2}END{printf "%d",(t-a)*100/t}' /proc/meminfo)
  ct=0; [ -n "$ctemp_file" ] && ct=$(( $(cat "$ctemp_file") / 1000 ))
  gpu=$(nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total --format=csv,noheader,nounits 2>/dev/null | head -1)
  echo "$cpu|$ram|$ct|$gpu"
  sleep 2
done
