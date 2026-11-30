#!/usr/bin/env bash

set -Eeuo pipefail

TARGET_USER="${SUDO_USER:-$USER}"
TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
DOTFILES_REPO="${DOTFILES_REPO:-https://github.com/Shanu7002/dotfiles.git}"
DOTFILES_DIR="$TARGET_HOME/dotfiles"
NODE_HOSTNAME="${NODE_HOSTNAME:-}"
TAILSCALE_AUTHKEY="${TAILSCALE_AUTHKEY:-}"
ALLOW_LAN_SSH="${ALLOW_LAN_SSH:-true}"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
RESET='\033[0m'

info()  { echo -e "${GREEN}[INFO]${RESET} $*"; }
warn()  { echo -e "${YELLOW}[WARN]${RESET} $*"; }
error() { echo -e "${RED}[ERROR]${RESET} $*" >&2; }

require_root() {
    if [[ "$EUID" -ne 0 ]]; then
        error "Run this script with sudo: sudo bash $0"
        exit 1
    fi
    if [[ "$TARGET_USER" == "root" || -z "$TARGET_HOME" ]]; then
        error "Do not run directly as root; use an administrative user with sudo."
        exit 1
    fi
}

configure_hostname() {
    if [[ -n "$NODE_HOSTNAME" ]]; then
        local current_hn
        current_hn="$(hostname)"
        if [[ "$current_hn" != "$NODE_HOSTNAME" ]]; then
            info "Setting hostname to '$NODE_HOSTNAME'..."
            hostnamectl set-hostname "$NODE_HOSTNAME"
        fi
    fi
}

install_base_packages() {
    info "Updating APT package indexes and installing base dependencies..."
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq
    apt-get install -y -qq \
        ca-certificates \
        curl \
        gnupg \
        lsb-release \
        apt-transport-https \
        software-properties-common \
        git \
        stow \
        zsh \
        jq \
        ufw \
        htop \
        ncdu \
        net-tools \
        openssh-server
}

disable_sleep_and_lid_suspend() {
    info "Disabling power saving and lid-close suspension (headless server mode)..."
    local logind_conf="/etc/systemd/logind.conf"
    local changed=false

    declare -A settings=(
        ["HandleLidSwitch"]="ignore"
        ["HandleLidSwitchExternalPower"]="ignore"
        ["HandleLidSwitchDocked"]="ignore"
        ["IdleAction"]="ignore"
    )

    for key in "${!settings[@]}"; do
        local val="${settings[$key]}"
        if grep -qE "^${key}=${val}$" "$logind_conf"; then
            continue
        elif grep -qE "^#?${key}=" "$logind_conf"; then
            sed -i "s/^#\?${key}=.*/${key}=${val}/" "$logind_conf"
            changed=true
        else
            echo "${key}=${val}" >> "$logind_conf"
            changed=true
        fi
    done

    systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target >/dev/null 2>&1 || true

    if [[ "$changed" == true ]]; then
        systemctl restart systemd-logind
        info "Lid and power management settings applied to systemd-logind."
    else
        info "Power management policies are already configured."
    fi
}

install_docker_engine() {
    if command -v docker >/dev/null 2>&1; then
        info "Docker Engine is already installed ($(docker --version))."
    else
        info "Installing the official Docker Engine..."
        install -m 0755 -d /etc/apt/keyrings
        curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor --yes -o /etc/apt/keyrings/docker.gpg
        chmod a+r /etc/apt/keyrings/docker.gpg

        local arch codename
        arch="$(dpkg --print-architecture)"
        codename="$(. /etc/os-release && echo "$VERSION_CODENAME")"

        echo "deb [arch=${arch} signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu ${codename} stable" \
            > /etc/apt/sources.list.d/docker.list

        apt-get update -qq
        apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
    fi

    systemctl enable --now docker
    if ! id -nG "$TARGET_USER" | grep -qw docker; then
        usermod -aG docker "$TARGET_USER"
        info "User '$TARGET_USER' added to the docker group."
    fi
}

install_tailscale() {
    if command -v tailscale >/dev/null 2>&1; then
        info "Tailscale is already installed ($(tailscale version | head -n 1))."
    else
        info "Installing Tailscale..."
        curl -fsSL https://tailscale.com/install.sh | sh
    fi

    systemctl enable --now tailscaled

    if ! tailscale status >/dev/null 2>&1; then
        if [[ -n "$TAILSCALE_AUTHKEY" ]]; then
            info "Authenticating node with the Tailscale network using an auth key..."
            tailscale up --authkey="$TAILSCALE_AUTHKEY" --ssh
        else
            warn "Tailscale is installed but not yet authenticated. Run 'sudo tailscale up' when finished."
        fi
    else
        info "Tailscale is already connected (IP: $(tailscale ip -4 2>/dev/null || echo 'pending'))."
    fi
}

configure_ufw() {
    info "Configuring default firewall rules (UFW)..."
    ufw default deny incoming >/dev/null
    ufw default allow outgoing >/dev/null

    # Allow all incoming traffic from the Tailscale VPN interface
    ufw allow in on tailscale0 comment 'Allow Tailscale mesh traffic' >/dev/null

    if [[ "$ALLOW_LAN_SSH" == "true" ]]; then
        ufw allow 22/tcp comment 'Allow SSH on LAN/Initial bootstrap' >/dev/null
    else
        ufw delete allow 22/tcp >/dev/null 2>&1 || true
    fi

    ufw --force enable >/dev/null
    info "UFW firewall is enabled."
}

provision_user_dotfiles() {
    info "Provisioning dotfiles and Zsh environment for '$TARGET_USER'..."
    if [[ ! -d "$DOTFILES_DIR/.git" ]]; then
        sudo -u "$TARGET_USER" git clone "$DOTFILES_REPO" "$DOTFILES_DIR"
    else
        sudo -u "$TARGET_USER" git -C "$DOTFILES_DIR" pull --ff-only || warn "Could not update dotfiles using git pull."
    fi

    chmod +x "$DOTFILES_DIR/install.sh"
    sudo -u "$TARGET_USER" env HOME="$TARGET_HOME" USER="$TARGET_USER" ZSH_PROFILE="homelab" \
        bash "$DOTFILES_DIR/install.sh"
}

main() {
    require_root
    info "Starting worker node bootstrap (target user: $TARGET_USER)..."

    configure_hostname
    install_base_packages
    disable_sleep_and_lid_suspend
    install_docker_engine
    install_tailscale
    configure_ufw
    provision_user_dotfiles

    echo
    echo "=========================================="
    info "Worker node bootstrap completed successfully!"
    info "Tailscale IPv4: $(tailscale ip -4 2>/dev/null || echo 'waiting for sudo tailscale up')"
    info "Restart your SSH session to load Zsh, Powerlevel10k, and the docker group."
}

main "$@"
