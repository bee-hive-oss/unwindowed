#!/bin/bash
# Levo fan curve: sets both fans from CPU temp. Hands control back to firmware on exit.
set -u
find_hwmon() { for h in /sys/class/hwmon/hwmon*; do [ "$(cat "$h/name")" = "$1" ] && { echo "$h"; return 0; }; done; return 1; }
FAN=$(find_hwmon lenovo_wmi_other) || { echo "fan hwmon not found" >&2; exit 1; }
CPU=$(find_hwmon k10temp) || { echo "k10temp not found" >&2; exit 1; }
set_fans() { local rc=0; echo "$1" > "$FAN/fan1_target" || rc=1; echo "$1" > "$FAN/fan2_target" || rc=1; return $rc; }
# Only a stop exits with 0. An error keeps its status, so systemd restarts the service.
trap 'set_fans 0' EXIT
trap 'exit 0' TERM INT
last=-1
while true; do
  t=$(( $(cat "$CPU/temp1_input") / 1000 ))
  if   [ "$t" -ge 75 ]; then s=5400
  elif [ "$t" -ge 65 ]; then s=4500
  elif [ "$t" -ge 50 ]; then s=3600
  else s=2400; fi
  # step down only after dropping 3C below a threshold, to avoid flapping
  if [ "$s" -lt "$last" ]; then
    case $last in 5400) [ "$t" -ge 72 ] && s=$last;; 4500) [ "$t" -ge 62 ] && s=$last;; 3600) [ "$t" -ge 47 ] && s=$last;; esac
  fi
  if [ "$s" -ne "$last" ] && set_fans "$s"; then echo "CPU ${t}C -> fans ${s} rpm"; last=$s; fi
  sleep 3
done
