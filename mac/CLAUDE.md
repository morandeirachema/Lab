# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Purpose

Repo de trabajo para las dos máquinas del usuario (MacBook Neo y Mac mini M4), clonado en ambas. No es un proyecto con build/tests.

- `README.md`: guía de los dos Macs (atajos, apps gratuitas, virtualización, contenedores, LLMs locales, laboratorio PAM, hardening, uso conjunto). En inglés.
- `Brewfile`: apps y CLI para ambos Macs. `Brewfile.mini`: extras del Mac mini (VMs, contenedores, LLMs, CLIs del lab PAM). Instalar con `brew bundle --file=<archivo>`.
- La configuración de shell (zsh, starship, tmux, nvim, fzf, jq, pass…) vive en el repo de dotfiles https://github.com/morandeirachema/zsh (`~/code/console`): no duplicarla aquí.

## Entorno de la máquina

- MacBook Neo: Apple A18 Pro, 8 GB. Mac mini M4: 16 GB (servidor de laboratorio).
- macOS 27 (Apple Silicon, `arm64`), shell `zsh`.
- Homebrew instalado en `/opt/homebrew/bin/brew`: usarlo para instalar herramientas (`brew install …`, apps con `brew install --cask …`).
- No hay instalados por defecto `ffmpeg`, `mpv` ni `iina` (VLC sí).
- Varios casks se renombraron: usar `docker-desktop`, `tailscale-app`, `wireshark-app`, `ollama-app`. VMware Fusion ya no está en Homebrew.
