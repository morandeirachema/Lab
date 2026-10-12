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
❯ ssh mini                           # and you're in
```

**[Machines](#️-the-two-machines)** ·
**[Quick start](#-quick-start)** ·
**[Shortcuts](#️-keyboard-shortcuts)** ·
**[Apps](#-best-free-apps)** ·
**[VMs](#-virtualization)** ·
**[Containers](#-containers)** ·
**[LLMs](#-local-llms)** ·
**[PAM lab](#-pam-home-lab)** ·
**[Hardening](#️-least-privilege-on-your-own-macs)** ·
**[Two Macs](#-using-both-macs-together)**

</div>

---

## 👋 What is this?

A field guide and install kit for two Apple silicon Macs used by a privileged-access
sysadmin. The **Neo** is the portable admin client: terminal, SSH, RDP, web consoles.
The **mini** is the always-on lab server: VMs, containers, local LLMs and open-source
PAM tools.

The shell setup (zsh, starship, tmux, Neovim, fzf, `pass`…) lives in the companion
dotfiles repo **[console](https://github.com/morandeirachema/zsh)**, which is cloned on both Macs.
This repo covers everything around it.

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
git clone https://github.com/morandeirachema/mac.git ~/code/mac && cd ~/code/mac

brew bundle --file=Brewfile          # on both Macs
brew bundle --file=Brewfile.mini     # on the mini only
brew bundle check --file=Brewfile    # what is still missing
```

Then, on each Mac:

