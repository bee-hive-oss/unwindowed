# Lenovo Legion 5 fans (15AHP10 / 83M0)

**First real solution entry.** Verified on the reference laptop (Lenovo Legion 5 15AHP10, Ubuntu 26.04.1, kernel 7.0) on 2026-11-09.

## Problem

On this Legion under Linux, the stock firmware curve holds **both fans around 1800 rpm** (max 5400) until the machine is hot, even in Performance mode. Writing the old IdeaPad `fan_mode` sysfs value does **nothing useful** (it reverts to 0).

What works: writing `fan1_target` / `fan2_target` on the `lenovo_wmi_other` hwmon device.

## Curve used here

| CPU temp | Fan target |
|----------|------------|
| under 50°C | 2400 rpm |
| 50°C+ | 3600 rpm |
| 65°C+ | 4500 rpm |
| 75°C+ | 5400 rpm |

Step-down uses ~3°C hysteresis so the fans do not flap. On service stop/exit the script writes `0` to both targets so firmware control returns.

## Requirements

- Lenovo Legion with `lenovo_wmi_other` hwmon (confirmed on 15AHP10 / 83M0)
- `k10temp` for CPU temperature
- Root privileges to install the systemd unit and write hwmon targets
- Tested on Ubuntu 26.04.1 (kernel 7.0); other distros untested

## Install

```bash
sudo cp legion-fan-curve.sh /usr/local/bin/legion-fan-curve.sh
sudo chmod 755 /usr/local/bin/legion-fan-curve.sh
sudo cp legion-fan-curve.service /etc/systemd/system/legion-fan-curve.service
sudo systemctl daemon-reload
sudo systemctl enable --now legion-fan-curve.service
sudo systemctl status legion-fan-curve.service
```

You should see log lines like `CPU 41C -> fans 2400 rpm`.

## Uninstall

```bash
sudo systemctl disable --now legion-fan-curve.service
sudo rm -f /etc/systemd/system/legion-fan-curve.service
sudo rm -f /usr/local/bin/legion-fan-curve.sh
sudo systemctl daemon-reload
```

Stopping the service restores firmware fan control (targets reset to 0).

## Risks

- **Hardware-specific.** Do not assume this is safe on other Lenovo models without checking that `lenovo_wmi_other` exposes `fan*_target` the same way.
- **Overrides firmware.** A bad curve can run fans harder than needed (noise/wear) or too soft (thermal throttling). Watch temps after install.
- **Needs root** for install and for writing hwmon.
- **Not a Lenovo-supported fix.** If something goes wrong, uninstall and reboot before blaming the OEM.
- **Hybrid GPU laptops** still need their own graphics/power setup; this only touches fans.

## Files

- `legion-fan-curve.sh`: main loop
- `legion-fan-curve.service`: systemd unit (`ExecStart=/usr/local/bin/legion-fan-curve.sh`)

## Sources

- Verified on the reference laptop, 2026-11-09
- Live service `legion-fan-curve.service` active on the donor machine when packaged
