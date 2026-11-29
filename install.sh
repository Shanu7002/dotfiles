#!/usr/bin/env bash

set -Eeuo pipefail

DOTFILES_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
TARGET_DIR="$HOME"

# Packages currently maintained in this repository
PACKAGES=(
    zsh
    git
    tmux
    scripts
)

# Options
DRY_RUN=false
DELETE=false

# Colors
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
  -n, --dry-run    Preview changes without applying them
  -D, --delete     Remove deployed symlinks
  -l, --list       List available packages
  -h, --help       Show this help

Examples:
  ./install.sh
  ./install.sh zsh
  ./install.sh zsh git tmux
  ./install.sh --dry-run
  ./install.sh --delete zsh
EOF
}

check_dependencies() {
    if ! command -v stow >/dev/null 2>&1; then
        error "GNU Stow is not installed."

        echo "Install it using:"
        echo "  Arch: sudo pacman -S stow"
        echo "  Debian/Ubuntu: sudo apt install stow"

        exit 1
    fi
}

list_packages() {
    echo "Available packages:"
    echo

    for package in "${PACKAGES[@]}"; do
        if [[ -d "$DOTFILES_DIR/$package" ]]; then
            echo "  ✓ $package"
        else
            echo "  ✗ $package (directory missing)"
        fi
    done
}

manage_package() {
    local package="$1"

    if [[ ! " ${PACKAGES[*]} " =~ " ${package} " ]]; then
        error "Unknown package: $package"
        return 1
    fi

    if [[ ! -d "$DOTFILES_DIR/$package" ]]; then
        error "Package directory not found: $package"
        return 1
    fi

    if [[ "$DELETE" == true ]]; then
        info "Removing $package..."
    else
        info "Installing $package..."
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
        stow_args+=(--delete)
    fi

    if stow "${stow_args[@]}" "$package"; then
        if [[ "$DELETE" == true ]]; then
            info "$package removed successfully."
        else
            info "$package installed successfully."
        fi
    else
        error "Failed to manage package: $package"
        return 1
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

    check_dependencies

    if [[ ${#selected_packages[@]} -eq 0 ]]; then
        selected_packages=("${PACKAGES[@]}")
    fi

    info "Dotfiles directory: $DOTFILES_DIR"
    info "Target directory: $TARGET_DIR"

    [[ "$DRY_RUN" == true ]] && warn "Running in dry-run mode."
    [[ "$DELETE" == true ]] && warn "Removing configurations."

    echo

    local failed=0

    for package in "${selected_packages[@]}"; do
        if ! manage_package "$package"; then
            ((failed += 1))
        fi
        echo
    done

    echo "=========================================="

    if (( failed > 0 )); then
        error "$failed package(s) failed."
        exit 1
    fi

    if [[ "$DRY_RUN" == true ]]; then
        info "Dry-run completed. No changes were made."
    elif [[ "$DELETE" == true ]]; then
        info "Uninstallation completed."
    else
        info "Installation completed successfully!"
    fi
}

main "$@"
