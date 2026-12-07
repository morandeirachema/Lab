#!/usr/bin/env bash
# Recommended macOS settings for the MacBook Neo and the Mac mini M4.
# Usage: ./macos.sh [--neo | --mini] [--dry-run]
# Detects the Mac by model name. Safe to run again. Log out and back in afterwards.

set -euo pipefail

role=""
dry=0
for arg in "$@"; do
  case "$arg" in
    --neo) role=neo ;;
    --mini) role=mini ;;
    -n | --dry-run) dry=1 ;;
    -h | --help) sed -n '2,4s/^# //p' "$0"; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

if [[ -z $role ]]; then
  model=$(system_profiler SPHardwareDataType 2>/dev/null | awk -F': ' '/Model Name/ {print $2}')
  case "$model" in
    "Mac mini"*) role=mini ;;
    MacBook*) role=neo ;;
    *) echo "Unknown model '$model': pass --neo or --mini" >&2; exit 2 ;;
  esac
fi

section() { printf '\n\033[1m▸ %s\033[0m\n' "$1"; }
note() { printf '  %s\n' "$*"; }

# Print the command in dry-run mode, run it otherwise.
run() {
  if ((dry)); then note "$*"; else "$@"; fi
}

# Write a root-owned config file only when its content changes.
write_root_file() {
  local path=$1 content=$2
  if [[ -f $path && "$(<"$path")" == "$content" ]]; then
    note "unchanged: $path"
  elif ((dry)); then
    note "write $path:"
    printf '%s\n' "$content" | sed 's/^/      /'
  else
    printf '%s\n' "$content" | sudo tee "$path" >/dev/null
    sudo chmod 644 "$path"
    note "wrote $path"
  fi
}

ssh_is_on() { nc -z -G 1 127.0.0.1 22 2>/dev/null; }

printf 'Applying settings for the \033[1m%s\033[0m%s\n' "$role" "$( ((dry)) && echo ' (dry run)')"

if ((!dry)); then
  # System Settings overwrites changes made while it is open.
  osascript -e 'if application "System Settings" is running then tell application "System Settings" to quit'
  sudo -v
  while true; do sudo -n true; sleep 50; kill -0 "$$" || exit; done 2>/dev/null &
fi

# ─── Security ────────────────────────────────────────────────────────────────
section "Security"
run sudo /usr/libexec/ApplicationFirewall/socketfilterfw --setglobalstate on
run sudo /usr/libexec/ApplicationFirewall/socketfilterfw --setstealthmode on
run sudo sysadminctl -guestAccount off
run defaults write com.apple.AdLib allowApplePersonalizedAdvertising -bool false

# Ask for the password as soon as the screen locks or the display sleeps.
if grep -qi immediate <<<"$(sysadminctl -screenLock status 2>&1)"; then
  note "unchanged: screen lock is immediate"
elif ((dry)); then
  note "sysadminctl -screenLock immediate -password -"
else
  note "sysadminctl needs your login password to change the screen lock:"
  sysadminctl -screenLock immediate -password -
fi

# Touch ID for sudo, also inside tmux (pam_reattach comes from the Brewfile).
# sudo_local survives macOS updates; sudo falls back to the password.
pam="# Managed by ~/code/Lab/mac/macos.sh: Touch ID for sudo"
if [[ -f /opt/homebrew/lib/pam/pam_reattach.so ]]; then
  pam+=$'\n''auth       optional       /opt/homebrew/lib/pam/pam_reattach.so ignore_ssh'
else
  note "pam_reattach not installed yet (brew bundle): Touch ID will not work inside tmux"
fi
pam+=$'\n''auth       sufficient     pam_tid.so'
write_root_file /etc/pam.d/sudo_local "$pam"

# ─── Updates ─────────────────────────────────────────────────────────────────
section "Updates"
su=/Library/Preferences/com.apple.SoftwareUpdate
run sudo defaults write "$su" AutomaticCheckEnabled -bool true
run sudo defaults write "$su" AutomaticDownload -bool true
run sudo defaults write "$su" CriticalUpdateInstall -bool true # security responses
run sudo defaults write "$su" ConfigDataInstall -bool true     # XProtect and system data
run sudo defaults write /Library/Preferences/com.apple.commerce AutoUpdate -bool true
if [[ $role == mini ]]; then
  # The lab server downloads macOS updates; you choose when it reboots.
  run sudo defaults write "$su" AutomaticallyInstallMacOSUpdates -bool false
else
  run sudo defaults write "$su" AutomaticallyInstallMacOSUpdates -bool true
fi

# ─── Finder ──────────────────────────────────────────────────────────────────
section "Finder"
run defaults write NSGlobalDomain AppleShowAllExtensions -bool true
run defaults write com.apple.finder ShowPathbar -bool true
run defaults write com.apple.finder ShowStatusBar -bool true
run defaults write com.apple.finder FXPreferredViewStyle -string Nlsv # list view
run defaults write com.apple.finder _FXSortFoldersFirst -bool true
run defaults write com.apple.finder FXDefaultSearchScope -string SCcf # search the current folder
run defaults write com.apple.finder FXRemoveOldTrashItems -bool true  # empty Trash after 30 days
run defaults write com.apple.finder NewWindowTarget -string PfHm
run defaults write com.apple.finder NewWindowTargetPath -string "file://$HOME/"
# No .DS_Store files on SMB shares (the mini) or USB drives.
run defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true
run defaults write com.apple.desktopservices DSDontWriteUSBStores -bool true
run chflags nohidden "$HOME/Library"

