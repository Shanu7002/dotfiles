#!/usr/bin/env zsh

DOTFILES="$HOME/zsh"
ZSH_FRAMEWORK="$HOME/.oh-my-zsh"

errors=0

check() {
  if [[ -e "$2" ]]; then
    print "✓ $1"
  else
    print "✗ $1"
    (( errors++ ))
  fi
}

print "\n=== ZSH DOTFILES TESTS ===\n"

check "Dotfiles directory" "$DOTFILES"
check "Main configuration" "$DOTFILES/.zshrc"
check "Oh My Zsh framework" "$ZSH_FRAMEWORK/oh-my-zsh.sh"
check "Core configuration" "$DOTFILES/core"
check "Environment profiles" "$DOTFILES/environments"
check "Language modules" "$DOTFILES/languages"
check "Local directory" "$DOTFILES/local"

print "\n=== SYNTAX CHECK ===\n"

for file in "$DOTFILES"/.zshrc(N) "$DOTFILES"/**/*.zsh(N); do
  if zsh -n "$file" 2>/dev/null; then
    print "✓ $file"
  else
    print "✗ $file"
    (( errors++ ))
  fi
done

print "\n=== CURRENT ENVIRONMENT ===\n"

print "Profile: ${ZSH_PROFILE:-not set}"
print "Editor: ${EDITOR:-not set}"
print "DOTFILES: $DOTFILES"
print "Framework: $ZSH_FRAMEWORK"

print "\n=== RESULT ===\n"

if (( errors == 0 )); then
  print "✓ All checks passed!"
else
  print "✗ $errors check(s) failed."
fi

exit $(( errors > 0 ))
