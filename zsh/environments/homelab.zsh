ZSH_THEME="powerlevel10k/powerlevel10k"
CASE_SENSITIVE="true"

plugins=(
  git
  zsh-autosuggestions
  zsh-completions
  zsh-syntax-highlighting
)

source "$ZSH/oh-my-zsh.sh"

# Shell
export EDITOR="vim"
export VISUAL="vim"

# Infrastructure
alias dc="docker compose"
alias dps="docker ps"
alias dpa="docker ps -a"
alias k="kubectl"
alias kgp="kubectl get pods"
alias kgs="kubectl get services"
alias kgn="kubectl get nodes"

# Navigation
alias reload="source ~/.zshrc"
