# Dotfiles

Personal configuration files for my workstation, homelab, and server environments.

Managed with Git and GNU Stow.

## Philosophy

- **Modular:** Each application has its own configuration package.
- **Portable:** Configurations are shared across different machines.
- **Environment-aware:** Different environments can load different configurations.
- **Minimal:** Only the tools required by each machine are installed and configured.
- **Version-controlled:** All shared configurations are maintained in Git.

## Repository Structure

| Directory  | Description                                    |
| ---------- | ---------------------------------------------- |
| `zsh/`     | Zsh shell configuration                        |
| `git/`     | Git settings, aliases, and global ignore rules |
| `nvim/`    | Neovim editor configuration                    |
| `tmux/`    | Terminal multiplexer configuration             |
| `scripts/` | Personal command-line utilities                |

## Requirements

- Git
- GNU Stow

Individual packages may have additional dependencies.

## Installation

Clone the repository:

```bash
git clone git@github.com:Shanu7002/dotfiles.git ~/dotfiles
cd ~/dotfiles
```

Make the installation script executable:

```bash
chmod +x install.sh
```

Install everything:

```bash
./install.sh
```

Install individual packages:

```bash
./install.sh zsh git tmux
```

## Packages

### Zsh

Modular Zsh configuration with:

- Shared core settings
- Environment-specific profiles
- Optional language runtimes
- Machine-specific overrides

Supported profiles:

- `workstation`
- `homelab`
- `server`

### Git

Shared Git configuration, aliases, and global ignore rules.

### Neovim

Neovim configuration, including editor options, plugins, keymaps, and language tooling.

### Tmux

Terminal session management, keybindings, status bar, and general preferences.

### Starship

Custom shell prompt configuration shared across supported shells.

### Scripts

Personal CLI utilities and automation scripts.

### VS Code

Editor preferences, settings, and keybindings.

## GNU Stow

Each directory is an independent Stow package.

Install:

```bash
stow zsh
stow git
stow nvim
```

Remove:

```bash
stow -D zsh
```

Reinstall:

```bash
stow -R zsh
```

Simulate:

```bash
stow -n -v zsh
```

## Machine-Specific Configuration

Machine-specific files should remain outside version control.

Use the `local/` directory inside relevant packages for personal overrides.

## Security

Never commit:

- SSH private keys
- API tokens
- Passwords
- Credentials
- Machine-specific secrets

Keep sensitive configuration outside this repository.

## License

Personal configuration repository. Use and adapt as needed.
