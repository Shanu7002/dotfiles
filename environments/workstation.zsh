ZSH_THEME="powerlevel10k/powerlevel10k"
CASE_SENSITIVE="true"

plugins=(
  git
  zsh-autosuggestions
  zsh-completions
  fzf-tab
  zsh-syntax-highlighting
)

source "$ZSH/oh-my-zsh.sh"

# fzf-tab
zstyle ':fzf-tab:*' fzf-flags \
  '--height=50%' '--layout=reverse' '--border'

zstyle ':fzf-tab:complete:cd:*' fzf-preview \
  'ls -la --color=always $realpath'

# Languages
source "$DOTFILES/languages/go.zsh"
source "$DOTFILES/languages/node.zsh"
source "$DOTFILES/languages/dart.zsh"
source "$DOTFILES/languages/java.zsh"

# JetBrains
path+=("$HOME/.local/share/JetBrains/Toolbox/scripts")

alias idea="nohup idea >/dev/null 2>&1 &"
alias charm="nohup charm >/dev/null 2>&1 &"
alias goland="nohup goland >/dev/null 2>&1 &"
alias toolbox="nohup jetbrains-toolbox >/dev/null 2>&1 &"

# Navigation
alias proj="cd ~/repos/projects && clear"
alias uni="cd ~/repos/facul && clear"
alias uniProj="cd ~/repos/faculProjects && clear"
alias curso="cd ~/repos/curso.dev && clear"

# Powerlevel10k
[[ -r "$HOME/.p10k.zsh" ]] && source "$HOME/.p10k.zsh"
