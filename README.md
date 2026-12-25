# Arch desktop setup on another computer

This is an allowlisted copy of the `albos02` Arch/Hyprland desktop. It installs apps and **links** user settings into the home directory so edits in either machine's live config paths are edits in its local copy of this repository. It never copies documents, browser profiles, credentials, SSH keys, network passwords, disks, or boot files.

## 1. Install Arch on the other computer

Follow [INSTALL-ARCH.md](INSTALL-ARCH.md) first. The desktop's destination is **359 GiB of unallocated space on `/dev/nvme0n1` (588–948 GiB)**. Create a new root partition there and mount the existing `/dev/nvme0n1p9` EFI partition without formatting it. Existing Linux, Windows, recovery, and data partitions stay intact. The new root partition's name must be checked before formatting it. The RTX 3060 Ti is supported by the `--nvidia` driver option.

## 2. Get the repository onto Arch

Log in as `albos02`. Transfer the *entire folder* to `/home/albos02/arch-setup` using a USB drive, `rsync`, or a Git remote. On a newly installed Arch system:

```sh
sudo pacman -Syu --needed git
git clone https://github.com/Albos02/arch-setup.git "$HOME/arch-setup"
cd "$HOME/arch-setup"
bash setup.sh --nvidia
```

If you copied the folder by USB instead, run `bash setup.sh --nvidia` inside the copied folder. The script invokes `sudo` for system packages/services; **run it as `albos02`, without `sudo`**. `--nvidia` installs `nvidia-open`, `nvidia-utils`, and `intel-ucode` for a Turing-or-newer NVIDIA desktop with the stock Arch `linux` kernel. If your NVIDIA card is older, check the NVIDIA section of the install guide first and omit `--nvidia` until you have selected a compatible driver.

