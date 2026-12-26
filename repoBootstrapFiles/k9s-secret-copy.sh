#!/bin/bash
# k9s-secret-copy — copy one decoded key of a Kubernetes Secret to the clipboard.
#
# Called by the k9s `secret-copy` plugin (secret-copy.yaml) with the context,
# namespace and name of the selected Secret. Lists the Secret's keys (fzf when
# available, numbered menu otherwise) and copies the chosen value.
#
# The clipboard write is an OSC 52 escape sequence sent to the terminal, so it
# works without a display server: inside a devcontainer the VS Code integrated
# terminal forwards it to the clipboard of the machine running VS Code. The same
# applies to any OSC 52 capable terminal over SSH (iTerm2, kitty, WezTerm,
# Windows Terminal, ...). tmux needs `set -g allow-passthrough on`.
#
# The value never touches the screen, scrollback, argv or disk.
#
# Usage: k9s-secret-copy <context> <namespace> <secret> [kubeconfig]

set -uo pipefail

pause() {
  printf '\n%s' "Press any key to return to k9s..."
  read -rsn1 || true
}

fail() {
  printf '\n❌ %s\n' "$*" >&2
  pause
  exit 1
}

if [[ $# -lt 3 ]]; then
  echo "Usage: $(basename "$0") <context> <namespace> <secret> [kubeconfig]" >&2
  exit 1
fi

kube_context=$1
secret_ns=$2
secret_name=$3
if [[ -n ${4:-} ]]; then
  export KUBECONFIG=$4
fi

secret_json=$(kubectl --context "$kube_context" -n "$secret_ns" get secret "$secret_name" -o json) ||
  fail "Could not read secret ${secret_ns}/${secret_name}."

mapfile -t secret_keys < <(jq -r '.data // {} | keys[]' <<<"$secret_json")
if [[ ${#secret_keys[@]} -eq 0 ]]; then
  fail "Secret ${secret_ns}/${secret_name} has no data keys."
fi

if [[ ${#secret_keys[@]} -eq 1 ]]; then
  picked=${secret_keys[0]}
elif command -v fzf >/dev/null 2>&1; then
  picked=$(printf '%s\n' "${secret_keys[@]}" |
    fzf --height=~60% --reverse --no-multi \
      --prompt="${secret_ns}/${secret_name} > " \
      --header="Enter: copy decoded value  |  Esc: cancel") || exit 0
else
  echo "Copy which key of ${secret_ns}/${secret_name}? (q to cancel)"
  PS3="> "
  picked=
  select candidate in "${secret_keys[@]}"; do
    if [[ $REPLY == [qQ] ]]; then
      break
    fi
    if [[ -n $candidate ]]; then
      picked=$candidate
      break
    fi
    echo "Pick a number between 1 and ${#secret_keys[@]}."
  done
  [[ -n $picked ]] || exit 0
fi

# .data is already base64, which is exactly what OSC 52 carries, so the value is
# never decoded in this script and binary content is passed through untouched.
payload=$(jq -r --arg k "$picked" '.data[$k] // ""' <<<"$secret_json" | tr -d '\n')
if [[ -z $payload ]]; then
  fail "Key ${picked} of ${secret_ns}/${secret_name} is empty; clipboard left unchanged."
fi
value_bytes=$(base64 -d <<<"$payload" | wc -c)
ends_with_newline=$(base64 -d <<<"$payload" | tail -c1 | od -An -tx1 | tr -d ' \n')

esc=$'\033'
osc="${esc}]52;c;${payload}"$'\a'
if [[ -n ${TMUX:-} ]]; then
  osc="${esc}Ptmux;${esc}${osc}${esc}\\"
elif [[ ${TERM:-} == screen* ]]; then
  osc="${esc}P${osc}${esc}\\"
fi

{ printf '%s' "$osc" >/dev/tty; } 2>/dev/null || printf '%s' "$osc"

printf '📋 Copied %s from %s/%s (%s bytes) to the clipboard.\n' \
  "$picked" "$secret_ns" "$secret_name" "$value_bytes"
if [[ $ends_with_newline == "0a" ]]; then
  echo "   Note: the value ends with a newline, which was copied too."
fi
sleep 1.5
