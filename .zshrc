export DOTFILES="$HOME/zsh"
export ZSH="$HOME/.oh-my-zsh"
export ZSH_PROFILE="${ZSH_PROFILE:-workstation}"

# Powerlevel10k instant prompt
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Shared core
for file in "$DOTFILES"/core/*.zsh(N); do
  source "$file"
done

PROFILE="$DOTFILES/environments/$ZSH_PROFILE.zsh"

if [[ -r "$PROFILE" ]]; then
  source "$PROFILE"
else
  print "Warning: profile '$ZSH_PROFILE' not found"
fi

# Local machine overrides
[[ -r "$DOTFILES/local/zshrc.zsh" ]] && \
  source "$DOTFILES/local/zshrc.zsh"