- [ ] Enable [Touch ID for sudo](#-touch-id-for-sudo)
- [ ] Turn on the [firewall and stealth mode](#-firewall-and-audit-trail)
- [ ] Create an SSH key (or a Secretive key) and copy the public key to the other Mac
- [ ] **Mini only:** Remote Login, Screen Sharing, File Sharing and the [energy settings](#one-time-setup-on-the-mini)
- [ ] **Mini only:** start Ollama and pull a model ([Local LLMs](#-local-llms))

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
| [Royal TSX](https://www.royalapps.com/ts/mac/) | One connection manager for RDP, SSH, VNC and web | `royal-tsx` | Free mode, limited connections |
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
| [VirtualBox](https://www.virtualbox.org/) | ARM64 Linux VMs if you already know it | `brew install --cask virtualbox` | Free, open source |
| Parallels Desktop | Smoothest Windows integration | Website | Paid |

**What fits in memory**

| Guest | Give it | Neo (8 GB) | Mini (16 GB) |
| --- | --- | :---: | :---: |
| Linux server, no desktop | 1–2 GB | ✅ one at a time | ✅ three or four |
| Windows 11 ARM | 4–6 GB | ❌ too tight | ✅ one, plus Linux VMs |
| macOS (to test configs) | 4 GB | ❌ | ✅ |
| x86 Windows Server (emulated) | 4 GB+ | ❌ | ⚠️ works, very slow |

**Windows for PAM work**

- Windows 11 ARM runs most x64 Windows apps through built-in emulation: RSAT, PowerShell modules, vendor consoles.
- Windows Server is the hard part on Apple silicon. For an AD lab, use Samba AD in a Linux VM, a small cloud VM, or a cheap x86 mini PC.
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
| [Apple container](https://github.com/apple/container) | Apple's tool: one lightweight VM per container | `brew install container` | Free, open source |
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
Logs, configs and scripts never leave your machines.

| Tool | Best for | Install |
| --- | --- | --- |
| [Ollama](https://ollama.com/) | Background model server, simple CLI, API on port 11434 | `brew install ollama` |
| [LM Studio](https://lmstudio.ai/) | GUI to browse, download and chat; runs MLX models | `brew install --cask lm-studio` |
| [llama.cpp](https://github.com/ggml-org/llama.cpp) | The engine under most tools; `llama-server` gives an OpenAI-style API | `brew install llama.cpp` |
| [MLX LM](https://github.com/ml-explore/mlx-lm) | Apple's own framework, fastest on Apple silicon | `uv tool install mlx-lm` |

**What fits** (4-bit quantized, approximate)

| Model size | Memory used | Neo (8 GB) | Mini (16 GB) |
| --- | --- | :---: | :---: |
| 1–4B parameters | 1–3 GB | ✅ | ✅ fast |
| 7–9B | 5–6 GB | ⚠️ with nothing else open | ✅ sweet spot |
| 12–14B | 8–10 GB | ❌ | ✅ |
| 20B and up | 12 GB+ | ❌ | ⚠️ borderline |

Rule of thumb: about 0.6 GB per billion parameters at 4-bit, plus 1–2 GB for context.
macOS lets the GPU use roughly two thirds of RAM by default.

**Starter models** (check [ollama.com/library](https://ollama.com/library) for newer releases)

- **Neo:** `qwen3:4b`, `gemma3:4b`: scripting help and short explanations.
- **Mini:** `qwen3:8b` for speed, `qwen3:14b` or `gemma3:12b` for harder PowerShell, Bash and log analysis.

```bash
# On the mini
brew services start ollama
ollama pull qwen3:8b
ollama run qwen3:8b "Explain this sudoers line: %admin ALL=(ALL) ALL"

# On the Neo: tunnel the API, then use it as if it were local
ssh -N -L 11434:localhost:11434 mini &
curl -s http://localhost:11434/api/tags
```

[fabric](https://github.com/danielmiessler/fabric), installed by console, can use the
same endpoint: choose Ollama in `fabric --setup`.

> [!WARNING]
> Never paste passwords, vault exports or session recordings into a cloud AI. A local model
> keeps logs on the mini, but still redact secrets before you feed them to any model.

---

## 🔐 PAM home lab

**Run open-source versions of each PAM building block in containers on the mini.**
Keep CyberArk's own servers on x64 Windows or in the cloud; the Macs are the clients.
Bind every lab port to `127.0.0.1` and reach it through SSH.

| PAM capability | Tool to lab | How to run it |
| --- | --- | --- |
| Credential vault, dynamic secrets | [OpenBao](https://openbao.org/) (open-source Vault fork) | `brew install openbao` or a container |
| Clientless RDP/SSH/VNC in a browser | [Apache Guacamole](https://guacamole.apache.org/) | `guacamole/guacamole` + `guacamole/guacd` |
| Bastion with recording and access requests | [Teleport](https://goteleport.com/) Community Edition | Container or Linux VM |
| Full open-source PAM suite | [JumpServer](https://www.jumpserver.com/) | Its installer on a Linux VM |
| Small SSH/web bastion with recording | [Warpgate](https://github.com/warp-tech/warpgate) | Container |
| Short-lived SSH certificates | [step-ca](https://smallstep.com/docs/step-ca/) | `smallstep/step-ca` + `brew install step` |
| Identity provider: MFA, SAML, OIDC | [Keycloak](https://www.keycloak.org/) | `quay.io/keycloak/keycloak` |
| Directory (AD stand-in) | Samba AD DC or OpenLDAP | Linux VM |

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
that file **survives system updates**:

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
2. **System Settings › Energy:** turn on *Prevent automatic sleeping when the display is off*, *Wake for network access* and *Start up automatically after a power failure*. Or:

   ```bash
   sudo pmset -a sleep 0 womp 1 autorestart 1
   ```

3. FileVault stops a reboot at the unlock screen, where SSH cannot reach it. For planned restarts use `sudo fdesetup authrestart`.

### On the Neo

```bash
ssh-copy-id chema@mac-mini.local     # once
```

```sshconfig
# ~/.ssh/config
Host mini
  HostName mac-mini.local
  User chema
  ForwardAgent no
```

| Task | Command or action |
| --- | --- |
| Shell on the mini | `ssh mini` |
| Session that survives disconnects | `ssh -t mini tmux new -A -s main` |
| The mini's desktop | `open vnc://mac-mini.local` → choose **High Performance** |
| Copy a folder | `rsync -avh --progress ./lab/ mini:~/lab/` |
| Browse its files | Finder → `⌘ K` → `smb://mac-mini.local` |
| Its LLM, without opening it to the LAN | `ssh -N -L 11434:localhost:11434 mini` |
| One keyboard and trackpad for both | Universal Control (same Apple Account) |
| Reach it from outside home | Tailscale on both, then `ssh mini` via its Tailscale name |

> [!IMPORTANT]
> Keep `ForwardAgent no` by default. Agent forwarding lets the mini use your keys while
> you are connected: the same risk you block on jump hosts.

---

## 🗂️ Repo layout

```text
mac/
├── README.md        ← this guide
├── Brewfile         ← apps and CLI tools for both Macs
├── Brewfile.mini    ← lab-server extras: VMs, containers, LLMs, PAM CLIs
└── CLAUDE.md        ← notes for Claude Code
```

<div align="center">
<sub>Shell setup lives in <a href="https://github.com/morandeirachema/zsh">console</a> · Facts checked 12 Oct 2026</sub>
</div>
