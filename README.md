# Zsh Dotfiles

Personal Zsh configuration for managing shell environments across workstations, homelab servers, and remote machines.

## Structure

- `core/` – Shared shell configuration.
- `environments/` – Environment-specific configurations.
- `languages/` – Optional language runtime configurations.
- `local/` – Machine-specific, untracked configurations.

## Requirements

- Zsh
- Oh My Zsh
- Optional dependencies depend on the selected environment.

## Installation

Clone the repository:

\`\`\`bash
git clone git@github.com:Shanu7002/dotfiles.git ~/zsh
\`\`\`

Set the actual `~/.zshrc`:

\`\`\`bash
echo 'source "$HOME/zsh/.zshrc"' > ~/.zshrc
\`\`\`

Select an environment in `~/.zshenv`:

\`\`\`bash
export ZSH_PROFILE="workstation"
\`\`\`

### Available profiles

- `workstation`
- `homelab`
- `server`

Reload:

\`\`\`bash
source ~/.zshrc
\`\`\`

## Language Modules

Language managers are loaded only by the `workstation` profile.

## Local Overrides

Machine-specific configurations can be placed in `local/zshrc.zsh`.

This directory is excluded from Git.
