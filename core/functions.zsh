# SSH into a host and create a tmux session
ssh-node() {
  if [[ -z "$1" ]]; then
    echo "Usage: ssh-node <hostname> [session]"
    return 1
  fi

  local host="$1"
  local session="${2:-ops}"

  ssh -t "$host" "tmux new-session -A -s '$session'"
}
