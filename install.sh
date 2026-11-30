#!/usr/bin/env bash

set -Eeuo pipefail

DOTFILES_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
TARGET_DIR="$HOME"
BACKUP_DIR="$HOME/.dotfiles_backup/$(date +%Y%m%d_%H%M%S)"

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

info()  { echo -e "${GREEN}[INFO]${RESET} $*"; }
warn()  { echo -e "${YELLOW}[WARN]${RESET} $*"; }
error() { echo -e "${RED}[ERROR]${RESET} $*" >&2; }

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
EOF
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

normalize_repo_layout() {
    for dir in core environments languages tests; do
        if [[ -d "$DOTFILES_DIR/zsh/$dir" ]]; then
            mkdir -p "$DOTFILES_DIR/zsh/zsh"
            mv "$DOTFILES_DIR/zsh/$dir" "$DOTFILES_DIR/zsh/zsh/"
        fi
    done

    for item in config config.d; do
        if [[ -e "$DOTFILES_DIR/ssh/$item" ]]; then
            mkdir -p "$DOTFILES_DIR/ssh/.ssh"
            mv "$DOTFILES_DIR/ssh/$item" "$DOTFILES_DIR/ssh/.ssh/"
        fi
    done
}

install_dependencies() {
    local base_tools=(git stow zsh curl jq)
    local missing=()

    for tool in "${base_tools[@]}"; do
        command -v "$tool" >/dev/null 2>&1 || missing+=("$tool")
    done

    if [[ ${#missing[@]} -eq 0 ]]; then
        info "Base dependencies (${base_tools[*]}) already installed."
        return
    fi

    warn "Missing dependencies: ${missing[*]}"
    if [[ "$DRY_RUN" == true ]]; then
        warn "Dry-run: skipping dependency installation."
        return
    fi

    if command -v apt-get >/dev/null 2>&1; then
        run_privileged apt-get update
        run_privileged apt-get install -y "${missing[@]}"
    elif command -v pacman >/dev/null 2>&1; then
        run_privileged pacman -S --needed --noconfirm "${missing[@]}"
    elif command -v dnf >/dev/null 2>&1; then
        run_privileged dnf install -y "${missing[@]}"
    elif command -v brew >/dev/null 2>&1; then
        brew install "${missing[@]}"
    else
        error "Unsupported package manager."
        exit 1
    fi
}

setup_zsh_framework() {
    [[ "$DRY_RUN" == true || "$DELETE" == true ]] && return

    local zsh_path current_login_shell
    zsh_path="$(command -v zsh)"
    current_login_shell="$(getent passwd "$USER" | cut -d: -f7)"

    if [[ "$current_login_shell" != "$zsh_path" ]]; then
        info "Setting default login shell to $zsh_path for $USER..."
        if run_privileged chsh -s "$zsh_path" "$USER"; then
            info "Default login shell updated to $zsh_path."
        else
            warn "Could not update login shell automatically. Run: sudo chsh -s $zsh_path $USER"
        fi
    fi

    if [[ ! -d "$TARGET_DIR/.oh-my-zsh" ]]; then
        info "Installing Oh My Zsh..."
        RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c \
            "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
    fi

    local zsh_custom="${ZSH_CUSTOM:-$TARGET_DIR/.oh-my-zsh/custom}"
    declare -A repos=(
        ["$zsh_custom/themes/powerlevel10k"]="https://github.com/romkatv/powerlevel10k.git"
        ["$zsh_custom/plugins/zsh-autosuggestions"]="https://github.com/zsh-users/zsh-autosuggestions.git"
        ["$zsh_custom/plugins/zsh-syntax-highlighting"]="https://github.com/zsh-users/zsh-syntax-highlighting.git"
        ["$zsh_custom/plugins/zsh-completions"]="https://github.com/zsh-users/zsh-completions.git"
    )

    mkdir -p "$TARGET_DIR/zsh/local"
    if [[ -n "${ZSH_PROFILE:-}" || ! -f "$TARGET_DIR/zsh/local/zshrc.zsh" ]]; then
        echo "export ZSH_PROFILE=\"${ZSH_PROFILE:-workstation}\"" > "$TARGET_DIR/zsh/local/zshrc.zsh"
    fi

    for dest in "${!repos[@]}"; do
        if [[ ! -d "$dest" ]]; then
            info "Cloning $(basename "$dest")..."
            git clone --depth=1 "${repos[$dest]}" "$dest"
        fi
    done
}

backup_conflicts() {
    local package="$1"
    [[ "$DRY_RUN" == true || "$DELETE" == true ]] && return

    local pkg_dir="$DOTFILES_DIR/$package"
    while IFS= read -r -d '' src_file; do
        local rel_path="${src_file#"$pkg_dir"/}"
        local target_file="$TARGET_DIR/$rel_path"

        if [[ -e "$target_file" && ! -L "$target_file" ]]; then
            mkdir -p "$(dirname "$BACKUP_DIR/$rel_path")"
            mv "$target_file" "$BACKUP_DIR/$rel_path"
            warn "Backed up existing $rel_path -> $BACKUP_DIR/$rel_path"
        fi
    done < <(find "$pkg_dir" -type f -print0)
}

post_install_hooks() {
    local package="$1"
    [[ "$DRY_RUN" == true || "$DELETE" == true ]] && return

    case "$package" in
        ssh)
            chmod 700 "$TARGET_DIR/.ssh"
            chmod 700 "$TARGET_DIR/.ssh/config.d" 2>/dev/null || true
            chmod 600 "$TARGET_DIR/.ssh/config" 2>/dev/null || true
            chmod 600 "$TARGET_DIR/.ssh/config.d/"* 2>/dev/null || true
            info "Applied strict SSH permissions (700/600)."
            ;;
        scripts)
            chmod +x "$DOTFILES_DIR/scripts/.local/bin/"* 2>/dev/null || true
            ;;
    esac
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

    mkdir -p "$TARGET_DIR/.config" "$TARGET_DIR/.ssh/config.d" "$TARGET_DIR/.local/bin"

    if [[ "$package" == "zsh" ]]; then
        setup_zsh_framework
    fi

    backup_conflicts "$package"

    local -a stow_args=(
        "--dir=$DOTFILES_DIR"
        "--target=$TARGET_DIR"
        "--no-folding"
        "--verbose"
    )

    [[ "$DRY_RUN" == true ]] && stow_args+=(--simulate)
    [[ "$DELETE" == true ]] && stow_args+=(--delete)

    if [[ "$DELETE" == true ]]; then
        info "Removing $package..."
    else
        info "Installing $package..."
    fi

    if stow "${stow_args[@]}" "$package"; then
        post_install_hooks "$package"
        if [[ "$DELETE" == true ]]; then
            info "$package removed."
        else
            info "$package installed."
        fi
    else
        error "Failed to stow $package."
        return 1
    fi
}

main() {
    local -a selected_packages=()

    while [[ $# -gt 0 ]]; do
        case "$1" in
            -n|--dry-run) DRY_RUN=true ;;
            -D|--delete)  DELETE=true ;;
            -l|--list)    list_packages; exit 0 ;;
            -h|--help)    usage; exit 0 ;;
            -*)           error "Unknown option: $1"; usage; exit 1 ;;
            *)            selected_packages+=("$1") ;;
        esac
        shift
    done

    [[ ${#selected_packages[@]} -eq 0 ]] && selected_packages=("${PACKAGES[@]}")

    info "Dotfiles: $DOTFILES_DIR"
    info "Target: $TARGET_DIR"

    normalize_repo_layout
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