The first run upgrades the system, then asks about each [package category](#package-categories) before installing it. Core and Office are selected by default; other apps are skipped unless you answer `y`. AUR packages are built locally and can ask questions. It also enables NetworkManager, Bluetooth, SSH, and password login when core is installed. Dark mode is enabled by default through GTK settings and Hyprland's dark GTK/Qt environment (you can still toggle it in quick settings). **Reboot after installing the NVIDIA driver.** On boot, the login screen authenticates you and launches Hyprland automatically. `--configs-only` skips package prompts/downloads; `--packages-only` skips links. Running the full command later is fine.

The installer backs up each existing conflicting user config to `~/.local/share/arch-setup/backups/run-.../` **once** before linking it. Subsequent runs see the existing links and leave them in place. Only [managed-files.txt](managed-files.txt) paths are linked: other files in your `.config` directories are untouched. The system login configuration is handled separately (see below). For Waybar, both `~/.config/waybar/config` and `config.jsonc` point to the same tracked config. The desktop Waybar keeps the same style but hides brightness if no backlight exists; the battery module only displays on systems with a battery, and the GPU helper detects Intel or NVIDIA.

### Package categories

Installation is split into sub-scripts in `scripts/`. Each asks at the start whether to install that category; Enter accepts the default shown (`[Y/n]` for core and Office, `[y/N]` for the rest). With no terminal attached, the shown default is used.

| Category | Script | Contents | Default |
| --- | --- | --- | --- |
| Core | `scripts/install-core.sh` | Desktop session, Chromium for standalone web apps, fonts, audio, networking, Syncthing, Flatpak support, yay, feh, nano, fzf, tree, systemd services | yes |
| Browsers | `scripts/install-browsers.sh` | Firefox, Brave | no |
| Development | `scripts/install-development.sh` | Editors, runtimes, Android tools, Ollama | no |
| Office | `scripts/install-office.sh` | LibreOffice, AsciiDoc, omawrite, omacalc | yes |
| Graphics | `scripts/install-graphics.sh` | Blender, Inkscape, Bambu Studio | no |
| Media | `scripts/install-media.sh` | VLC, cliamp, OBS Studio | no |
| Games | `scripts/install-games.sh` | Heroic Games Launcher, Steam, Minecraft Launcher (Java Edition) via Flathub | no |
| Utilities | `scripts/install-utilities.sh` | Shell tools, file sharing, printing, VPN, hardware helpers | no |
| Network / Hacking | `scripts/install-network-hacking.sh` | Nmap, Wireshark, tcpdump, DNS/route tools, Aircrack-ng, Hashcat, John, Hydra, sqlmap | no |

`setup.sh` prompts for core first, then the other categories in the order above, so AUR builds have git/base-devel and Flatpak is available when needed. Core installs yay as the AUR helper. Each script reads its own `packages/<category>.txt`. Add an app with one line: `pacman <pkg>`, `aur <pkg>`, `omarchy <pkg>`, or `flatpak <app-id>`. The Omarchy stable repository is configured only when a selected category needs it; Office uses it for omacalc. It uses Omarchy's published `Optional TrustAll` repository setting, so only enable it if you trust packages from Omarchy. The AUR helper and Flathub remote are also set up only when needed. Feh is the default opener for common image formats, and nano is the default terminal editor. Scripts can also be run directly (for example `bash scripts/install-media.sh`), in which case they do their own system upgrade first.

### Desktop extras

- Core installs `greetd` with `tuigreet` and enables it for the **next boot**, not immediately. Type `albos02` and your password on the first login; subsequent boots remember the username, so you can enter just the password. This is a login screen, not `swaylock`: no desktop session is started before authentication. The greeter launches `start-hyprland` after a successful login and returns when you log out. Its tracked configuration is `system/greetd/config.toml`; the installer backs up a differing `/etc/greetd/config.toml` before replacing it. If another display manager is configured, the script leaves it in place and prints a warning instead. `--configs-only` configures login if the core packages are already installed. For recovery, switch to another console with Ctrl+Alt+F2 and log in there. The greeter uses the system console keymap, which can differ from the Hyprland `ch(fr)` layout; set the console keymap separately if necessary.
- Core installs OpenSSH and enables `sshd.service` immediately and on every boot. Once NetworkManager connects, you can reach the machine without anyone logging in locally: `ssh albos02@<hostname-or-ip>`. SSH still requires the account's password or an authorized key; no passwordless access is configured. The machine must be powered on and connected to the network, and any firewall/router must allow the connection. This does not unlock a disk encrypted before boot.
- Syncthing is part of core. `setup.sh` enables its `syncthing.service` user unit, creating the autostart symlink in `~/.config/systemd/user/default.target.wants/` and starting it in the current session.
- On every Hyprland start, `~/.local/bin/random-wallpaper` picks an image from `~/Wallpapers` (the provided images are linked by `managed-files.txt`). **Nothing OS - Light** and **Nothing OS - Dark** randomly choose from their matching sets: `wallpaper-light-007` through `wallpaper-light-012`, then `wallpaper-dark-013` through `wallpaper-dark-018`. The static `hyprpaper.conf` remains as a fallback. To change the active wallpaper immediately, open `Super+Alt+Space` → **Wallpaper** and choose an image from `~/Wallpapers`.
- `Super+Alt+Space` → **Themes** switches between **Default**, **Nothing OS - Light** (the light porcelain palette), **Nothing OS - Dark** (the dark charcoal palette), **Nothing extra 1** (black pill-style Waybar with orange accents), and **Nothing extra 2** (dark grayscale tiles with restrained red accents). The two Nothing OS themes use sharp-edged surfaces and red accents. The selected palette also updates Hyprland borders, Waybar, Wofi, Foot and Kitty terminal colors, Dunst notifications, and the lock screen. The lock screen uses a blurred snapshot of the desktop, a centered clock/date, and a minimal theme-accented password field. GTK's system color preference and the GTK/Qt theme variables for newly launched apps switch between light and dark; apps that support live desktop color-scheme changes follow them as well. Existing terminal windows may need to be reopened to pick up their new palette. Waybar modules and controls stay unchanged.
- The screen locks automatically after **5 minutes of inactivity**. In `Super+Alt+Space`, choose **Auto Lock** to select 30 seconds, 1, 2, 5, 10, 15, or 30 minutes, enter a custom delay (up to 1440 minutes), or turn it off. The selection is saved across logins.
- X11 apps run through Hyprland's Xwayland, normally on `$DISPLAY` `:0`. Setup creates `~/.Xauthority` with mode `0600` and authorizes the current display, so `xauth generate :0 . trusted` no longer prints `file ~/.Xauthority does not exist` (it is a one-time warning; the command already worked). If an X11 app still says it cannot open the display, run `fix-x11-display` (from `~/.local/bin`); it creates the file if needed and trusts the running display.
- `Super+B` toggles Waybar on the current workspace's monitor only, leaving the other monitor's bar untouched; visibility is remembered when switching between workspaces.
- `setup.sh` enables `lid-ignore.service` by default for the user session, so closing the lid does not suspend. `Super+Alt+Space` → **Lid-Close** toggles the behavior for the current session; stopping the service restores normal lid handling until the next login. This uses a user systemd inhibitor and does not require administrator authentication.
- On the Lenovo IdeaCentre Gaming 5 17IAB7, `Super+Alt+Space` → **LED Control** offers Off, Steady, and fast/medium/slow breathing effects. The optional Utilities packages install `acpi_call-dkms` and matching Linux headers. `bash setup.sh --configs-only` installs a root-owned helper plus a sudoers rule allowing only those five model-checked LED modes without a password; the helper loads `acpi_call` temporarily when needed.
- Waybar's Ethernet toggle uses NetworkManager to disconnect and unmanage wired interfaces. Setup installs a Polkit rule for the active local `albos02` session to use NetworkManager's network-control action; clicking the Bluetooth icon starts `bluetooth.service` directly if it is stopped, with permission limited to starting that service.
- `.bashrc` is managed and defines `c` as an alias for `opencode` (alongside the existing opencode PATH entry).
- **Install WebApp** is available in the app launcher by default. Enter a URL and it creates a shortcut named from the website title (or domain); shortcuts launch Chromium in `--app` mode, with no tabs or browser controls, and reuse Chromium's normal profile.

## 3. Sync improvements between computers

First run `bash setup.sh --configs-only` **on this original laptop too**. Its old config files are backed up before being replaced by links to this repository. Afterward, edit the files in `arch-setup/home/` (or open a live config using `readlink -f` to follow its link). Some editors replace symlinks when saving, so check `git status` to confirm the change landed in the repository. Reload the app or log out to see config changes.

Use a private Git remote shared between the machines (the repo is not initialized and no remote has been configured here). On the first machine, initialize/publish it once:

```sh
cd "$HOME/arch-setup"
git init
git add README.md INSTALL-ARCH.md .gitignore managed-files.txt setup.sh capture-once.sh scripts packages home system
git commit -m 'Save reproducible Arch desktop'
git remote add origin https://github.com/Albos02/arch-setup.git
git push -u origin HEAD
```

On either computer, after changing configs or scripts:

```sh
cd "$HOME/arch-setup"
git status
git add home packages scripts system setup.sh capture-once.sh managed-files.txt README.md INSTALL-ARCH.md
git commit -m 'Update desktop setup'
git push
```

On the other computer:

```sh
cd "$HOME/arch-setup"
git pull --ff-only
bash setup.sh --configs-only
```

The pull updates files behind the existing links; rerun the full script when you change package lists. If both computers edited the same file, commit or resolve those changes before pulling; Git won't overwrite uncommitted edits. If you prefer USB/rsync, copy the repository folder (not the live `.config` paths) and run the same setup command. **Do not move the checked-out folder after setup**, as links reference its current absolute location. If you do move it, rerun `setup.sh --configs-only` from the new location; existing links to the old path are backed up and replaced.

`capture-once.sh` was used to take the first snapshot from this laptop. It never overwrites an existing repository file; once symlinks are installed, edit the live configs or repository directly instead of recapturing.

## Machine-specific notes

- The account name is `albos02` on both machines; several existing commands and the wallpaper reference `/home/albos02`.
- On the desktop, NVIDIA driver support depends on its **exact GPU model**, and monitors may need different Hyprland output rules; the config defaults to automatic monitor selection.
- Laptop-only scripts (brightness and power history) are present in the shared repo but need the matching hardware to be useful. The power-history timer is enabled only where a battery is detected.
- The weather widget runs only if `wttrbar` is installed; it is not needed for the rest of Waybar.
- No existing bootloader or disk layout from the laptop is reused on the target.
