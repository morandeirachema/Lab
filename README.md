<div align="center">

# 🧪 Lab

**A Proxmox VE homelab, declared as code, for PAM, DevOps and cybersecurity practice.**

Two Beelink Mini S12 Pro nodes now, a Beelink Mini S13 Pro later, and the two Macs that run them.
One YAML file describes the lab; OpenTofu and Ansible build it; `make` drives everything from
the Mac mini, and the MacBook Neo reaches it over SSH.

[![check](https://github.com/morandeirachema/Lab/actions/workflows/check.yml/badge.svg)](https://github.com/morandeirachema/Lab/actions/workflows/check.yml)
![Proxmox VE 9](https://img.shields.io/badge/Proxmox_VE-9.x-E57000?logo=proxmox&logoColor=white)
![OpenTofu](https://img.shields.io/badge/OpenTofu-1.13-FFDA18?logo=opentofu&logoColor=black)
![bpg/proxmox](https://img.shields.io/badge/bpg%2Fproxmox-0.124-5C4EE5)
![Ansible](https://img.shields.io/badge/Ansible-roles-EE0000?logo=ansible&logoColor=white)

</div>

---

## ✨ Highlights

- **One source of truth.** [`config/lab.yml`](config/lab.yml) declares the segments, the gateway and every lab's VMs. [`ansible/inventory/hosts.yml`](ansible/inventory/hosts.yml) holds every address. OpenTofu and Ansible both read them, so nothing is written twice.
- **VirtualBox OVAs in, Proxmox VMs out.** `make unpack` verifies an OVA against its manifest and reads its OVF. Then OpenTofu uploads the disks and builds the VM: SATA disks and an e1000 NIC, the hardware VirtualBox guests already have drivers for.
- **Isolated lab segments across nodes.** An SDN zone (VLAN or VXLAN) with `pam`, `devops`, `cyber` and `obs` vnets. A tiny gateway container gives them DHCP and DNS and enforces a firewall policy. `cyber` is isolated: its guests get a DHCP lease and nothing else, no route in or out.
- **Logs and metrics in 4 GB.** WALLIX's audit trail and the journals of the nodes, the gateway and the DevOps VMs go over syslog into Loki, and Proxmox's own metrics over OTLP into Prometheus, with Grafana on top. The gateway lets the lab nets reach only the collector's ports.
- **Remote by default.** `make lab` starts, stops, snapshots and rolls back whole labs over the Proxmox API. Tailscale reaches the nodes from anywhere without opening a port.
- **A console UI.** `make tui` shows nodes, labs, guests and the lab's apps live. It can start, stop, snapshot and roll back, check each service, open web UIs and SSH, and run any `make` workflow. It's Textual, locked with uv, and tested in CI.
- **The Macs are part of the repo.** [`mac/`](mac/README.md) sets up both: Brewfiles for each Mac, and `macos.sh` for firewall, Touch ID for sudo, updates, and key-only SSH plus no sleep on the Mac mini. Its guide covers local VMs, containers and LLMs, PAM tooling, hardening, and using both Macs together.
- **No secrets in git.** The API token lives in `~/.config/lab/` (0600). The Tailscale key is read from the environment. OVAs and disks are git-ignored.
- **Checked, not guessed.** Specs and commands come from Beelink, Intel, Proxmox, Tailscale and provider sources, linked in the docs. Anything unverified (like the S13 Pro's specs) is marked as unverified.
- **CI on every push.** shellcheck, yamllint, Ansible syntax, ansible-lint at its strictest (`production`) profile, `tofu validate` against the provider's real schema, an offline `tofu plan` that runs every check on `config/lab.yml`, and the console UI's tests, all without touching the cluster. Actions are pinned by commit SHA and kept current by Dependabot.

## 🗺️ Architecture

```mermaid
flowchart TB
  neo["💻 MacBook Neo<br/>client · 8 GB"]

  subgraph mac["🖥️ Mac mini M4 · control node · 16 GB"]
    yml["config/lab.yml<br/>+ inventory"]
    tofu["OpenTofu<br/>bpg/proxmox"]
    ans["Ansible"]
    ctl["make lab<br/>(API)"]
    yml --> tofu
    yml --> ans
  end

  subgraph cluster["Proxmox VE 9 cluster"]
    pve1["pve1 · S12 Pro<br/>N100 · 16 GB"]
    pve2["pve2 · S12 Pro<br/>N100 · 16 GB"]
    pve3["pve3 · S13 Pro<br/>(later)"]
    subgraph sdn["SDN zone 'lab'"]
      pam["pam · 10.10.10.0/24"]
      devops["devops · 10.10.20.0/24"]
      cyber["cyber · 10.10.30.0/24, isolated"]
      obsnet["obs · 10.10.40.0/24"]
    end
    labgw["labgw<br/>dnsmasq + nftables"]
    wallix["WALLIX lab<br/>(from its OVAs)"]
    obsvm["obs<br/>Loki, Prometheus, Grafana"]
    labgw --- pam --- wallix
    labgw --- obsnet --- obsvm
  end

  neo -- "SSH: make, make tui" --> mac
  tofu -- "API token" --> cluster
  ctl -- "API token" --> cluster
  ans -- "SSH" --> pve1
  ans -- "SSH" --> pve2
  ans -- "SSH" --> labgw
  lan(("🏠 Home LAN")) --- pve1
  lan --- pve2
  lan --- labgw
  lan -.- pve3
```

| Layer | Tool | Owns |
|---|---|---|
| Declaration | YAML | the lab: segments, pools, gateway, guests, addresses |
| Nodes | Ansible `pve_base` | repos, upgrades, ZFS ARC, kernel modules, SSH, routes |
| Cluster prerequisites | Ansible `pve_iac` | `terraform@pve`, its role and API token, `import` storage |
| Proxmox objects | OpenTofu | SDN zone and vnets, pools, gateway container, disk uploads, VMs |
| Inside the gateway | Ansible `lab_gateway` | DHCP/DNS (dnsmasq), routing policy (nftables) |
| Observability | OpenTofu + Ansible `observability`, `log_forward` | the `obs` VM: Alloy, Loki, Prometheus, Grafana; Proxmox's metric push; the hosts' journals over syslog |
| Remote access | Ansible `tailscale` | tailnet membership, subnet routes |
| Operations | `scripts/` | OVA unpacking, Kali's image, lab power and snapshots, pushing the k3s stack to the forge |
| The Macs | `mac/` Brewfiles and `macos.sh`; Ansible `control_node` | apps and macOS settings on both Macs; the Mac mini's `ssh pve1`/`labgw`/`obs` names |

## 🚀 Quick start

On each Mac, once ([mac/](mac/README.md#-quick-start) has the checklist):

```sh
git clone https://github.com/morandeirachema/Lab.git ~/code/Lab && cd ~/code/Lab
brew bundle --file=mac/Brewfile        # both Macs: apps and CLI tools
brew bundle --file=mac/Brewfile.mini   # the Mac mini only: VMs, containers, local LLMs
mac/macos.sh --dry-run                 # preview the recommended macOS settings
mac/macos.sh                           # apply them, then log out and back in
```

On the Mac mini, the control node:

```sh
make tools                     # the lab's tools from the root Brewfile (Homebrew)
make control                   # ssh pve1, ssh labgw, ssh obs: names from the inventory
make check                     # validate everything offline
```

Then, for a fresh cluster ([full walkthrough](docs/05-iac-workflow.md)):

```sh
ssh-copy-id pve1; ssh-copy-id pve2   # once per node
make ping && make nodes        # baseline every node                (docs/03)
#   form the cluster by hand:  pvecm create / pvecm add             (docs/04)
make qdevice                   # third quorum vote while there are two nodes
make iac                       # API user, role, token, cluster CA → ~/.config/lab/
make unpack OVA=~/path/to/<wallix-appliance>.ova   # each OVA   (docs/06)
make kali                      # the cyber range's attacker VM      (docs/11)
ssh-add && make init && make plan   # read the plan
make apply                     # SDN, pools, gateway, obs, lab VMs
make gateway                   # DHCP + firewall inside the gateway
export GRAFANA_ADMIN_PASSWORD=… && make obs   # logs + metrics + Grafana  (docs/10)
#   then observability.metrics_push: true in config/lab.yml, and make apply again
make logs                      # the nodes', labgw's and DevOps VMs' journals → obs
make lab LAB=wallix CMD=start
```

Every step that stays manual is listed with its reason in
[docs/05](docs/05-iac-workflow.md#still-manual-and-why), and placed in the full order there.

## 🎛️ Day to day

| You want to… | Run |
|---|---|
| Work from the MacBook Neo | `ssh macmini`, then `cd ~/code/Lab` and any `make` target ([docs/09](docs/09-nas-and-control-node.md#from-the-macbook-neo)) |
| See everything, live | `make tui`: nodes, labs, guests, apps, workflows ([docs/07](docs/07-remote-management.md#the-console-ui-make-tui)) |
| See a lab | `make lab LAB=wallix CMD=status` |
| Start / stop it (boot order = VMID order) | `make lab LAB=wallix CMD=start` · `CMD=stop` |
| Save a clean state | `make lab LAB=wallix CMD=snapshot NAME=baseline` |
| Reset after an exercise | `make lab LAB=wallix CMD=rollback NAME=baseline` |
| Add a VM from an OVA | `make unpack OVA=…`, paste the entry into `config/lab.yml`, `make apply` |
| Change anything | edit `config/lab.yml`, then `make plan` and `make apply` |
| Reach it from outside home | `make remote` (Tailscale), see [docs/07](docs/07-remote-management.md) |

## 🧱 Hardware

| Node | Model | CPU | RAM | Network | Status |
|---|---|---|---|---|---|
| `pve1` | Beelink Mini S12 Pro | Intel N100 · 4C/4T | 16 GB (the maximum) | 1 × 1 GbE | ✅ in service |
| `pve2` | Beelink Mini S12 Pro | Intel N100 · 4C/4T | 16 GB (the maximum) | 1 × 1 GbE | ✅ in service |
| `pve3` | Beelink Mini S13 Pro | Intel N150 · 4C/4T | verify on arrival | verify on arrival | 🔜 later |

Around the cluster: a **Synology DS224+** for NFS storage and backups
([docs/09](docs/09-nas-and-control-node.md)), and two Macs:

| Mac | Chip | RAM | Role |
|---|---|---|---|
| **Mac mini M4** | Apple M4 · 10-core CPU | 16 GB | always-on control node (`make`, `make tui`), QDevice host; local VMs, containers and LLMs |
| **MacBook Neo** | Apple A18 Pro · 6-core CPU | 8 GB | portable client: SSH to the Mac mini, RDP, web consoles |

"The Mac" in the docs is whichever one runs `make`: normally the Mac mini. Their setup lives in
[`mac/`](mac/README.md).

Beelink and Intel both state 16 GB as the maximum, so the lab is planned within that.
Sources and BIOS settings are in [docs/01](docs/01-hardware.md).

## 🧪 Labs

| Lab | Segment | Guests | Status | Certifications it serves |
|---|---|---|---|---|
| **WALLIX** | `pam` (no internet) | the WALLIX OVAs, imported with `make unpack` | 🟢 in code | WALLIX WCE-P |
| **DevOps** | `devops` (internet) | k3s on two cloud-image VMs, Forgejo with an Actions runner (`make devops`), whose CI deploys Prometheus and Grafana into k3s (`make stack`) | 🟢 in code | practice; none in the plan (CKS dropped) |
| **Cyber range** | `cyber` (isolated) | Kali from its signed QEMU image (`make kali`), vulnerable targets via `make unpack` | 🟢 in code | CEH |

Details are in [docs/06](docs/06-wallix-lab.md), [docs/11](docs/11-cyber-range.md), [docs/13](docs/13-devops-lab.md) and [docs/08](docs/08-roadmap.md). [docs/12](docs/12-cissp-projects.md) turns the lab into eight CISSP projects, one per domain.

## 📚 Documentation

| # | Doc | What's inside |
|---|---|---|
| 01 | [Hardware](docs/01-hardware.md) | verified specs, the 16 GB-per-node budget, BIOS settings |
| 02 | [Network](docs/02-network.md) | address plan, VLAN vs VXLAN, gateway policy, reaching the lab from the Mac |
| 03 | [Install](docs/03-install.md) | Proxmox VE on each node, first contact from the Mac |
| 04 | [Cluster](docs/04-cluster.md) | forming it, two-node quorum, adding pve3 |
| 05 | [IaC workflow](docs/05-iac-workflow.md) | what declares what, the order, state and secrets, known limits |
| 06 | [WALLIX lab](docs/06-wallix-lab.md) | from the WALLIX OVAs to a baseline you can reset |
| 07 | [Remote management](docs/07-remote-management.md) | LAN, Tailscale, TLS trust, Wake-on-LAN, hardening |
| 08 | [Roadmap](docs/08-roadmap.md) | phases, mapped to the certification plan |
| 09 | [NAS and control node](docs/09-nas-and-control-node.md) | creating the DS224+ volume, share and NFS rules; backups; the QDevice; the Mac mini as control node |
| 10 | [Observability](docs/10-observability.md) | SIEM-lite in 4 GB: WALLIX syslog and Proxmox metrics into Loki, Prometheus and Grafana |
| 11 | [Cyber range](docs/11-cyber-range.md) | the isolated range for CEH: Kali, targets, rules of engagement, the isolation test, CEH v13 modules |
| 12 | [CISSP projects](docs/12-cissp-projects.md) | one project per CISSP domain, built on the lab's own controls |
| 13 | [DevOps lab](docs/13-devops-lab.md) | k3s and Forgejo with CI on cloud-image VMs, from checked release binaries; CI deploys a Prometheus and Grafana stack into k3s |
| 14 | [Local LLM](docs/14-local-llm.md) | Qwen3.5-9B under Ollama on the Mac mini: memory budget, setup, reading the lab's logs locally, where it fits next to Claude Code and Antigravity |
| 🍎 | [The two Macs](mac/README.md) | setup and macOS settings, shortcuts, free apps, local VMs, containers and LLMs, hardening, using both together |

## 📁 Repository map

```
config/lab.yml            the lab, declared once
ansible/
  inventory/              hosts and addresses (read by OpenTofu too)
  playbooks/              pve-postinstall · pve-iac · lab-gateway · observability · log-forward · devops · qdevice · remote-access · control-node
  roles/                  pve_base · pve_iac · lab_gateway · observability · log_forward · k3s · forgejo · debian_autoupdates · qnetd · tailscale · control_node
terraform/                provider · sdn · pools · gateway · observability · vms · cloud_vms · nas (bpg/proxmox, locked)
scripts/
  ova-unpack.sh           OVA → verified disks + the lab.yml entry
  kali-fetch.sh           Kali's QEMU image → signature-checked disk + the lab.yml entry
  lab-ctl.sh              lab power and snapshots over the Proxmox API
  stack-push.sh           k8s/monitoring → the forge's repository (git subtree)
k8s/monitoring/           Prometheus + Grafana for k3s, and the forge workflow that deploys them
tui/                      make tui: the console UI (Textual, uv.lock) and its tests
docs/                     01–14, read 01–05 in order the first time
mac/                      the two Macs' own setup: Brewfiles, macos.sh, the local model's Modelfile and a guide (its own README)
Makefile                  the entry point: `make` lists everything
.github/workflows/        offline checks on every push
```

## 🔎 Status

> [!IMPORTANT]
> **Validated offline, not yet applied to the hardware.** CI passes on every push. Each
> piece has also been exercised without a cluster:
> - the scripts, against stubbed Proxmox APIs, under macOS's bash 3.2;
> - `tofu plan` with no cluster behind it;
> - the gateway templates, rendered for a minimal and a full config.
>
> Expect small fixes on first contact with the real nodes. [docs/05](docs/05-iac-workflow.md#known-limits-of-the-code) lists the known limits.

## 🧭 Principles

1. **Declare, don't click.** If it can be code, it is code. The few manual steps are listed with the reason ([docs/05](docs/05-iac-workflow.md#still-manual-and-why)).
2. **One place per fact.** Values live in `config/lab.yml` or the inventory, nowhere else.
3. **Least surprise for the cluster.** Node changes roll one node at a time, VMs are created stopped, and OpenTofu ignores power state, so `make plan` never shows a running lab as drift to undo.
4. **Isolation first.** Lab nets cannot reach the home LAN, and the cyber range reaches nothing but a DHCP lease.
5. **Say where facts come from.** Sources are linked; anything unverified says so.
