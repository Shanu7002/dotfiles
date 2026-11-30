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

# Homelab node prompt context (usuario@ip-tailscale)
HOMELAB_IP=$(tailscale ip -4 2>/dev/null || hostname -I | awk '{print $1}')
typeset -g POWERLEVEL9K_CONTEXT_TEMPLATE="%n@${HOMELAB_IP}"
typeset -g POWERLEVEL9K_CONTEXT_REMOTE_TEMPLATE="%n@${HOMELAB_IP}"
typeset -g POWERLEVEL9K_CONTEXT_ROOT_TEMPLATE="%n@${HOMELAB_IP}"
typeset -g POWERLEVEL9K_CONTEXT_{DEFAULT,SUDO,REMOTE,REMOTE_SUDO}_CONTENT_EXPANSION="%n@${HOMELAB_IP}"

if [[ ${POWERLEVEL9K_LEFT_PROMPT_ELEMENTS[(I)context]} -eq 0 ]]; then
  typeset -g POWERLEVEL9K_LEFT_PROMPT_ELEMENTS=(context "${POWERLEVEL9K_LEFT_PROMPT_ELEMENTS[@]}")
fi
