<div align="center">

# 🍎 &nbsp;mac

<h3>Two Macs, one setup: a <strong>MacBook Neo</strong> to carry, a <strong>Mac mini M4</strong> to do the heavy lifting. Tuned for a sysadmin working in <strong>PAM</strong>.</h3>

![macOS](https://img.shields.io/badge/macOS-27-000000?logo=apple)
![chip](https://img.shields.io/badge/Apple%20silicon-A18%20Pro%20%7C%20M4-4c566a)
![memory](https://img.shields.io/badge/RAM-8%20GB%20%2B%2016%20GB-1e88e5)
![focus](https://img.shields.io/badge/focus-PAM%20%7C%20CyberArk-cba6f7)
[![dotfiles](https://img.shields.io/badge/dotfiles-console-DD0B78)](https://github.com/morandeirachema/zsh)

```console
❯ brew bundle --file=Brewfile        # both Macs
❯ brew bundle --file=Brewfile.mini   # the lab server
❯ ./macos.sh                         # recommended settings
❯ ssh macmini                        # and you're in
```

**[Machines](#️-the-two-machines)** ·
**[Quick start](#-quick-start)** ·
**[Settings](#️-recommended-settings)** ·
**[Shortcuts](#️-keyboard-shortcuts)** ·
**[Apps](#-best-free-apps)** ·
**[VMs](#-virtualization)** ·
**[Containers](#-containers)** ·
**[LLMs](#-local-llms)** ·
**[PAM lab](#-pam-home-lab)** ·
**[Hardening](#️-least-privilege-on-your-own-macs)** ·
**[Two Macs](#-using-both-macs-together)** ·
**[Games](#-games)**

</div>

---

## 👋 What is this?

A field guide and install kit for two Apple silicon Macs used by a privileged-access
sysadmin. The **Neo** is the portable admin client: terminal, SSH, RDP, web consoles.
The **mini** is the always-on lab server: VMs, containers, local LLMs and open-source
PAM tools.

The shell setup (zsh, starship, tmux, Neovim, fzf, `pass`…) lives in the companion
dotfiles repo **[console](https://github.com/morandeirachema/zsh)**, which is cloned on both Macs.
This folder, `mac/` in the [Lab](../README.md) repo, covers everything around it. The rest of
Lab is the Proxmox homelab, and the mini is its control node.

> [!NOTE]
> Every Homebrew name below was checked against Homebrew on **12 Oct 2026**. Several
> casks were renamed recently (`docker` → `docker-desktop`, `tailscale` → `tailscale-app`,
> `wireshark` → `wireshark-app`, `ollama` → `ollama-app`); the old names still redirect.

---

## 🖥️ The two machines

| | 💻 MacBook Neo | 🖥️ Mac mini M4 |
| --- | --- | --- |
| Chip | Apple A18 Pro, 6-core CPU | Apple M4, 10-core CPU |
| Memory | 8 GB | 16 GB |
| Role | Portable admin client | Always-on lab server |
| Runs well | Terminal, SSH/RDP clients, browser consoles, one small Linux VM or a few containers, 1–4B LLMs | A Windows 11 ARM VM plus Linux VMs, full container stacks, 7–14B LLMs |
| Avoid | A VM + containers + an LLM at the same time | Two big VMs plus an LLM |

**RAM is the limit on both machines, not the CPU.** When memory pressure in Activity
Monitor turns yellow, move the work to the mini.

```mermaid
flowchart LR
    neo["💻 MacBook Neo<br/>admin client · 8 GB"]

    subgraph mini["🖥️ Mac mini M4 · lab server · 16 GB"]
        direction TB
        subgraph lan["Open on the home network"]
            ssh["🔑 Remote Login (SSH) · 22"]
            vnc["🖼️ Screen Sharing · 5900"]
            smb["📁 File Sharing (SMB) · 445"]
        end
        subgraph local["Local only · reach through SSH"]
            ollama["🤖 Ollama API · 11434"]
            ctr["🐳 Containers · PAM lab"]
            vms["🧱 VMs · Windows 11 ARM, Linux"]
        end
    end

    neo --> ssh
    neo --> vnc
    neo --> smb
    ssh -. tunnel .-> ollama
    ssh -.-> ctr
    ssh -.-> vms
```

---

## 🚀 Quick start

```bash
git clone https://github.com/morandeirachema/Lab.git ~/code/Lab && cd ~/code/Lab/mac

brew bundle --file=Brewfile          # on both Macs
brew bundle --file=Brewfile.mini     # on the mini only
brew bundle --file=Brewfile.games    # optional: offline games
brew bundle check --file=Brewfile    # what is still missing

./macos.sh --dry-run                 # preview the recommended settings
./macos.sh                           # apply them, then log out and back in
```

Then, on each Mac:

- [ ] Run [`./macos.sh`](#️-recommended-settings) after `brew bundle`, so Touch ID for sudo also works inside tmux
- [ ] Turn on FileVault if `macos.sh` reports it off
- [ ] Create an SSH key (or a Secretive key) and copy the public key to the other Mac
- [ ] **Mini only:** Remote Login, Screen Sharing and File Sharing ([one-time setup](#one-time-setup-on-the-mini)), then run `./macos.sh` again to make SSH key-only
- [ ] **Mini only:** start Ollama and pull a model ([Local LLMs](#-local-llms))

---

## ⚙️ Recommended settings

**[`macos.sh`](macos.sh) applies the settings below and detects which Mac it is running on.**
You can run it again at any time: settings that are already applied stay the same. It asks for your
password for `sudo`, and once more if it changes the screen lock.

```bash
./macos.sh --dry-run    # print every command, change nothing
./macos.sh              # apply, then log out and back in
./macos.sh --mini       # force the role (or --neo) if detection fails
ssh -t macmini 'cd ~/code/Lab/mac && ./macos.sh' # run it on the mini from the Neo
```

| Area | What it sets |
| --- | --- |
| 🔒 Security | Firewall and stealth mode on, guest account off, personalised ads off. The password is asked **as soon as the screen locks** (out of the box the Neo waits 5 minutes) |
| 👆 sudo | Touch ID through `/etc/pam.d/sudo_local`, plus `pam_reattach` so it works in tmux. The file survives macOS updates, and the password still works |
| 🔄 Updates | Checks and downloads automatically; installs security responses, XProtect data and App Store updates. The Neo installs macOS updates by itself. **The mini only downloads them**, so a running lab is never rebooted while you are away |
| 📁 Finder | File extensions, path and status bars, list view, folders first, search the current folder, Trash emptied after 30 days, `~/Library` visible |
| 🗂️ Shares and USB | No `.DS_Store` files on SMB shares (the mini) or USB drives |
| 🪟 Dock and windows | No recent apps, Spaces stay in a fixed order, clicking the wallpaper no longer hides every window. **Neo:** the Dock auto-hides with no delay |
| ⌨️ Keyboard | Fastest key repeat that System Settings allows. No smart quotes, smart dashes, autocorrect or auto-capitals, because `“ls”` is not `"ls"` when you paste it into a terminal |
| 🧑‍💻 VS Code | Holding a key repeats it, for Vim keys. Other apps keep the accent menu (hold `e` → `é`) |
| 👆 Trackpad | Tap to click |
| 📸 Screenshots | Saved to `~/Pictures/Screenshots`, without the window shadow |
| 💾 Dialogs and apps | New documents saved to disk, not iCloud. Save and print dialogs open expanded. Disk Utility shows every device. Time Machine stops offering each new disk. Photos stays closed when you plug in an iPhone |
| 🖥️ Mini: power | `pmset -a sleep 0 displaysleep 15 womp 1 autorestart 1`: never sleeps, wakes for network access, restarts after a power cut |
| 🖥️ Mini: SSH | `/etc/ssh/sshd_config.d/010-hardening.conf`: key-only logins, no root, 3 tries, no X11. It is only written once Remote Login is on and `~/.ssh/authorized_keys` has a key, and it is removed again if `sshd -t` rejects it |

**What it leaves to you**

- **FileVault:** the script only reports the status. Turn it on in *System Settings › Privacy & Security* and store the recovery key in KeePassXC.
- **Sharing services on the mini:** turn on Remote Login, Screen Sharing and File Sharing in System Settings. Their command-line switches only work if the terminal has Full Disk Access.
- **Safari, Mail and TextEdit:** these apps are sandboxed, so change their settings inside each app.

To undo a single setting, delete its key and macOS goes back to its default, for example
`defaults delete com.apple.dock autohide && killall Dock`. To undo Touch ID for sudo or the SSH
hardening, delete the file the script wrote.

---

## ⌨️ Keyboard shortcuts

<sub>⌘ Command · ⌥ Option · ⌃ Control · ⇧ Shift · 🌐 Globe (Fn)</sub>

<details open>
<summary><strong>🪟 System and windows</strong></summary>

| Shortcut | Action |
| --- | --- |
| `⌘ Space` | Spotlight: apps, files, calculations |
| `⌘ Tab` / ``⌘ ` `` | Switch apps / switch windows of the same app |
| `⌘ W` / `⌘ Q` / `⌘ H` / `⌘ M` | Close window / quit / hide / minimize |
| `⌥ ⌘ Esc` | Force Quit dialog |
| `⌃ ⌘ Q` | Lock the screen |
| `⌃ ↑` / `⌃ ↓` | Mission Control / windows of the current app |
| `⌃ ←` / `⌃ →` | Previous / next desktop |
| `🌐 ⌃ ← → ↑ ↓` | Tile the window to half the screen |
| `🌐 ⌃ F` / `🌐 ⌃ C` | Fill the screen / center the window |
| `⌃ ⌘ F` | Toggle full screen |
| `⌘ ,` | Settings of the current app |
| `🌐 E` | Emoji and symbols |

</details>

<details>
<summary><strong>📁 Finder</strong></summary>

| Shortcut | Action |
| --- | --- |
| `⌘ ⇧ G` | Go to a folder by typing its path |
| `⌘ ⇧ .` | Show or hide hidden files |
| `Space` | Quick Look |
| `⌘ ⌥ C` | Copy the full path of the selected item |
| `⌘ C`, then `⌘ ⌥ V` | Move (cut and paste) |
| `⌘ K` | Connect to a server (`smb://`, `vnc://`) |
| `⌘ ⇧ A` / `⌘ ⇧ U` / `⌘ ⌥ L` | Applications / Utilities / Downloads |
| `⌘ ⌫` / `⌘ ⇧ ⌫` | Move to Trash / empty Trash |

</details>

<details>
<summary><strong>📸 Screenshots</strong></summary>

| Shortcut | Action |
| --- | --- |
| `⌘ ⇧ 3` | Whole screen to a file |
| `⌘ ⇧ 4` | Selected area (press `Space` to pick a window) |
| `⌘ ⇧ 5` | Screenshot and screen-recording toolbar |
| add `⌃` | Copy to the clipboard instead of a file |

</details>

<details>
<summary><strong>✍️ Text editing (almost every app)</strong></summary>

| Shortcut | Action |
| --- | --- |
| `⌥ ←` / `⌥ →` | Jump a word |
| `⌘ ←` / `⌘ →` | Start / end of the line |
| `⌘ ↑` / `⌘ ↓` | Start / end of the document |
| `⌥ ⌫` / `⌘ ⌫` | Delete a word / delete to the start of the line |
| `⌘ ⌥ ⇧ V` | Paste without formatting |

</details>

<details>
<summary><strong>🐚 Terminal and tmux</strong> (more in <a href="https://github.com/morandeirachema/zsh#-cheat-sheet">console's cheat sheet</a>)</summary>

| Shortcut | Action |
| --- | --- |
| `⌃ R` | Fuzzy-search command history (fzf) |
| `⌃ A` / `⌃ E` | Start / end of the line |
| `⌃ U` / `⌃ W` | Clear the line / delete the previous word |
| `⌘ K` | Clear the screen and scrollback |
| `⌃ C` / `⌃ D` / `⌃ Z` | Cancel / exit / suspend (resume with `fg`) |
| `⌃ B` then `D` | Detach tmux; the job keeps running (`tmux a` to return) |

</details>

<details>
<summary><strong>🧰 Built-in commands worth knowing</strong></summary>

| Command | What it does |
| --- | --- |
| `open .` | Open the current folder in Finder |
| `pbcopy` / `pbpaste` | Pipe to and from the clipboard: `cat key.pub \| pbcopy` |
| `caffeinate -i <cmd>` | Keep the Mac awake while a command runs |
| `networkQuality` | Built-in internet speed test |
| `mdfind <text>` | Spotlight search from the shell |
| `sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder` | Flush the DNS cache |
| `log stream --predicate 'process == "sudo"'` | Watch privileged commands live |

</details>

---

## 📦 Best free apps

`brew install --cask <name>` for apps, `brew install <name>` for CLI tools.
Everything below is in the [`Brewfile`](Brewfile) unless marked otherwise.

### 🔌 Remote access and networking

| App | What it does | Cask | Cost |
| --- | --- | --- | --- |
| [Windows App](https://learn.microsoft.com/windows-app/) | Microsoft's RDP client, for Windows servers and PSM sessions | `windows-app` | Free |
| [Royal TSX](https://www.royalapps.com/ts/mac/) | One connection manager for RDP, SSH, VNC and web | `royal-tsx` | Free Lite mode: 10 connections |
| [Termius](https://termius.com/) | SSH client with host groups, snippets, SFTP | `termius` | Free tier · not in Brewfile |
| [Tailscale](https://tailscale.com/) | WireGuard mesh VPN: reach the mini from anywhere | `tailscale-app` | Free personal plan |
| [Wireshark](https://www.wireshark.org/) | Packet capture: LDAP, Kerberos, RADIUS, SSH handshakes | `wireshark-app` | Free, open source |

### 🔐 Security and credentials

| App | What it does | Cask | Cost |
| --- | --- | --- | --- |
| [KeePassXC](https://keepassxc.org/) | Offline password vault with a built-in SSH agent | `keepassxc` | Free, open source |
| [Bitwarden](https://bitwarden.com/) | Synced password manager | `bitwarden` | Free tier · not in Brewfile |
| [Secretive](https://github.com/maxgoedjen/secretive) | SSH keys in the Secure Enclave, Touch ID per use | `secretive` | Free, open source |
| [pass](https://www.passwordstore.org/) + GnuPG | CLI password store | from [console](https://github.com/morandeirachema/zsh) | Free, open source |

### 💻 Code and terminal

| App | What it does | Cask | Cost |
| --- | --- | --- | --- |
| [VS Code](https://code.visualstudio.com/) | Editor; Remote-SSH edits files on servers | `visual-studio-code` | Free |
| [Bruno](https://www.usebruno.com/) | Offline API client for PAM REST APIs | `bruno` | Free, open source |
| [DBeaver Community](https://dbeaver.io/) | SQL client for any database | `dbeaver-community` | Free · not in Brewfile |
| [Alacritty](https://alacritty.org/) / kitty | Terminals | from [console](https://github.com/morandeirachema/zsh) | Free, open source |
| [Ghostty](https://ghostty.org/) / [iTerm2](https://iterm2.com/) | Alternative terminals | `ghostty` / `iterm2` | Free · not in Brewfile |

### ⚡ System and productivity

| App | What it does | Cask | Cost |
| --- | --- | --- | --- |
| [Raycast](https://www.raycast.com/) | Launcher: clipboard history, snippets, window layouts, scripts | `raycast` | Free core |
| [Maccy](https://maccy.app/) | Lightweight clipboard history | `maccy` | Free, open source |
| [Ice](https://github.com/jordanbaird/Ice) | Hide menu-bar icons | `jordanbaird-ice` | Free, open source |
| [Stats](https://github.com/exelban/stats) | CPU, memory and network in the menu bar | `stats` | Free · already installed |
| [AppCleaner](https://freemacsoft.net/appcleaner/) | Uninstall apps with their leftovers | `appcleaner` | Free |
| [Keka](https://www.keka.io/) | 7z, zip, rar, tar | `keka` | Free from the website |
| [Shottr](https://shottr.cc/) | Screenshots with annotation, OCR, pixel measuring | `shottr` | Free |
| [LocalSend](https://localsend.org/) | AirDrop-style transfers to Windows, Linux, Android | `localsend` | Free, open source |
| [Obsidian](https://obsidian.md/) | Markdown notes for runbooks | `obsidian` | Free |
| [MonitorControl](https://github.com/MonitorControl/MonitorControl) | External-display brightness and volume | `monitorcontrol` | Free · mini only |
| [Rectangle](https://rectangleapp.com/) | More window layouts than built-in tiling | `rectangle` | Free · not in Brewfile |

### 🛠️ CLI tools

Already handled by [console](https://github.com/morandeirachema/zsh): zsh, starship, tmux,
Neovim, fzf, ripgrep, fd, bat, eza, zoxide, lazygit, delta, jq, yq, direnv, pass, tealdeer.
On top of that, the `Brewfile` adds:

```bash
btop nmap mtr wget ansible opentofu kubectl k9s powershell mas uv pam-reattach
```

---

## 🧱 Virtualization

**UTM is the free default on both Macs; run Windows and multi-VM labs on the mini.**
Apple silicon runs ARM64 guests at near-native speed. x86 guests are emulated and very
slow, so pick ARM64 images whenever they exist.

| Tool | Best for | Install | Cost |
| --- | --- | --- | --- |
| [UTM](https://mac.getutm.app/) | Linux, Windows 11 ARM and macOS VMs with a GUI | `brew install --cask utm` | Free (App Store copy is paid) |
| [VMware Fusion Pro](https://www.vmware.com/products/desktop-hypervisor/workstation-and-fusion) | Windows 11 ARM with polished drivers and snapshots | Broadcom support portal (account) | Free |
| [Multipass](https://canonical.com/multipass) | Ubuntu server VMs in one command | `brew install --cask multipass` | Free |
| [VirtualBox](https://www.virtualbox.org/) | ARM64 Linux and Windows 11 ARM guests (since 7.2); less polished for Windows | `brew install --cask virtualbox` | Free, open source |
| Parallels Desktop | Smoothest Windows integration | Website | Paid |

**What fits in memory**

| Guest | Give it | Neo (8 GB) | Mini (16 GB) |
| --- | --- | :---: | :---: |
| Linux server, no desktop | 1–2 GB | ✅ one at a time | ✅ three or four |
| Windows 11 ARM | 4–6 GB | ❌ too tight | ✅ one, plus Linux VMs |
| macOS (dev, testing or personal use¹) | 4 GB | ❌ | ✅ |
| x86 Windows Server (emulated) | 4 GB+ | ❌ | ⚠️ works, very slow |

<sub>¹ Apple's [macOS 27 licence](https://www.apple.com/legal/sla/docs/macOS27.pdf) allows two extra macOS VMs per Mac, only for software development and testing, macOS Server, or personal non-commercial use.</sub>

**Windows for PAM work**

- Windows 11 ARM runs most x64 Windows apps through built-in emulation: RSAT, PowerShell modules, vendor consoles. Get the ISO from [Microsoft's Windows 11 Arm64 page](https://www.microsoft.com/en-us/software-download/windows11arm64).
- Windows Server has **no ARM64 build**, and Microsoft said in February 2026 that it has no plans for one ([Tech Community](https://techcommunity.microsoft.com/discussions/windowsserverinsiders/windows-server-2025-arm64/4492308/replies/4538414)). For an AD lab, use Samba AD in a Linux VM, a small cloud VM, or a cheap x86 mini PC.
- Commercial PAM servers (vault, session managers) are x64 software. Run them in the cloud or on x86 hardware; the Macs are the clients.

```bash
# Ubuntu LTS server VM on the mini: 2 CPUs, 2 GB RAM, 20 GB disk
multipass launch lts --name lab --cpus 2 --memory 2G --disk 20G
multipass shell lab
multipass stop lab        # give the memory back
```

> [!TIP]
> In UTM pick **Virtualize** (not Emulate) and tick **Use Apple Virtualization** for Linux
> guests. That also enables Rosetta, so x86 Linux binaries run inside an ARM VM.

---

## 🐳 Containers

**OrbStack on the mini for the easiest Docker; Colima if you want everything open source.**
Linux containers always run inside a small Linux VM on macOS, so every runtime costs
memory even when idle. Keep it stopped on the Neo until you need it.

| Runtime | Best for | Install | License |
| --- | --- | --- | --- |
| [OrbStack](https://orbstack.dev/) | Fast, low memory, Docker + Kubernetes + Linux machines | `brew install --cask orbstack` | Free personal, paid commercial |
| [Colima](https://github.com/abiosoft/colima) | Open-source Docker runtime, CLI only | `brew install colima docker docker-compose` | Free, open source |
| [Apple container](https://github.com/apple/container) | Apple's tool: one lightweight VM per container (macOS 26+) | `brew install container` | Free, open source |
| [Docker Desktop](https://www.docker.com/products/docker-desktop/) | Official GUI and extensions | `brew install --cask docker-desktop` | Free personal / small business |
| [Podman Desktop](https://podman-desktop.io/) | Rootless, daemonless, Kubernetes YAML | `brew install --cask podman-desktop` | Free, open source |

```bash
# Colima — mini: 4 CPUs, 6 GB (Neo: --cpu 2 --memory 2)
colima start --cpu 4 --memory 6 --disk 60
docker run --rm -it alpine sh
docker stats
colima stop
```

Homebrew's `docker-compose` needs this in `~/.docker/config.json` so `docker compose` works:

```json
{ "cliPluginsExtraDirs": ["/opt/homebrew/lib/docker/cli-plugins"] }
```

Kubernetes: enable it in OrbStack's settings, or `colima start --kubernetes`, then browse with `k9s`.
**One runtime per Mac**: two runtimes means two Linux VMs holding memory.

---

## 🤖 Local LLMs

**Ollama runs on the mini as a background service; the Neo talks to it through an SSH tunnel.**
Logs, configs and scripts never leave your machines. By default macOS lets the GPU use about
two thirds of RAM: **~5.3 GB on the Neo, ~10.9 GB on the mini**
([Apple](https://developer.apple.com/videos/play/tech-talks/10580/)). The model plus its context must fit inside that.

| Tool | Best for | Install |
| --- | --- | --- |
| [Ollama](https://ollama.com/) | Background model server, simple CLI, API on port 11434 | `brew install ollama` |
| [LM Studio](https://lmstudio.ai/) | GUI to browse, download and chat; MLX engine; free for work too | `brew install --cask lm-studio` |
| [llama.cpp](https://github.com/ggml-org/llama.cpp) | The engine under most tools; `llama-server` gives an OpenAI-style API | `brew install llama.cpp` |
| [MLX LM](https://github.com/ml-explore/mlx-lm) | Apple's own framework, fastest on Apple silicon | `uv tool install mlx-lm` |

**Models that fit** (4-bit downloads from the [Ollama library](https://ollama.com/library), checked 12 Oct 2026)

| Model | Ollama tag | Size | Neo (8 GB) | Mini (16 GB) |
| --- | --- | ---: | :---: | :---: |
| Granite 4.2 3B | `granite4.2:3b` | 2.2 GB | ✅ | ✅ |
| Phi-4 mini | `phi4-mini` | 2.5 GB | ✅ | ✅ |
| Qwen 3.5 4B (text + images) | `qwen3.5:4b` | 3.3 GB | ⭐ best pick | ✅ |
| Qwen 3.5 9B | `qwen3.5:9b` | 6.6 GB | ❌ | ⭐ best pick |
| Gemma 4 12B (QAT) | `gemma4:12b-it-qat` | 7.2 GB | ❌ | ✅ |
| Qwen3 14B | `qwen3:14b` | 9.3 GB | ❌ | ⚠️ tight |
| gpt-oss 20B | `gpt-oss:20b` | 14 GB | ❌ | ❌ over the GPU limit |

```bash
# On the mini: the formula, not the ollama-app cask (both ship the same binary)
brew services start ollama
ollama pull qwen3.5:9b
ollama run qwen3.5:9b "Explain this sudoers line: %admin ALL=(ALL) ALL"

# On the Neo: tunnel the API, then use it as if it were local
ssh -N -L 11434:localhost:11434 macmini &
curl -s http://localhost:11434/api/tags
```

- `brew services` runs Ollama as a **per-user agent**: it only runs while you are logged in. After a reboot, log in once through Screen Sharing (it works at the login window).
- To serve the LAN instead of tunnelling, add `OLLAMA_HOST=0.0.0.0:11434` to the service. LM Studio's **Serve on Local Network** exposes an OpenAI-compatible API at `http://<mini>:1234/v1`; turn on authentication when you do.
- With nothing else running, `sudo sysctl iogpu.wired_limit_mb=12288` gives the mini's GPU 12 GB. It resets at reboot.
- For the lab itself (Qwen3.5-9B with a 64k context, reading Loki's logs, Claude Code on the local model), see [docs/14](../docs/14-local-llm.md).
- [fabric](https://github.com/danielmiessler/fabric), installed by console, can use the same endpoint: choose Ollama in `fabric --setup`.

> [!WARNING]
> Never paste passwords, vault exports or session recordings into a cloud AI. A local model
> keeps logs on the mini, but still redact secrets before you feed them to any model.

---

## 🔐 PAM home lab

**Run open-source versions of each PAM building block in containers on the mini.**
Keep CyberArk's own servers on x64 Windows or in the cloud; the Macs are the clients.
Bind every lab port to `127.0.0.1` and reach it through SSH.

| PAM capability | Tool to lab | How to run it | License |
| --- | --- | --- | --- |
| Credential vault, dynamic secrets | [OpenBao](https://openbao.org/) (open-source Vault fork) | `brew install openbao` or `openbao/openbao` | MPL-2.0 |
| Clientless RDP/SSH/VNC in a browser | [Apache Guacamole](https://guacamole.apache.org/doc/gug/guacamole-docker.html) | `guacamole/guacamole:1.6.0` + `guacamole/guacd:1.6.0` (pin it: `latest` is amd64-only) | Apache-2.0 |
| Bastion with recording and access requests | [Teleport](https://goteleport.com/blog/teleport-community-license/) Community Edition | Container or Linux VM | Free for personal use and companies < 100 staff and < $10M |
| Full open-source PAM suite | [JumpServer](https://github.com/jumpserver/jumpserver) | Linux VM, 4 cores + 8 GB; v5 images are amd64-only. The heaviest item here | GPL-3.0 |
| Small SSH/web bastion with recording | [Warpgate](https://github.com/warp-tech/warpgate) | `ghcr.io/warp-tech/warpgate` | Apache-2.0 |
| Short-lived SSH certificates | [step-ca](https://smallstep.com/docs/step-ca/) | `smallstep/step-ca` + `brew install step` | Apache-2.0 |
| Identity provider: MFA, SAML, OIDC | [Keycloak](https://www.keycloak.org/getting-started/getting-started-docker) | `quay.io/keycloak/keycloak` | Apache-2.0 |
| Directory (AD stand-in) | Samba AD DC or OpenLDAP | Linux VM | Open source |

```bash
# OpenBao dev server: in-memory, prints a root token. Lab use only.
bao server -dev
export BAO_ADDR=http://127.0.0.1:8200
bao kv put secret/lab/linux-root password='change-me'

# Keycloak identity provider on localhost:8080
docker run -d --name keycloak -p 127.0.0.1:8080:8080 \
  -e KC_BOOTSTRAP_ADMIN_USERNAME=admin -e KC_BOOTSTRAP_ADMIN_PASSWORD=change-me \
  quay.io/keycloak/keycloak start-dev
```

### 🏛️ CyberArk from a Mac

| Task | How on macOS |
| --- | --- |
| PVWA or Privilege Cloud portal | Any browser |
| PSM RDP sessions | PVWA **Connect** downloads an `.rdp` file → opens in Windows App |
| PSM for SSH | `ssh <vault-user>@<target-user>@<target-address>@<psmp-address>` |
| REST API automation | PowerShell 7 + [psPAS](https://github.com/pspete/psPAS): `Install-Module psPAS -Scope CurrentUser` |
| API testing | Bruno collections against the PVWA API |
| Windows-only admin clients | Windows 11 ARM VM on the mini |

---

## 🛡️ Least privilege on your own Macs

**Apply the rules you enforce at work: strong auth for every sudo, SSH keys that cannot
leave the hardware, and an audit trail.**

### 👆 Touch ID for sudo

macOS `sudo` is a PAM stack. `/etc/pam.d/sudo` already includes `sudo_local` first, and
that file **survives system updates**. `macos.sh` writes it for you; by hand:

```bash
sed 's/^#auth/auth/' /etc/pam.d/sudo_local.template | sudo tee /etc/pam.d/sudo_local
sudo -k && sudo true      # should now ask for your fingerprint
```

Inside tmux, Touch ID needs `pam_reattach` (in the `Brewfile`). Make `/etc/pam.d/sudo_local` read:

```
auth       optional       /opt/homebrew/lib/pam/pam_reattach.so ignore_ssh
auth       sufficient     pam_tid.so
```

The stack also contains `pam_smartcard.so`, so a paired PIV smart card or YubiKey can
authorize sudo too. Over SSH, and on the mini without a Touch ID keyboard, sudo falls
back to the password.

### 🔑 SSH keys that never leave the Mac

- **Secretive** creates keys inside the Secure Enclave. They cannot be exported, and each use asks for Touch ID. The app shows the `SSH_AUTH_SOCK` line to add to your shell config.
- For servers that need a classic key, use ed25519 with a passphrase kept in the Keychain:

  ```bash
  ssh-keygen -t ed25519 -C "chema@macbook-neo"
  ssh-add --apple-use-keychain ~/.ssh/id_ed25519
  ```

- One key per machine; never copy private keys between Macs.

### 👤 Separate admin account

1. Create an administrator account (e.g. `chema-admin`) in **System Settings › Users & Groups**. Creating it there gives it the FileVault token it needs.
2. Log in to it once and check that `sudo true` works.
3. From that account, remove admin rights from the daily account: `sudo dseditgroup -o edit -d chema -t user admin`.
4. To elevate later: `su - chema-admin`, or type the admin's credentials when macOS asks.

Homebrew keeps working from the daily account; casks that ship a `.pkg` installer ask for the admin credentials.

### 🧱 Firewall and audit trail

`macos.sh` turns on the firewall and stealth mode; these are the commands it runs, plus checks:

```bash
sudo /usr/libexec/ApplicationFirewall/socketfilterfw --setglobalstate on
sudo /usr/libexec/ApplicationFirewall/socketfilterfw --setstealthmode on
fdesetup status                                                      # FileVault
log show --predicate 'process == "sudo"' --last 1d --style compact   # every sudo today
```

Apple's own services (SSH, Screen Sharing, file sharing) pass the firewall automatically;
other servers, such as Ollama, ask once to accept incoming connections.

---

## 🔗 Using both Macs together

**Set the mini up once as a headless server, then drive it from the Neo over SSH.**
Replace `mac-mini.local` with the mini's name from *System Settings › General › Sharing › Local hostname*.

### One-time setup on the mini

1. **System Settings › General › Sharing:** turn on **Remote Login** (only your user), **Screen Sharing** and **File Sharing**.
2. **System Settings › Energy:** turn on *Prevent automatic sleeping when the display is off*, *Wake for network access* and *Start up automatically after a power failure*. `macos.sh` does this, or by hand:

   ```bash
   sudo pmset -a sleep 0 womp 1 autorestart 1
   ```

3. FileVault stops a reboot at the unlock screen, where SSH cannot reach it. For planned restarts use `sudo fdesetup authrestart`.
4. Once `ssh macmini` works from the Neo with your key, run `./macos.sh` on the mini again. It turns off password logins for SSH.

### On the Neo

The host name `macmini` is the one Lab's [docs/09](../docs/09-nas-and-control-node.md#from-the-macbook-neo) uses to run `make` on the mini.

```bash
ssh-copy-id chema@mac-mini.local     # once
```

```sshconfig
# ~/.ssh/config
Host macmini
  HostName mac-mini.local
  User chema
  ForwardAgent no
```

| Task | Command or action |
| --- | --- |
| Shell on the mini | `ssh macmini` |
| Session that survives disconnects | `ssh -t macmini tmux new -A -s main` |
| The mini's desktop | `open vnc://mac-mini.local` → choose **High Performance** |
| Copy a folder | `rsync -avh --progress ./lab/ macmini:~/lab/` |
| Browse its files | Finder → `⌘ K` → `smb://mac-mini.local` |
| Its LLM, without opening it to the LAN | `ssh -N -L 11434:localhost:11434 macmini` |
| One keyboard and trackpad for both | Universal Control (same Apple Account) |
| Reach it from outside home | Tailscale on both, then `ssh macmini` via its Tailscale name |

> [!IMPORTANT]
> Keep `ForwardAgent no` by default. Agent forwarding lets the mini use your keys while
> you are connected: the same risk you block on jump hosts.

---

## 🎮 Games

**Free games for casual offline play: `brew bundle --file=Brewfile.games`.**
They all run on both Macs. 0 A.D. is the heaviest, so play its large maps on the mini.
macOS also includes **Chess** and the **Games** app (Game Center and Apple Arcade).

> [!NOTE]
> On 1 Sep 2026 Homebrew started disabling casks that fail Apple's Gatekeeper check. That
> removed several free games, including Endless Sky, Hedgewars, Warzone 2100, Widelands and
> Xonotic. Everything below was still installable on **12 Oct 2026**.

| Game | Genre | Cask | Good to know |
| --- | --- | --- | --- |
| [SuperTuxKart](https://supertuxkart.net/) | Kart racing | `supertuxkart` | Story mode, and split-screen with game controllers |
| [Shattered Pixel Dungeon](https://shatteredpixel.com/shatteredpd/) | Roguelike | `shattered-pixel-dungeon` | Short runs, made for a coffee break |
| [ScummVM](https://www.scummvm.org/) | Point-and-click adventures | `scummvm-app` | Free games at [scummvm.org/games](https://www.scummvm.org/games/): Beneath a Steel Sky, Flight of the Amazon Queen, Drascula (made in Spain) |
| [Luanti](https://www.luanti.org/) (formerly Minetest) | Voxel sandbox | `luanti` | Download a game such as Mineclonia from the built-in content browser once, then play offline |
| [OpenTTD](https://www.openttd.org/) | Transport tycoon | `openttd` | Endless sandbox; good with a podcast |
| [The Battle for Wesnoth](https://www.wesnoth.org/) | Turn-based fantasy strategy | `the-battle-for-wesnoth` | Long single-player campaigns |
| [OpenRA](https://www.openra.net/) | Classic Command & Conquer | `openra` | Red Alert and Tiberian Dawn data download for free on first launch |
| [0 A.D.](https://play0ad.com/) | Historical real-time strategy | `0-ad` | Skirmishes against the AI |

**In the terminal**, also over SSH (`ssh -t macmini ttysolitaire`) while a long job runs:

| Command | Game | Formula |
| --- | --- | --- |
| `ttysolitaire` | Klondike solitaire | `tty-solitaire` |
| `nudoku` | Sudoku | `nudoku` |
| `tetris` | Tetris | `vitetris` |
| `2048` | 2048 | `c2048` |
| `nsnake` | Snake | `nsnake` |
| `moon-buggy` | Jump the craters on the moon | `moon-buggy` |
| `nethack` | The classic roguelike | `nethack` |
| `gnuchess` | Chess against the engine | `gnu-chess` |

---

## 🗂️ Repo layout

```text
Lab/mac/
├── README.md        ← this guide
├── macos.sh         ← recommended macOS settings for both Macs
├── Brewfile         ← apps and CLI tools for both Macs
├── Brewfile.mini    ← lab-server extras: VMs, containers, LLMs, PAM CLIs
├── Brewfile.games   ← optional: free offline games
└── CLAUDE.md        ← notes for Claude Code
```

<div align="center">
<sub>Shell setup lives in <a href="https://github.com/morandeirachema/zsh">console</a> · Facts checked 12 Oct 2026</sub>
</div>
