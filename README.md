# CachyOS + Cutefish Full Automation

**Profile: full upstream component set, optional apps enabled, tests enabled, `nproc` build parallelism.**

This repository automates a source build of the current Cutefish desktop on CachyOS. It is based on the upstream Cutefish build guide and its full repository list:

- <https://cutefish.org/docs/building/>
- <https://github.com/cutefishos>
- <https://wiki.cachyos.org/configuration/post_install_setup/>
- <https://wiki.cachyos.org/cachyos_basic/changelogs/gui_installer/>
- <https://aur.chaotic.cx/docs/>

Cutefish upstream develops and tests on Debian 13. CachyOS/Arch is a community porting target and is not the upstream-tested distribution. The scripts use the Arch package equivalents, then perform a pkg-config audit before building.

## What gets built

All 21 repositories named in the current upstream build guide:

1. `cutefish-toolkit`
2. `cutefish-framework`
3. `cutefish-core`
4. `cutefish-compositor`
5. `filemanager`
6. `icons`
7. `wallpapers`
8. `settings`
9. `terminal`
10. `xdg-desktop-portal-cutefish`
11. `cutefish-dm`
12. `qt-plugins`
13. `text-editor`
14. `video-player`
15. `calendar`
16. `calculator`
17. `clock`
18. `disk-utility`
19. `preview`
20. `system-monitor`
21. `cutefish-computer-use` (Rust/Cargo MCP component)

The CMake build order follows the current upstream guide. Each repository is configured with Ninja, built, optionally tested, and installed before the next repository is configured. `BUILD_CUTEFISH_DM`, `BUILD_ALL_APPS`, and `BUILD_COMPUTER_USE` now control cloning/building of their respective optional components. `cutefish-computer-use` is built with Cargo after the CMake components.

## Parallel build policy

The default is **`BUILD_JOBS=$(nproc)`**, capped so it can never exceed the current `nproc` result. Each CMake component is built with:

```bash
cmake --build "build/$repo" --parallel "$BUILD_JOBS"
```

The build is sequential between repositories (upstream dependency order), but fully parallel within each repository. Skia, PDFium, and Rust builds follow their own upstream build commands. The user explicitly chose maximum parallelism; on systems with limited RAM, the kernel may invoke the OOM killer. No conservative one-job fallback is applied.

To use fewer jobs, edit `config/build.conf` to set `BUILD_JOBS="1"` or another positive number. Values greater than `nproc` are capped automatically.

## Script count

There are **18 executable scripts**, below the 20-script limit.

| Script | Purpose |
|---|---|
| `00-audit-host.sh` | CPU, RAM, disk, ABI, GPU/KMS, repository audit |
| `01-backup-system.sh` | Pacman, mirrorlist, locale, package and service backup |
| `02-rate-mirrors.sh` | CachyOS mirror ranking |
| `03-full-system-update.sh` | Full `pacman -Syu` |
| `04-enable-repositories.sh` | Multilib + Chaotic-AUR + optional Chaotic mirror ranking |
| `05-install-toolchain.sh` | Compiler, CMake, Ninja, Git, Rust, Shelly and Paru when available |
| `06-install-runtime-deps.sh` | Network, Bluetooth, PipeWire, portal, filesystem, SDDM runtime |
| `07-install-build-deps.sh` | Required and optional build dependencies, GoogleTest |
| `08-check-build-modules.sh` | Full upstream `pkg-config` module/version audit |
| `09-clone-upstream.sh` | Clone workspace + all 21 official repositories |
| `10-fetch-vendor-sources.sh` | Fetch upstream-pinned Skia and PDFium |
| `11-build-ghostty-vt.sh` | Verify Zig and libghostty-vt signatures, build terminal dependency |
| `12-build-all-components.sh` | Build, test and install every CMake component + Cargo component |
| `13-configure-services.sh` | NetworkManager, Bluetooth, SDDM or Cutefish DM |
| `14-verify-install.sh` | Verify Wayland session and manifests |
| `15-update-all-sources.sh` | Fast-forward all upstream repositories, refresh Skia/PDFium |
| `16-uninstall-cutefish.sh` | Remove only files tracked by install manifests + custom Ghostty files |
| `17-report.sh` | Installed package, session and build report |