# ─── Dock, Spaces and windows ────────────────────────────────────────────────
section "Dock and windows"
if [[ $role == neo ]]; then
  run defaults write com.apple.dock autohide -bool true
  run defaults write com.apple.dock autohide-delay -float 0
fi
run defaults write com.apple.dock show-recents -bool false
run defaults write com.apple.dock minimize-to-application -bool true
run defaults write com.apple.dock mru-spaces -bool false # keep Spaces in a fixed order
run defaults write com.apple.WindowManager EnableStandardClickToShowDesktop -bool false

# ─── Keyboard and text ───────────────────────────────────────────────────────
section "Keyboard and text"
run defaults write NSGlobalDomain KeyRepeat -int 2         # fastest in System Settings
run defaults write NSGlobalDomain InitialKeyRepeat -int 15 # shortest in System Settings
# Smart quotes and dashes break commands pasted into a terminal.
run defaults write NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -bool false
run defaults write NSGlobalDomain NSAutomaticDashSubstitutionEnabled -bool false
run defaults write NSGlobalDomain NSAutomaticSpellingCorrectionEnabled -bool false
run defaults write NSGlobalDomain NSAutomaticCapitalizationEnabled -bool false
run defaults write NSGlobalDomain NSAutomaticPeriodSubstitutionEnabled -bool false
# Key repeat instead of the accent menu in VS Code (Vim keys); other apps keep it.
run defaults write com.microsoft.VSCode ApplePressAndHoldEnabled -bool false

# ─── Trackpad ────────────────────────────────────────────────────────────────
section "Trackpad"
run defaults write com.apple.AppleMultitouchTrackpad Clicking -bool true # tap to click
run defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true
run defaults -currentHost write NSGlobalDomain com.apple.mouse.tapBehavior -int 1

# ─── Screenshots ─────────────────────────────────────────────────────────────
section "Screenshots"
run mkdir -p "$HOME/Pictures/Screenshots"
run defaults write com.apple.screencapture location -string "$HOME/Pictures/Screenshots"
run defaults write com.apple.screencapture disable-shadow -bool true

# ─── Apps and dialogs ────────────────────────────────────────────────────────
section "Apps and dialogs"
run defaults write NSGlobalDomain NSDocumentSaveNewDocumentsToCloud -bool false # save to disk, not iCloud
run defaults write NSGlobalDomain NSNavPanelExpandedStateForSaveMode -bool true
run defaults write NSGlobalDomain NSNavPanelExpandedStateForSaveMode2 -bool true
run defaults write NSGlobalDomain PMPrintingExpandedStateForPrint -bool true
run defaults write NSGlobalDomain PMPrintingExpandedStateForPrint2 -bool true
run defaults write com.apple.DiskUtility SidebarShowAllDevices -bool true
run defaults write com.apple.TimeMachine DoNotOfferNewDisksForBackup -bool true
run defaults -currentHost write com.apple.ImageCapture disableHotPlug -bool true # Photos stays closed for iPhones

# ─── Mac mini: always-on lab server ──────────────────────────────────────────
if [[ $role == mini ]]; then
  section "Mac mini: power"
  run sudo pmset -a sleep 0 displaysleep 15 womp 1 autorestart 1

  section "Mac mini: SSH"
  if ! ssh_is_on; then
    note "Remote Login is off: System Settings › General › Sharing › Remote Login (only your user)."
  elif ! grep -qsE '(ssh-|ecdsa-|sk-)[a-z0-9@.-]+ AAAA' "$HOME/.ssh/authorized_keys"; then
    note "No key in ~/.ssh/authorized_keys: run ssh-copy-id from the Neo, then run this again."
  else
    # Files in sshd_config.d are read in name order and the first value wins,
    # so 010 overrides Apple's 100-macos.conf.
    hardening="# Managed by ~/code/Lab/mac/macos.sh: key-only SSH
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
MaxAuthTries 3
X11Forwarding no"
    write_root_file /etc/ssh/sshd_config.d/010-hardening.conf "$hardening"
    if ((!dry)) && ! sudo /usr/sbin/sshd -t; then
      sudo rm -f /etc/ssh/sshd_config.d/010-hardening.conf
      note "sshd rejected the config: removed it, SSH is unchanged."
    fi
  fi
fi

# ─── Apply ───────────────────────────────────────────────────────────────────
section "Apply"
run killall Finder Dock SystemUIServer || true

section "Status"
note "FileVault:   $(fdesetup status | head -1)"
note "Gatekeeper:  $(spctl --status 2>&1)"
note "SIP:         $(csrutil status | sed 's/.*status: //')"
note "Screen lock: $(sysadminctl -screenLock status 2>&1 | sed 's/.*screenLock //')"
if [[ $role == mini ]]; then
  note "SSH:         $(ssh_is_on && echo on || echo off)"
fi
printf '\nDone. Log out and back in so keyboard and trackpad changes take effect.\n'
