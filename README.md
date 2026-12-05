# Gunnar's dotfiles

This repository is a [chezmoi](https://www.chezmoi.io/) source directory shared between macOS and Linux. Chezmoi detects the OS and Linux distribution; the machine role (`personal` or `work`), Git identity, and feature flags are local machine data.

## Bootstrap

Install chezmoi using the operating system's package manager, then initialize and apply this source:

```sh
chezmoi init <repo-url>
chezmoi apply
```

On first use, `.chezmoi.toml.tmpl` prompts for role, Git email, SSH signing key, Apple T2 hardware, and whether the machine is headless. Leave the signing key blank to disable signing. Set `features.headless = true` for a machine without a desktop session, such as a Coder workspace. Existing configs without this setting are treated as desktop configs. To change it, edit `[data.features]` in `~/.config/chezmoi/chezmoi.toml`, then run `chezmoi apply`.

Package hooks run after chezmoi deploys its files. macOS uses `brew bundle`; Arch and CachyOS use `pacman` plus Shelly for AUR packages. Ubuntu uses apt for CLI packages and checksum-pinned upstream releases for Neovim and `jj`. Headless machines omit desktop packages, desktop configuration, and desktop service activation.

macOS and Arch/CachyOS install Node through `fnm` and install the pinned, GPG-verified Helm Diff plugin. The work `agent-browser` installer uses the `fnm`-managed npm. Ubuntu does not provision Node, `agent-browser`, Chrome DevTools MCP, or Helm Diff. On Linux the user-tools hook installs Oh My Pi (`omp`), GrepAI, Herdr, and Crit; macOS installs them through Homebrew. OMP config is deployed from `dot_omp`.

On macOS desktop profiles, Homebrew installs Obsidian for both roles and Coder Desktop for work. The Coder CLI is work-only. On Apple silicon desktops, Homebrew installs Herdr Desktop and Hammerspoon binds Option+Return to it; Intel Macs keep Ghostty on that shortcut. OmniWM reads the managed `settings.luau` and `shell/shell.luau` files.

Herdr's `main-jj` layout offers **New jj workspace** and **Open jj workspace** in the New Tab menu when the current folder belongs to a jj repo. Elsewhere, the menu keeps the Git worktree entries. A new jj workspace starts from the same base by default, or you can choose the current change or a local or remote bookmark from the searchable picker.

On desktop Linux personal machines, the user-tool hook installs Proton Pass CLI into `~/.local/bin`. After applying, authenticate once and enable its user service:

```sh
pass-cli login
systemctl --user enable --now proton-pass-ssh-agent.service
```

Fish exports `SSH_AUTH_SOCK="$HOME/.ssh/proton-pass-agent.sock"`; the systemd service creates that socket. On personal Macs, the LaunchAgent starts process-compose with the same socket path. Work Macs use the 1Password SSH agent and do not install process-compose.

### Ubuntu work workspace

Install chezmoi first. Initialize from this repo, choose `work` and `headless`, leave T2 off, and leave the signing key blank unless an SSH signer is already available. Preview with `chezmoi apply --dry-run --verbose`, then run `chezmoi apply`. The Ubuntu package hook uses `sudo -n` for missing apt packages and puts Neovim and `jj` in `~/.local/bin`. Fish adds that directory to PATH; non-interactive launchers can use `~/.local/bin/nvim` explicitly.

On headless machines public GitHub URLs stay on HTTPS. Outside Coder, work organization URLs still use the work SSH rewrites. On Coder, preserve the workspace's Git routing so provider authentication can handle HTTPS. If a command needs your Mac's SSH agent, connect with `coder ssh -A <workspace>`; no private key or local agent socket path is copied into the workspace. Headless work machines do not auto-enroll in the private OMP marketplace. If needed, run `~/.local/bin/omp plugin marketplace add fastly/agent-skills-internal` from an authenticated session.

The host dotfiles don't install project-specific language servers or build dependencies into containers. For H2O, install the language servers in the same environment that provides the compiler, generated headers, and compilation database.

### Coder dotfiles bootstrap

From inside an Ubuntu Coder workspace, run:

```sh
DOTFILES_EMAIL='you@example.com' coder dotfiles --yes https://github.com/gunnarsundberg/dotfiles.git
```

Coder clones the repo and runs `install.sh`. The hook installs a checksum-pinned chezmoi if necessary, initializes the `work`/headless profile with signing disabled, and applies it from Coder's checkout. Set `DOTFILES_DRY_RUN=1` on the first invocation to initialize chezmoi and preview the apply without deploying files or running provisioning hooks. Rerun without the dry-run flag to apply; subsequent runs preserve the initialized identity and don't require `DOTFILES_EMAIL`. An existing chezmoi config that points at another checkout or selects another profile is not overwritten.

If the workspace template supports a dotfiles startup hook, supply the public repo URL and make `DOTFILES_EMAIL` available to the first run. Otherwise, rerun the command manually to pull and apply updates. This setup does not require the Mac's SSH agent or clone any private project repos.

### Personal Tailscale setup

Tailscale is included in the macOS and Arch/CachyOS personal package profiles. On CachyOS, after applying, enable and start the system daemon once:

```sh
sudo systemctl enable --now tailscaled
```

Sign in to your tailnet once with Tailscale. The system service starts at boot and runs without a user session.

On macOS, launch Tailscale after installation, complete its onboarding, approve the VPN/system extension if prompted, and sign in. Enable Tailscale in **System Settings → General → Login Items** so it starts when you log in. The macOS app runs in the logged-in user session; it does not provide a system daemon for pre-login access.

Verify connectivity with `tailscale status`. On CachyOS, `systemctl is-enabled tailscaled` and `systemctl is-active tailscaled` verify boot enablement and current service state.

## T2 Linux setup

When `features.t2` is enabled on Arch/CachyOS, the pacman manifest installs `tiny-dfr` and `t2fanrd`; use a repository that provides these T2 packages (CachyOS does). The `tiny-dfr` package starts its system service from udev when the Touch Bar devices appear, so no Niri startup entry or manual service enablement is needed.

After applying on a T2 Linux machine, enable the fan controller once:

```sh
sudo systemctl enable --now t2fanrd.service
```

`t2fanrd` reads its optional fan curve from `/etc/t2fand.conf`. Chezmoi does not manage this root-owned system configuration. This CachyOS installation also has local suspend/resume units for `t2fanrd` and `tiny-dfr`; their behavior is not managed by chezmoi and should be validated on each kernel/device before copying them elsewhere.

## Updating

```sh
chezmoi update   # pull source changes and apply them
chezmoi diff     # review pending changes
chezmoi apply
```

Edit tracked configuration in the source directory (`chezmoi cd`). Use `chezmoi edit <target>` to edit the source for a managed target, and `chezmoi apply` to deploy it.

## Work environment variables

The Fish config preserves the personal Proton Pass SSH socket and selects the 1Password agent socket on work macOS machines. Work-role Fish sessions also source `~/.config/local/env.fish` when it exists. Keep work-only values such as the internal Dagger runner endpoint in that local file, not in this repository; it is outside the chezmoi source and is not tracked or managed by chezmoi.

Restrict the local env directory to mode `0700` and the file to `0600`. The file is plaintext on disk, and Fish exports its values to child processes; this does not configure GUI applications or services started outside Fish.

## CLI editor defaults

Fish exports `EDITOR`, `VISUAL`, and Git's higher-precedence `GIT_EDITOR` as `nvim`. CLI tools launched from Fish inherit these defaults; GUI applications and processes started outside Fish do not.

## Project environments

Direnv is listed as a shared package, and Fish enables its hook in interactive sessions when `direnv` is installed. Keep project services, dependencies, tests, and CI/local task definitions in Dagger; use direnv for host-side project environment variables and tool paths.

Commit `.envrc` only for non-secret setup. For machine-local values, add `.env.local` to that project’s `.gitignore` and load it from `.envrc` with `dotenv_if_exists .env.local`. Review `.envrc` before running `direnv allow`. In CI, provide required values from the CI environment or secret store and pass them explicitly to Dagger rather than relying on a developer’s `.envrc`.

## Structure

Git and Jujutsu use the same name from `.chezmoidata/identity.toml` and the same machine-local `email` from chezmoi.

```text
.chezmoi.toml.tmpl              # local role, Git identity, hardware prompts
.chezmoiignore.tmpl             # OS/role-specific deployment exclusions
.chezmoidata/packages.yaml      # shared, OS-specific, and role-specific packages
.chezmoiscripts/                # package and user-tool lifecycle hooks
dot_config/
  git/config.tmpl               # shared Git settings, role/OS overlays
  private_fish/                 # deploys to ~/.config/fish
  private_jj/                   # deploys to ~/.config/jj
  homebrew/Brewfile.tmpl         # Darwin package manifest
  pacman/packages.txt.tmpl      # Arch repository package manifest
  niri/                          # Linux desktop; T2-only settings are gated
  noctalia/                      # Linux desktop; T2 backlight setting is gated
  systemd/user/                  # personal Linux Proton Pass agent service
  nvim/                          # Neovim configuration
  noctalia/                      # Linux desktop; Catppuccin Mocha shell palette
  ghostty/config.tmpl           # Noctalia theme on Linux; Catppuccin Mocha on macOS
dot_omp/private_agent/         # private OMP configuration, MCP servers, and native skills
private_Library/LaunchAgents/    # macOS-only LaunchAgents
```

Niri and Noctalia are Linux desktop configuration. Homebrew files are Darwin-only, LaunchAgents are Darwin desktop-only, and the pacman manifest is Arch/CachyOS-only. T2-specific controls and Linux packages use `features.t2` independently of the desktop profile. Tailscale is a personal-role package; on CachyOS, enable its system service as documented above.

On personal Linux desktops, the user-tools hook installs Vicinae under `~/.local` and enables its systemd user service for `graphical-session.target`. Niri binds `Mod+Space` to Vicinae, while Noctalia's built-in launcher remains on `Mod+CTRL+Return`. The service PATH includes fnm's default Node runtime.

Mosh is included in personal Linux and macOS package lists. On `mbp-cachy`, Tailscale SSH handles its SSH bootstrap, and UFW permits TCP 22 plus UDP 60000–61000 only on `tailscale0`; the OpenSSH daemon remains disabled. Headscale's SSH policy allows the `gunnar` user from `gunnar@` devices to this tagged host, without changing the tailnet's allow-all node traffic.
On GrapheneOS, install Mosh in Termux with `pkg install mosh`, connect Tailscale to the same Headscale tailnet, then run `mosh gunnar@mbp-cachy`.


## Package lists

`.chezmoidata/packages.yaml` separates packages with the same package-manager name on both systems (`common`) from manager-specific lists (`darwin.formula`, `darwin.cask`, and `linux.pacman`). Role-specific packages live under each OS's `roles` mapping; Linux roles may also include AUR packages installed by Shelly. `linux.t2.pacman` holds T2-hardware packages controlled by `features.t2`. Keep a package in `common` only when the same package name and install intent apply to both systems; put naming or manager differences in the corresponding OS list.

Darwin packages are rendered into `~/.config/homebrew/Brewfile`; Linux Arch repository packages are rendered into `~/.config/pacman/packages.txt`. The Linux hook does not install or configure system services, drivers, kernels, or `/etc` files. System services and hardware configuration remain explicit privileged setup steps. GrepAI is installed from its official release installer into `~/.local/bin` on Linux.

The personal Linux profile installs `jellyfin-tui` from the AUR using Shelly. This requires an AUR-enabled pacman host; Shelly interactively presents PKGBUILD review warnings before installation.
