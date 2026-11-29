#!/usr/bin/env bash

set -Eeuo pipefail

DOTFILES_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
TARGET_DIR="$HOME"

PACKAGES=(
    zsh
    git
    tmux
    scripts
    ssh
)

DRY_RUN=false
DELETE=false

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
RESET='\033[0m'

info() {
    echo -e "${GREEN}[INFO]${RESET} $*"
}

warn() {
    echo -e "${YELLOW}[WARN]${RESET} $*"
}

error() {
    echo -e "${RED}[ERROR]${RESET} $*" >&2
}

usage() {
    cat <<EOF
Dotfiles installer

Usage:
  ./install.sh [options] [packages...]

Options:
  -n, --dry-run    Preview changes
  -D, --delete     Remove deployed symlinks
  -l, --list       List available packages
  -h, --help       Show help

Examples:
  ./install.sh
  ./install.sh zsh
  ./install.sh zsh git tmux
  ./install.sh --dry-run
  ./install.sh --delete zsh
EOF
}

install_dependencies() {
    local missing=()

    command -v git >/dev/null 2>&1 || missing+=(git)
    command -v stow >/dev/null 2>&1 || missing+=(stow)

    if [[ ${#missing[@]} -eq 0 ]]; then
        info "Git and GNU Stow are already installed."
        return
    fi

    warn "Missing dependencies: ${missing[*]}"

    if [[ "$DRY_RUN" == true ]]; then
        warn "Dry-run: skipping dependency installation."
        return
    fi

    local manager=""
    local packages=()

    if command -v pacman >/dev/null 2>&1; then
        manager="pacman"
        packages=(git stow)

    elif command -v apt-get >/dev/null 2>&1; then
        manager="apt"
        packages=(git stow)

    elif command -v dnf >/dev/null 2>&1; then
        manager="dnf"
        packages=(git stow)

    elif command -v zypper >/dev/null 2>&1; then
        manager="zypper"
        packages=(git stow)

    elif command -v apk >/dev/null 2>&1; then
        manager="apk"
        packages=(git stow)

    elif command -v brew >/dev/null 2>&1; then
        manager="brew"
        packages=(git stow)

    else
        error "Unsupported package manager."
        exit 1
    fi

    info "Installing dependencies using $manager..."

    local -a install_cmd=()

    case "$manager" in
        pacman)
            install_cmd=(pacman -S --needed --noconfirm "${packages[@]}")
            ;;
        apt)
            install_cmd=(apt-get update)
            ;;
        dnf)
            install_cmd=(dnf install -y "${packages[@]}")
            ;;
        zypper)
            install_cmd=(zypper --non-interactive install "${packages[@]}")
            ;;
        apk)
            install_cmd=(apk add "${packages[@]}")
            ;;
        brew)
            install_cmd=(brew install "${packages[@]}")
            ;;
    esac

    if [[ "$manager" == "apt" ]]; then
        run_privileged "${install_cmd[@]}"
        run_privileged apt-get install -y "${packages[@]}"
    elif [[ "$manager" == "brew" ]]; then
        "${install_cmd[@]}"
    else
        run_privileged "${install_cmd[@]}"
    fi

    command -v git >/dev/null 2>&1 || {
        error "Git installation failed."
        exit 1
    }

    command -v stow >/dev/null 2>&1 || {
        error "GNU Stow installation failed."
        exit 1
    }

    info "Dependencies installed successfully."
}

run_privileged() {
    if [[ "$EUID" -eq 0 ]]; then
        "$@"
    elif command -v sudo >/dev/null 2>&1; then
        sudo "$@"
    else
        error "Root privileges or sudo are required."
        return 1
    fi
}

list_packages() {
    info "Available packages:"

    for package in "${PACKAGES[@]}"; do
        if [[ -d "$DOTFILES_DIR/$package" ]]; then
            echo "  ✓ $package"
        else
            echo "  ✗ $package (missing)"
        fi
    done
}

manage_package() {
    local package="$1"

    local found=false

    for available in "${PACKAGES[@]}"; do
        [[ "$available" == "$package" ]] && found=true
    done

    if [[ "$found" == false ]]; then
        error "Unknown package: $package"
        return 1
    fi

    if [[ ! -d "$DOTFILES_DIR/$package" ]]; then
        error "Package directory not found: $package"
        return 1
    fi

    local -a stow_args=(
        "--dir=$DOTFILES_DIR"
        "--target=$TARGET_DIR"
        "--verbose"
    )

    if [[ "$DRY_RUN" == true ]]; then
        stow_args+=(--simulate)
    fi

    if [[ "$DELETE" == true ]]; then
        info "Removing $package..."
        stow_args+=(--delete)
    else
        info "Installing $package..."
    fi

    stow "${stow_args[@]}" "$package"

    if [[ "$DELETE" == true ]]; then
        info "$package removed."
    else
        info "$package installed."
    fi
}

main() {
    local -a selected_packages=()

    while [[ $# -gt 0 ]]; do
        case "$1" in
            -n|--dry-run)
                DRY_RUN=true
                ;;
            -D|--delete)
                DELETE=true
                ;;
            -l|--list)
                list_packages
                exit 0
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            -*)
                error "Unknown option: $1"
                usage
                exit 1
                ;;
            *)
                selected_packages+=("$1")
                ;;
        esac
        shift
    done

    if [[ ${#selected_packages[@]} -eq 0 ]]; then
        selected_packages=("${PACKAGES[@]}")
    fi

    info "Dotfiles: $DOTFILES_DIR"
    info "Target: $TARGET_DIR"

    install_dependencies

    local failed=0

    for package in "${selected_packages[@]}"; do
        echo

        if ! manage_package "$package"; then
            ((failed += 1))
        fi
    done

    echo
    echo "=========================================="

    if (( failed > 0 )); then
        error "$failed package(s) failed."
        exit 1
    fi

    info "Dotfiles installation completed!"
}

main "$@"
