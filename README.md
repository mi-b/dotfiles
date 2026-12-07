# dotfiles

Personal dotfiles for Linux and Windows machines, managed with
[chezmoi](https://chezmoi.io).
Packages are declared via [Nix](https://nixos.org/) and
[Home Manager](https://nix-community.github.io/home-manager/) (Linux only).
GUI applications use [Nix](https://nixos.org/) or [Flatpak](https://flatpak.org/).

## What it does

| Layer                              | Managed by                   | Scope                                                      |
| ---------------------------------- | ---------------------------- | ---------------------------------------------------------- |
| CLI tools, LSPs, formatters, fonts | Nix / Home Manager           | `~/.config/home-manager/`                                  |
| GUI applications                   | Nix / Home Manager + Flatpak | Firefox, VLC (Nix)                                         |
| Electron apps (Signal)             | Nix / Home Manager (wrapped) | Launched with `--no-sandbox` — see [caveats](#nix-caveats) |
| Containers (Podman)                | Nix + system `uidmap`        | Rootless containers via `containers.conf`                  |
| Window manager & system services   | apt + Nix / Home Manager     | Binaries from apt (PPA/repos), config from Home Manager    |
| Dotfile templates & config         | chezmoi                      | Shell, editor, terminal, WM configs                        |

## Bootstrap a new machine

```console
# 1. Install chezmoi
sh -c "$(curl -fsLS https://get.chezmoi.io/lb)"

# 2. Initialise (SSH for private repo)
chezmoi init git@github.com:mi-b/dotfiles.git

# 3. Review and apply
chezmoi diff
chezmoi apply
```

`chezmoi apply` will:

1. Install Nix and Flatpak (if missing)
2. Apply Home Manager configuration (all CLI tools, LSPs, fonts)
3. Install Nix-managed GUI apps and any declared Flatpaks
4. Deploy dotfiles and configs

Some steps require `sudo`. That is deliberate, not a bug.

## Machine types

| Machine         | Gets                                                                                                                |
| --------------- | ------------------------------------------------------------------------------------------------------------------- |
| Linux (desktop) | Full Nix + Home Manager + Flatpak + WM                                                                              |
| Windows         | Dotfiles (bash, git, Neovim, starship, lazygit, yazi, OpenCode, Codex, Claude Code) and mise tools; no Home Manager |

## Initial prompt

Chezmoi asks once for the **host** profile (`abakus`, `chuebel` or
`HTKZNB343`, defaulting to the hostname) and derives the rest:

| Host        | wm            | workspace |
| ----------- | ------------- | --------- |
| `abakus`    | `hyprland`    | `private` |
| `chuebel`   | `i3`          | `work`    |
| `HTKZNB343` | n/a (Windows) | `work`    |

`wm` selects the WM packages and configs; `workspace` selects the git
identity and work-only aliases. The answer is stored in
`~/.config/chezmoi/chezmoi.yaml`.

## Updating packages

```console
cd ~/.local/share/chezmoi/dot_config/home-manager
nix flake update
home-manager switch --flake .
git add flake.lock && git commit -m "chore: update flake.lock"
```

Or simply edit the Nix files and run `chezmoi apply` — the `run_onchange`
script detects changes and re-applies.

## Windows tools (mise)

On Windows, [mise](https://mise.jdx.dev/) provides the CLI tools, formatters
and linters that Home Manager provides on Linux. The tool list lives in
`dot_config/mise/config.toml`; all versions track `latest`.
`chezmoi apply` only installs missing tools, so upgrade them with:

```console
just upgrade-tools
```

Prerequisites: Git for Windows (bash) and mise (`winget install jdx.mise`).
Add `%LOCALAPPDATA%\mise\shims` to the user `PATH` so non-bash programs
(Explorer, `.bat` files) find the tools as well; interactive bash uses
`mise activate`.

`chezmoi apply` runs `run_onchange_install-mise-tools.sh` through bash
whenever the config changes. To upgrade the installed tools:

```console
mise upgrade
```

## AI coding agents

General coding preferences are kept once in `.chezmoitemplates/agent-instructions.md`
and rendered to the global instruction paths used by Codex, Claude Code and
OpenCode. Tool-specific settings remain in each tool's configuration directory.
Claude Code's global instructions are installed at `~/.claude/CLAUDE.md`.
Home Manager (Linux) and mise (Windows) install all three CLIs; sign in to each
tool separately.

General reusable skills use the Agent Skills `SKILL.md` format. Skills specific
to Helbling are maintained in a separate GitLab repository and should not be
copied into this public dotfiles repository. See
[`docs/AGENT-SETUP.md`](docs/AGENT-SETUP.md) for the skill catalogue and update
workflow.

Check formatting with `just fmt-check` and lint Markdown with `just lint-md`.

## Per-project development environments

See [`docs/NIX.md`](docs/NIX.md) for details on using Nix flakes + direnv
for pinned per-project dependencies.

## Nix caveats

### SUID binaries

The Nix store cannot hold SUID binaries (mode `4755`, owned by root).
This affects two categories:

- **Electron apps** (Signal, etc.) — Chromium's SUID sandbox helper
  (`chrome-sandbox`) won't work from `/nix/store/`.
  Signal is wrapped with `--no-sandbox` via `symlinkJoin`/`makeWrapper`,
  which disables Chromium's OS-level process sandbox.
  Signal's own encryption is unaffected.
- **Rootless containers** (Podman) — `newuidmap`/`newgidmap` require SUID
  to map subordinate UIDs.
  These come from the system `uidmap` package (installed via apt in
  `run_once_install-desktop-runtime.sh`).
  A `containers.conf` managed by Home Manager points Podman's
  `helper_binaries_dir` at both the Nix store (for `netavark`, `conmon`,
  etc.) and `/usr/bin` (for the SUID helpers).

### GPU acceleration

GPU-accelerated Nix apps use [nixGL](https://github.com/nix-community/nixGL)
to access the host system's GL/Vulkan drivers.
nixGL wraps individual apps rather than replacing system-wide driver paths,
so it is safe on **multi-user machines** — other users' GPU access is
unaffected.

To wrap a Nix package for GPU access in a Home Manager module:

```nix
config.lib.nixGL.wrap pkgs.kitty
```

Home Manager's `targets.genericLinux.nixGL` is configured with
`defaultWrapper = "nvidia"` for the discrete GPU.

> [!WARNING]
> The alternative approach, `targets.genericLinux.gpu`, installs GPU
> libraries system-wide via `/run/opengl-driver`.
> This **breaks other users'** GPU access on shared machines and can crash
> the lock screen due to glibc version mismatches.
> The driver version and hash are kept commented out in `base.nix` for
> reference.

Nix CLI tools (e.g. `ffmpeg` with NVENC) can use the GPU for compute and
encoding without nixGL wrapping.
See [`docs/NIX.md`](docs/NIX.md) for the full write-up.

## Duplicated configs (Linux + Windows)

The following chezmoi-managed configs are also declared in Home Manager for
Linux. They remain in chezmoi solely for Windows. Once Windows is split into
its own branch or repo, these can be deleted from chezmoi:

- `dot_config/yazi/` — `programs.yazi` in Home Manager
- `dot_config/lazygit/config.yml` — `programs.lazygit` in Home Manager
- `dot_config/git/config.tmpl` — `programs.git` in Home Manager

## xrdp (i3 only)

xrdp and xorgxrdp must already be installed and configured on the host.

Home Manager generates `~/.xsession`, which tells xrdp to start i3 instead of GNOME.
Do not overwrite it directly: it is a symlink into the current Home Manager generation.

New i3 sessions apply the Swiss German keyboard layout and remap Caps Lock to Control during startup.
Reconnecting to an existing xrdp session does not restart i3, so `/etc/xrdp/reconnectwm.sh` reapplies the mapping after xrdp loads the client keymap.

After applying, disconnect the RDP client without logging out and reconnect.
Verify the active mapping with:

```console
$ setxkbmap -query
layout:     ch
variant:    de
options:    ctrl:nocaps
```

> [!NOTE]
> Hyprland does not work over xrdp — it requires native Wayland.

## Licence

Unlicensed. Steal what you like.