## Recommended sequence after CachyOS No Desktop install

Open terminal/TTY, install Git if not already present, then clone this automation repository:

```bash
sudo pacman -Syu --needed git

git clone https://github.com/almondnutting-svg/cachyos-cutefish-automation-v2.git
cd cachyos-cutefish-automation-v2
chmod +x scripts/*.sh
```

Run each script one at a time, inspect its output/log, and proceed only after success:

```bash
./scripts/00-audit-host.sh
./scripts/01-backup-system.sh
./scripts/02-rate-mirrors.sh
./scripts/03-full-system-update.sh
# Reboot here if kernel/systemd/glibc/Mesa/driver packages were upgraded.
./scripts/04-enable-repositories.sh
./scripts/05-install-toolchain.sh
./scripts/06-install-runtime-deps.sh
./scripts/07-install-build-deps.sh
./scripts/08-check-build-modules.sh
./scripts/09-clone-upstream.sh
./scripts/10-fetch-vendor-sources.sh
./scripts/11-build-ghostty-vt.sh
./scripts/12-build-all-components.sh
./scripts/13-configure-services.sh
./scripts/14-verify-install.sh
./scripts/17-report.sh
```

Do not batch the commands into one terminal paste. A failure should be inspected and fixed at its stage before moving forward.

## Repository and AUR choices

`config/build.conf` enables Multilib and Chaotic-AUR by default. Chaotic-AUR is a third-party repository, not an official CachyOS/Arch repository. Its current website has carried a notice that package pushes to AUR were paused; check its live status before depending on it. The Cutefish source build does not require Chaotic-AUR or AUR packages: all listed build/runtime dependencies should be resolved from enabled binary repositories. Shelly is installed as CachyOS's recommended package manager; Paru is installed as well only if `pacman -Si paru` resolves it.

## Display manager

With the default `BUILD_CUTEFISH_DM="1"`, the profile compiles and installs `cutefish-dm` **and** installs SDDM. The default `DISPLAY_MANAGER="sddm"` keeps SDDM active, then you choose **Cutefish (Wayland)** from the SDDM session selector. To switch to the Cutefish login screen, edit `config/build.conf` to `DISPLAY_MANAGER="cutefish-dm"` and rerun `13-configure-services.sh`. Do not enable both display managers simultaneously.

## Logs and backups

- Every script creates a timestamped log under `logs/`.
- The pacman/locale backup is stored in `backups/<timestamp>/`.
- CMake generates `build/<component>/install_manifest.txt` files inside `~/cutefish` for manifest-based removal.

## Updating the desktop

After an upstream change:

```bash
./scripts/15-update-all-sources.sh
./scripts/08-check-build-modules.sh
./scripts/12-build-all-components.sh
./scripts/14-verify-install.sh
```

libghostty-vt is not rebuilt automatically. Upstream says to rebuild it only when the Terminal README requests a newer version.

## Important implementation notes

- All installed Cutefish CMake components use `/usr` as install prefix; upstream states other prefixes do not work because the compositor/session starts trusted programs by `/usr/bin` paths.
- Zig `0.17.1` and libghostty-vt `1.0.1` downloads are checked with the upstream-published Minisign public keys.
- The Debian-specific Cargo offline config is temporarily moved while compiling `cutefish-computer-use` on CachyOS, then restored even if the build exits with an error.
- The build script sets `BUILD_TESTING=ON` and installs `gtest`, beyond the upstream guide's normal `OFF` default. Ninja is explicitly selected as the CMake generator.
- The module checker is deliberately strict. If a module is missing, use `sudo pacman -Fy` and `pacman -F <module>.pc` to find the Arch package that owns it before starting the expensive build.
- NetworkManager and Bluetooth are enabled by the service script. PipeWire/WirePlumber user services are socket/user-session managed by the installed packages.
- The scripts do not automatically reboot, select a Wayland session, or launch a GUI service in the current TTY.

## Uninstall

Run `16-uninstall-cutefish.sh`. It removes the paths recorded in CMake install manifests plus the custom Ghostty library/pkg-config entries and computer-use binary. Runtime dependencies, repository setup, service packages, and source checkouts are retained intentionally.
