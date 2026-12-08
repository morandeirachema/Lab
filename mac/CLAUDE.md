# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Purpose

Carpeta `mac/` del repo Lab (antes el repo independiente `morandeirachema/mac`, fusionado con su historial): la configuración de las dos máquinas del usuario (MacBook Neo y Mac mini M4). Lab se clona en ambas en `~/code/Lab`. Esta carpeta no tiene build/tests propios; el `CLAUDE.md` de la raíz rige el resto del repo (commits, "no fabrications", `make check`).

- `Brewfile` de esta carpeta: apps personales de ambos Macs. El `Brewfile` de la raíz (`make tools`) es solo lo que necesita el nodo de control para el lab: no mezclarlos.
- `README.md`: guía de los dos Macs (atajos, apps gratuitas, virtualización, contenedores, LLMs locales, laboratorio PAM, hardening, uso conjunto). En inglés.
- `Brewfile`: apps y CLI para ambos Macs. `Brewfile.mini`: extras del Mac mini (VMs, contenedores, LLMs, CLIs del lab PAM). `Brewfile.games`: juegos gratuitos offline (opcional). Instalar con `brew bundle --file=<archivo>`.
- `ollama/Modelfile`: el modelo local `lab-qwen` (Qwen3.5-9B, contexto 64k) del Mac mini; `docs/14-local-llm.md` explica los valores.
- `macos.sh`: ajustes recomendados de macOS (`defaults`, firewall, Touch ID para sudo, actualizaciones, `pmset` y SSH solo con claves en el mini). Detecta el Mac por modelo (`--neo`/`--mini` para forzar), idempotente, `--dry-run` para previsualizar. Evitar ajustes que requieran Full Disk Access (Safari, Mail, TextEdit, `systemsetup`). Si se cambia, actualizar la tabla de la sección "Recommended settings" del README.
- Antes de añadir un cask, comprobar que no está deshabilitado: desde el 1-sep-2026 Homebrew deshabilita los casks que no pasan Gatekeeper (`brew info --json=v2 --cask <x>` → `disabled`).
- La configuración de shell (zsh, starship, tmux, nvim, fzf, jq, pass…) vive en el repo de dotfiles https://github.com/morandeirachema/zsh (`~/code/console`): no duplicarla aquí.

## Entorno de la máquina

- MacBook Neo: Apple A18 Pro, 8 GB. Mac mini M4: 16 GB (servidor de laboratorio).
- macOS 27 (Apple Silicon, `arm64`), shell `zsh`.
- Homebrew instalado en `/opt/homebrew/bin/brew`: usarlo para instalar herramientas (`brew install …`, apps con `brew install --cask …`).
- No hay instalados por defecto `ffmpeg`, `mpv` ni `iina` (VLC sí).
- Varios casks se renombraron: usar `docker-desktop`, `tailscale-app`, `wireshark-app`, `ollama-app`. VMware Fusion ya no está en Homebrew.
