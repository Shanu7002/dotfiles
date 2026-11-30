export DOTFILES="$HOME/zsh"
export ZSH="$HOME/.oh-my-zsh"

# Local machine overrides
[[ -r "$DOTFILES/local/zshrc.zsh" ]] && source "$DOTFILES/local/zshrc.zsh"

export ZSH_PROFILE="${ZSH_PROFILE:-workstation}"

# Powerlevel10k instant prompt
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Shared core
for file in "$DOTFILES"/core/*.zsh(N); do
  source "$file"
done

# Environment profile (loads oh-my-zsh and ZSH_THEME)
PROFILE="$DOTFILES/environments/$ZSH_PROFILE.zsh"
if [[ -r "$PROFILE" ]]; then
  source "$PROFILE"
else
  print "Warning: profile '$ZSH_PROFILE' not found"
fi

# Powerlevel10k config (must load AFTER oh-my-zsh.sh)
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# Re-apply homelab node context after .p10k.zsh overrides
if [[ "$ZSH_PROFILE" == "homelab" ]]; then
  HOMELAB_IP=$(tailscale ip -4 2>/dev/null || hostname -I | awk '{print $1}')
  typeset -g POWERLEVEL9K_CONTEXT_TEMPLATE="%n@${HOMELAB_IP}"
  typeset -g POWERLEVEL9K_CONTEXT_REMOTE_TEMPLATE="%n@${HOMELAB_IP}"
  typeset -g POWERLEVEL9K_CONTEXT_ROOT_TEMPLATE="%n@${HOMELAB_IP}"
  typeset -g POWERLEVEL9K_CONTEXT_{DEFAULT,SUDO,REMOTE,REMOTE_SUDO}_CONTENT_EXPANSION="%n@${HOMELAB_IP}"
  if [[ ${POWERLEVEL9K_LEFT_PROMPT_ELEMENTS[(I)context]} -eq 0 ]]; then
    typeset -g POWERLEVEL9K_LEFT_PROMPT_ELEMENTS=(context "${POWERLEVEL9K_LEFT_PROMPT_ELEMENTS[@]}")
  fi
  p10k reload 2>/dev/null || true
fi
