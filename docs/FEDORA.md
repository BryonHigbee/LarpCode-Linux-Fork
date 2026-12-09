# Native Fedora Linux build

Status: initial source port, awaiting a complete native Fedora build and GUI smoke test.
The build targets x86_64 (baseline CPU support) and aarch64. No Wine is used.

## Prerequisites

On Fedora Workstation, install build tools and Electron system libraries:

```bash
sudo dnf install git curl unzip zip gcc gcc-c++ make python3 rpm-build libxcrypt-compat \
  gtk3 nss alsa-lib mesa-libgbm libdrm libX11 libXcomposite libXdamage libXrandr libXtst libxkbcommon cups-libs
```

Install Bun from https://bun.sh/ according to the official instructions; use
the version specified by the root package.json (currently 1.4.4). Confirm
`bun --version` before starting. Build as a normal user, not root.

## Build and install

```bash
git clone -b fedora-native-port https://github.com/BryonHigbee/LarpCode-Linux-Fork.git
cd LarpCode-Linux-Fork
bash script/build-fedora.sh
cd dist/fedora
sha256sum -c SHA256SUMS
sudo dnf install ./*.rpm
```

Open LarpCode from the desktop application menu. The native executable is
`ai.larpcode` (normally installed under `/opt/LarpCode/`). The package is named
`larpcode`, not `opencode`. The CLI is bundled for the desktop's local backend.
To install the command in your own PATH, from the repository root run:

```bash
bash script/install-fedora-cli.sh
~/.local/bin/larpcode --help
```

To build only the CLI, use `bash script/build-fedora.sh --cli-only`.
To additionally build an AppImage, use `bash script/build-fedora.sh --appimage`;
launch the resulting executable as your normal user. AppImage runtime FUSE
requirements depend on the distribution; the RPM is preferred on Fedora.

## Updates and removal

Linux does not consume the original Windows installer update feed. Rebuild the
fork and reinstall its RPM to update, and rerun the CLI installation script
if applicable. `sudo dnf remove larpcode` removes the RPM; remove
`~/.local/bin/larpcode` separately if you installed the CLI. User data is not
removed by these steps. The CLI and desktop use LarpCode-specific roots under
the desktop app's XDG configuration directory (typically
`~/.config/ai.larpcode.desktop/xdg`), separate from OpenCode.

Connect your own authorized model provider or local model in Settings.
Provider limits still apply. This port does not install optional traffic
rotation or impersonation helpers; automatic network rotation is off by default
on Linux. Do not run the application with elevated privileges or disable the
Electron sandbox or SELinux.

## Validation

The build script runs CLI `--version` and `--help` in a temporary home before
packaging. On Fedora, also verify that the RPM installs alongside OpenCode,
the application opens under GNOME Wayland, the sidecar starts, an authorized
provider can be configured, a local terminal works, and sessions persist across
restart. Run `bun test packages/desktop/electron-builder.config.test.ts` for
packaging configuration checks; unrelated upstream Windows resource tests may
still fail due to files absent from the source fork. No completed Fedora
runtime test or binary release is claimed at this stage.
