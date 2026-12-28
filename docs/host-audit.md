# Desktop and package audit · 2026-12-27

This is a snapshot of the development machine. Recheck package ownership, local overrides and running services on each installation before acting. No package transactions or boot changes were performed.

This is a historical snapshot taken before the Arch migration. See the [roadmap](../plan.md#3-migrate-from-endeavouros-to-arch) for the live configuration and the remaining checks.

## What ran

| Component | Evidence | Decision |
|---|---|---|
| Hyprland and Quickshell | One live instance of each before nested tests. The shell had an nmcli child. | Keep both. Measure nested instances separately. |
| Power | UPower, power-profiles-daemon and nvidia-powerd were running. The fallback battery listener was absent. | Keep the event-driven path. Do not infer savings from deleting a fallback that already exits. |
| Idle and clipboard | One hypridle and one wl-paste process. | Keep. The lock request still uses the Caelestia IPC name. |
| Session services | PipeWire, PipeWire Pulse, WirePlumber, Bluetooth, NetworkManager, GTK and Hyprland portals were present. | Keep until each supported device and portal flow has passed a real session test. |
| Shell monitoring | Nmcli runs a monitor, with short timers around reconnects. Weather has an hourly timer after initialization. The lock weather widget has its own refresh. | Measure on a usable network. The fork skips the unconditional startup request. A widget may still request weather. |
| Quick controls | The packaged recorder checks for a recorder process every second while the controls are loaded. | The fork checks its own recording socket on opening the controls and while recording. No idle recording timer. |
| Page cache | The one-shot shayar-preload user unit was enabled. | Keep it measurable. The service runs during user startup and has no resident worker after completion. |

### Process samples

Three consecutive 300-second windows on the original desktop, sampled every 10 seconds. CPU is the change in process user and system ticks divided by elapsed seconds and the kernel tick rate. Memory is median proportional set size from procfs. The machine was on external power at inspection. Battery status during samples was `Not charging`.

| Process | CPU as % of one core | Median PSS in MiB |
|---|---|---|
| Hyprland | 5.00, 4.58, 4.74 | 122.94, 122.88, 108.03 |
| Quickshell | 5.16, 4.67, 4.96 | 416.05, 445.24, 418.56 |

These are observations while compiling and testing in parallel. They do not isolate shell changes. Unrelated workloads, shared libraries, real devices and display topology affect the numbers. Reproduce with `python shell/tests/sample.py PID [PID ...]`. The sampler exits if a process vanishes or its start time changes.

### Startup I/O

The old preloader issued 823 whole-file advisory calls spanning 591.71 MiB when enumerated on this machine. This includes repeated inodes, all installed Qt 6 libraries, wallpapers and the unstripped Quickshell binary. Of 249 regular QML files reached through the user overlay, 248 were already counted under the system tree. WebEngineCore alone accounted for about 195 MiB.

The revised plan covers 55 unique files and 83.63 MiB. It follows the selected shell, limits Qt to Quickshell's linked modules, skips caches and personal wallpaper directories, and excludes trailing ELF debug sections. `shayar-preload --dry-run` computes the request sizes without issuing prefetch hints. Actual disk reads, cache residency and time to login are separate measurements that require a cold-start comparison.

## EndeavourOS removal order

The local package database reported 1,642 packages, 320 explicit selections, 30 foreign packages and nine orphans. The 22 names below matched installed entries in the EndeavourOS sync database. A repository match alone does not establish where a particular package was built. Development tools appear in the orphan list. Never use that list as a removal queue.

| Group | Packages | Findings |
|---|---|---|
| Review with owner first | welcome, eos-quickstart, eos-apps-info, eos-packagelist, eos-log-tool, reflector-simple | A print-only removal preview listed precisely these six. They are explicitly installed. The Welcome desktop file is in XDG autostart. Confirm which diagnostics and graphical tools the owner uses. The six total about 677 KiB. |
| Retain pending separate review | eos-hwtool, eos-rankmirrors | Check hardware workflows. Mirror ranking has a package hook. |
| Retain while callers exist | bash-app-translate, eos-update, eos-bash-shared, eos-translations, endeavouros-branding | The shared shell library requires the updater, translations and branding. Several utilities require the shared library. |
| Retain for visual compatibility | arc-gtk-theme-eos, eos-qogir-icons | The configured Arc-Dark GTK theme comes from the EOS package. The system cursor index inherits Qogir. The requested Tela and Bibata names were absent from the standard theme directories checked. Do not remove these packages ahead of a visual review. |
| Keep tool availability | yay, downgrade | Neither name appeared in the locally cached core or extra repositories. Confirm replacements or a separate maintenance path. |
| Boot-critical | dracut, eos-dracut | The running installation uses dracut 113_eos-1. Cached extra/dracut was 112-1. The kernel requires an initramfs provider. EOS owns the kernel install and removal hooks. |
| Identity and repository | eos-hooks, endeavouros-keyring, endeavouros-mirrorlist | Identity hooks run on filesystem and lsb-release upgrades. The enabled repository includes the EOS mirror list. Change these last. |

### Boot dependencies to preserve

- The root mount uses Btrfs with subvolume `@`. The EFI partition is mounted at `/boot/efi`. GRUB configuration, the Linux kernel, AMD microcode and normal and fallback initramfs images exist in `/boot`. Confirm the actual firmware boot entry before choosing a migration path.
- `/etc/kernel/install.conf` requests UKI layout. The machine also has systemd-ukify and sbctl. Installed packages alone do not prove that a UKI is active or Secure Boot is enabled.
- Local files outside package ownership include the dracut default and NVIDIA module configuration, kernel-install configuration and `/etc/grub.d/45_eos_windows`. Preserve their behavior and the other OS boot entry. Review signing, storage and resume requirements before changing image generation.
- The pacman HoldPkg list explicitly includes dracut, kernel-install-for-dracut and eos-dracut. The current ALPM hooks run dracut-install after changes to kernels, modules, firmware and storage packages, and dracut-remove before removal. Verify replacement behavior for both events.
- Require a recoverable backup, bootable recovery media, independently bootable fallback and a successful kernel-update rehearsal before retiring boot components. The package inventory and copies of selected configuration files are reference material only.

### Recheck without installing or removing packages

```bash
LC_ALL=C pacman -Sl endeavouros | awk '/installed/{print $2}' | xargs -r pacman -Qi
pacman -Rp --print-format '%n %v' welcome eos-apps-info eos-quickstart eos-log-tool eos-packagelist reflector-simple
pacman -Qo /usr/share/themes/Arc-Dark/index.theme /usr/share/icons/Qogir/index.theme
pacman -Qo /usr/share/libalpm/hooks/{60-dracut-remove,90-dracut-install}.hook
findmnt -no FSTYPE,TARGET /
findmnt -no FSTYPE,TARGET /boot/efi
```

### Nested idle comparison

Three 300-second runs per variant with a 15-second warm-up, one virtual display and a private PipeWire graph. Order was fork, overlay, overlay, fork, fork, overlay. The optimized fork build predates the recorder service change. The host desktop stayed open and compilation overlapped some runs. These observations cannot establish a speedup.

| Variant | Median PSS per run (MiB) | CPU per run (% of one core) |
|---|---|---|
| Staged fork | 403.79, 331.53, 338.20 | 0.093, 0.080, 0.077 |
| Packaged overlay | 348.21, 349.76, 350.78 | 0.093, 0.077, 0.100 |

All six samples completed. An edit to the running wrapper caused a trailing command error after the last sample. Repeat the full comparison on a quiet machine with the final release before using it for a performance decision. Dashboard, media, battery discharge and login latency remain open.

### Startup prefetch

On this checkout, the old preloader requested 823 ranges totaling 591.71 MiB. The new dry run selected 55 files totaling 83.63 MiB. These counts measure the ranges passed to the kernel, which may already have the files cached or ignore the hints. Actual disk reads, RAM savings and login speed were not measured.
