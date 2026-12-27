#!/bin/bash
# install-tools.sh — Installs CLI tools with versions resolved from the overlay env file.
# Called by devcontainer postCreateCommand.
#
# Usage: install-tools.sh <path-to-env-file>
#

set -euo pipefail

# --- Require env file argument ---
if [[ $# -lt 1 ]]; then
  echo "❌ Error: env file path is required." >&2
  echo "Usage: $(basename "$0") <path-to-env-file>" >&2
  exit 1
fi

ENV_FILE="$1"

if [[ ! -f "$ENV_FILE" ]]; then
  echo "❌ Error: env file not found: $ENV_FILE" >&2
  exit 1
fi

ARCH=$(dpkg --print-architecture)

echo "📂 Sourcing env file: $ENV_FILE"
source "$ENV_FILE"

log_step()  { echo "⏳ $*"; }
log_ok()    { echo "✅ $*"; }
log_skip()  { echo "⏭️  $*"; }
log_compl() { echo "   📝 completions: bash + zsh"; }

# Installs a tool only if it's missing or at a different version.
# Usage: needs_install <binary> <wanted_version> <actual_version_cmd>
# Returns 0 (install needed) or 1 (already correct).
needs_install() {
  local bin="$1" wanted="$2" version_cmd="$3"
  if ! command -v "$bin" &>/dev/null; then
    return 0  # not installed
  fi
  local actual
  actual=$(eval "$version_cmd" 2>/dev/null || true)
  if [[ "$actual" != *"${wanted#v}"* ]]; then
    return 0  # wrong version
  fi
  return 1  # already correct
}

echo "🔧 Tool versions for linux/${ARCH}:"
echo "   kubectl      ${KUBECTL_VERSION}"
echo "   helm         ${HELM_VERSION}"
echo "   talosctl     ${TALOSCTL_VERSION}"
echo "   yq           ${YQ_VERSION}"
echo "   cilium-cli   ${CILIUM_CLI_VERSION}"
echo "   k9s          ${K9S_VERSION}"
echo "   argocd       ${ARGOCD_VERSION}"
echo "   cmctl        ${CMCTL_VERSION}"
echo "   virtctl      ${VIRTCTL_VERSION}"
echo "   copilot-cli  ${COPILOT_CLI_VERSION}"
echo "   kubectl-cnpg ${CNPG_VERSION}"
echo "   fzf          ${FZF_VERSION}"
echo "   helm-diff    (helm plugin)"
echo ""

# --- kubectl ---
if needs_install kubectl "$KUBECTL_VERSION" "kubectl version --client -o json | jq -r .clientVersion.gitVersion"; then
  log_step "kubectl v${KUBECTL_VERSION}..."
  sudo curl -fsSL "https://dl.k8s.io/release/v${KUBECTL_VERSION}/bin/linux/${ARCH}/kubectl" -o /usr/local/bin/kubectl
  sudo chmod +x /usr/local/bin/kubectl
  log_ok "kubectl $(kubectl version --client -o json | jq -r .clientVersion.gitVersion) installed"
else
  log_skip "kubectl ${KUBECTL_VERSION} already installed"
fi

# --- helm ---
if needs_install helm "$HELM_VERSION" "helm version --short"; then
  log_step "helm v${HELM_VERSION}..."
  curl -fsSL "https://get.helm.sh/helm-v${HELM_VERSION}-linux-${ARCH}.tar.gz" | sudo tar xz --strip-components=1 -C /usr/local/bin "linux-${ARCH}/helm"
  sudo chmod +x /usr/local/bin/helm
  log_ok "helm $(helm version --short) installed"
else
  log_skip "helm ${HELM_VERSION} already installed"
fi

# --- talosctl ---
if needs_install talosctl "$TALOSCTL_VERSION" "talosctl version --client --short 2>/dev/null | head -1"; then
  log_step "talosctl v${TALOSCTL_VERSION}..."
  sudo curl -fsSL "https://github.com/siderolabs/talos/releases/download/v${TALOSCTL_VERSION}/talosctl-linux-${ARCH}" -o /usr/local/bin/talosctl
  sudo chmod +x /usr/local/bin/talosctl
  log_ok "talosctl $(talosctl version --client --short 2>/dev/null | head -1) installed"
else
  log_skip "talosctl ${TALOSCTL_VERSION} already installed"
fi

# --- yq (mikefarah) ---
if needs_install yq "$YQ_VERSION" "yq --version"; then
  log_step "yq v${YQ_VERSION}..."
  sudo curl -fsSL "https://github.com/mikefarah/yq/releases/download/v${YQ_VERSION}/yq_linux_${ARCH}" -o /usr/local/bin/yq
  sudo chmod +x /usr/local/bin/yq
  log_ok "yq $(yq --version) installed"
else
  log_skip "yq ${YQ_VERSION} already installed"
fi

# --- cilium-cli ---
if needs_install cilium "$CILIUM_CLI_VERSION" "cilium version --client 2>/dev/null | head -1"; then
  log_step "cilium-cli v${CILIUM_CLI_VERSION}..."
  curl -fsSL "https://github.com/cilium/cilium-cli/releases/download/v${CILIUM_CLI_VERSION}/cilium-linux-${ARCH}.tar.gz" | sudo tar xz -C /usr/local/bin
  sudo chmod +x /usr/local/bin/cilium
  log_ok "cilium $(cilium version --client 2>/dev/null | head -1) installed"
else
  log_skip "cilium-cli ${CILIUM_CLI_VERSION} already installed"
fi

# --- k9s ---
if needs_install k9s "$K9S_VERSION" "k9s version --short 2>/dev/null | grep Version | awk '{print \$2}'"; then
  log_step "k9s ${K9S_VERSION}..."
  curl -fsSL "https://github.com/derailed/k9s/releases/download/v${K9S_VERSION#v}/k9s_Linux_${ARCH}.tar.gz" | sudo tar xz -C /usr/local/bin k9s
  sudo chmod +x /usr/local/bin/k9s
  log_ok "k9s $(k9s version --short 2>/dev/null | grep Version | awk '{print $2}') installed"
else
  log_skip "k9s ${K9S_VERSION} already installed"
fi

# --- argocd CLI ---
if needs_install argocd "$ARGOCD_VERSION" "argocd version --client --short 2>/dev/null | head -1"; then
  log_step "argocd v${ARGOCD_VERSION}..."
  sudo curl -fsSL "https://github.com/argoproj/argo-cd/releases/download/v${ARGOCD_VERSION}/argocd-linux-${ARCH}" -o /usr/local/bin/argocd
  sudo chmod +x /usr/local/bin/argocd
  log_ok "argocd $(argocd version --client --short 2>/dev/null | head -1) installed"
else
  log_skip "argocd ${ARGOCD_VERSION} already installed"
fi

# --- cmctl (cert-manager CLI) ---
if needs_install cmctl "$CMCTL_VERSION" "cmctl version --client 2>/dev/null | head -1"; then
  log_step "cmctl v${CMCTL_VERSION}..."
  sudo curl -fsSL "https://github.com/cert-manager/cmctl/releases/download/v${CMCTL_VERSION}/cmctl_linux_${ARCH}" -o /usr/local/bin/cmctl
  sudo chmod +x /usr/local/bin/cmctl
  log_ok "cmctl $(cmctl version --client 2>/dev/null | head -1) installed"
else
  log_skip "cmctl ${CMCTL_VERSION} already installed"
fi

# --- virtctl (KubeVirt CLI) ---
if needs_install virtctl "$VIRTCTL_VERSION" "virtctl version --client 2>/dev/null | head -1"; then
  log_step "virtctl v${VIRTCTL_VERSION}..."
  sudo curl -fsSL "https://github.com/kubevirt/kubevirt/releases/download/v${VIRTCTL_VERSION}/virtctl-v${VIRTCTL_VERSION#v}-linux-${ARCH}" -o /usr/local/bin/virtctl
  sudo chmod +x /usr/local/bin/virtctl
  log_ok "virtctl $(virtctl version --client 2>/dev/null | head -1) installed"
else
  log_skip "virtctl ${VIRTCTL_VERSION} already installed"
fi

# --- GitHub Copilot CLI ---
# Copilot release assets use 'x64' for amd64 and 'arm64' for arm64.
case "$ARCH" in
  amd64)   COPILOT_ARCH="x64"   ;;
  arm64)   COPILOT_ARCH="arm64" ;;
  *)       echo "⚠️  Unsupported arch for copilot-cli: ${ARCH}"; COPILOT_ARCH="" ;;
esac
if [[ -z "$COPILOT_ARCH" ]]; then
  log_skip "copilot-cli (unsupported arch: ${ARCH})"
elif needs_install copilot "$COPILOT_CLI_VERSION" "copilot --version"; then
  log_step "copilot-cli v${COPILOT_CLI_VERSION}..."
  curl -fsSL "https://github.com/github/copilot-cli/releases/download/v${COPILOT_CLI_VERSION}/copilot-linux-${COPILOT_ARCH}.tar.gz" \
    | sudo tar xz -C /usr/local/bin copilot
  sudo chmod +x /usr/local/bin/copilot
  log_ok "copilot $(copilot --version 2>/dev/null || true) installed"
else
  log_skip "copilot-cli ${COPILOT_CLI_VERSION} already installed"
fi


# --- kubectl-cnpg plugin ---
# CNPG releases use x86_64 naming for amd64
CNPG_ARCH="$([ "$ARCH" = "amd64" ] && echo "x86_64" || echo "$ARCH")"
if needs_install kubectl-cnpg "$CNPG_VERSION" "kubectl-cnpg version --client 2>/dev/null | head -1"; then
  log_step "kubectl-cnpg ${CNPG_VERSION}..."
  curl -fsSL "https://github.com/cloudnative-pg/cloudnative-pg/releases/download/v${CNPG_VERSION#v}/kubectl-cnpg_${CNPG_VERSION#v}_linux_${CNPG_ARCH}.tar.gz" \
    | sudo tar xz -C /usr/local/bin kubectl-cnpg
  sudo chmod +x /usr/local/bin/kubectl-cnpg
  log_ok "kubectl-cnpg ${CNPG_VERSION} installed"
else
  log_skip "kubectl-cnpg ${CNPG_VERSION} already installed"
fi

# --- fzf ---
# Installed from GitHub rather than apt: Ubuntu's 0.44 lacks `fzf --bash/--zsh`,
# and the base image's dpkg excludes drop its /usr/share/doc key-binding scripts.
if needs_install fzf "$FZF_VERSION" "fzf --version"; then
  log_step "fzf v${FZF_VERSION}..."
  curl -fsSL "https://github.com/junegunn/fzf/releases/download/v${FZF_VERSION#v}/fzf-${FZF_VERSION#v}-linux_${ARCH}.tar.gz" \
    | sudo tar xz -C /usr/local/bin fzf
  sudo chmod +x /usr/local/bin/fzf
  log_ok "fzf $(fzf --version) installed"
else
  log_skip "fzf ${FZF_VERSION} already installed"
fi

# --- helm-diff (helm plugin) ---
if ! helm plugin list 2>/dev/null | grep -q '^diff'; then
  log_step "helm-diff..."
  helm plugin install https://github.com/databus23/helm-diff
  log_ok "helm-diff $(helm plugin list | grep '^diff' | awk '{print $2}') installed"
else
  log_skip "helm-diff already installed"
fi

# --- k9s plugins ---
echo ""
log_step "Installing k9s plugins..."
K9S_PLUGINS_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/k9s/plugins"
mkdir -p "$K9S_PLUGINS_DIR"
K9S_PLUGINS_BASE="https://raw.githubusercontent.com/derailed/k9s/master/plugins"

for plugin in argocd cert-manager helm-diff liveMigration; do
  dest="$K9S_PLUGINS_DIR/${plugin}.yaml"
  curl -fsSL "${K9S_PLUGINS_BASE}/${plugin}.yaml" -o "$dest"
  log_ok "k9s plugin: ${plugin}"
done

# CNPG k9s plugin (hosted by cloudnative-pg.io, not in derailed/k9s repo)
curl -fsSL "https://cloudnative-pg.io/documentation/1.20/samples/k9s/plugins.yml" \
  -o "$K9S_PLUGINS_DIR/cnpg.yaml"
log_ok "k9s plugin: cnpg"

# KubeVirt plugin for k9s (symlinked from .devcontainer/kubevirt.yaml)
KUBEVIRT_PLUGIN_SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/kubevirt.yaml"
ln -sf "$KUBEVIRT_PLUGIN_SRC" "$K9S_PLUGINS_DIR/kubevirt.yaml"
log_ok "k9s plugin: kubevirt (symlinked from .devcontainer)"

# Secret-copy plugin for k9s: Shift-C in the secrets view copies one decoded key
# to the clipboard via OSC 52. The plugin calls the k9s-secret-copy helper.
REPO_BOOTSTRAP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
sudo ln -sf "$REPO_BOOTSTRAP_DIR/k9s-secret-copy.sh" /usr/local/bin/k9s-secret-copy
ln -sf "$REPO_BOOTSTRAP_DIR/secret-copy.yaml" "$K9S_PLUGINS_DIR/secret-copy.yaml"
log_ok "k9s plugin: secret-copy (symlinked from repoBootstrapFiles)"

# --- Shell completions (bash + zsh) ---
echo ""
log_step "Generating shell completions..."
sudo mkdir -p /usr/local/share/bash-completion/completions /usr/local/share/zsh/site-functions

kubectl completion bash  | sudo tee /usr/local/share/bash-completion/completions/kubectl > /dev/null
kubectl completion zsh   | sudo tee /usr/local/share/zsh/site-functions/_kubectl > /dev/null
log_compl "kubectl"

helm completion bash     | sudo tee /usr/local/share/bash-completion/completions/helm > /dev/null
helm completion zsh      | sudo tee /usr/local/share/zsh/site-functions/_helm > /dev/null
log_compl "helm"

talosctl completion bash | sudo tee /usr/local/share/bash-completion/completions/talosctl > /dev/null
talosctl completion zsh  | sudo tee /usr/local/share/zsh/site-functions/_talosctl > /dev/null
log_compl "talosctl"

cilium completion bash   | sudo tee /usr/local/share/bash-completion/completions/cilium > /dev/null
cilium completion zsh    | sudo tee /usr/local/share/zsh/site-functions/_cilium > /dev/null
log_compl "cilium"

yq shell-completion bash | sudo tee /usr/local/share/bash-completion/completions/yq > /dev/null
yq shell-completion zsh  | sudo tee /usr/local/share/zsh/site-functions/_yq > /dev/null
log_compl "yq"

k9s completion bash      | sudo tee /usr/local/share/bash-completion/completions/k9s > /dev/null
k9s completion zsh       | sudo tee /usr/local/share/zsh/site-functions/_k9s > /dev/null
log_compl "k9s"

argocd completion bash   | sudo tee /usr/local/share/bash-completion/completions/argocd > /dev/null
argocd completion zsh    | sudo tee /usr/local/share/zsh/site-functions/_argocd > /dev/null
log_compl "argocd"

cmctl completion bash    | sudo tee /usr/local/share/bash-completion/completions/cmctl > /dev/null
cmctl completion zsh     | sudo tee /usr/local/share/zsh/site-functions/_cmctl > /dev/null
log_compl "cmctl"

if copilot completion bash > /dev/null 2>&1; then
  copilot completion bash | sudo tee /usr/local/share/bash-completion/completions/copilot > /dev/null
  copilot completion zsh  | sudo tee /usr/local/share/zsh/site-functions/_copilot > /dev/null
  log_compl "copilot"
fi

kubectl-cnpg completion bash | sudo tee /usr/local/share/bash-completion/completions/kubectl-cnpg > /dev/null
kubectl-cnpg completion zsh  | sudo tee /usr/local/share/zsh/site-functions/_kubectl-cnpg > /dev/null
# `kubectl cnpg <TAB>` is completed by kubectl itself, which delegates to a
# kubectl_complete-<plugin> executable on PATH.
sudo tee /usr/local/bin/kubectl_complete-cnpg > /dev/null <<'EOF'
#!/usr/bin/env sh
exec kubectl-cnpg __complete "$@"
EOF
sudo chmod +x /usr/local/bin/kubectl_complete-cnpg
log_compl "kubectl-cnpg (also via kubectl cnpg)"

# Bash completion for the k/t aliases (zsh completes aliases natively).
# bash-completion lazy-loads completions/<command>, so these load on first TAB.
for alias_pair in k:kubectl t:talosctl; do
  alias_name="${alias_pair%%:*}"
  alias_cmd="${alias_pair#*:}"
  sudo tee "/usr/local/share/bash-completion/completions/${alias_name}" > /dev/null <<EOF
source /usr/local/share/bash-completion/completions/${alias_cmd}
complete -o default -F __start_${alias_cmd} ${alias_name}
EOF
done
echo "   📝 alias completions: k, t (bash)"

echo ""
log_step "Configuring shell aliases..."

ensure_alias_line() {
  local shell_rc="$1"
  local alias_line="$2"
  touch "$shell_rc"
  if ! grep -Fqx "$alias_line" "$shell_rc"; then
    echo "$alias_line" >> "$shell_rc"
  fi
}

ensure_alias_line "$HOME/.bashrc" "alias k='kubectl'"
ensure_alias_line "$HOME/.bashrc" "alias t='talosctl'"
ensure_alias_line "$HOME/.zshrc" "alias k='kubectl'"
ensure_alias_line "$HOME/.zshrc" "alias t='talosctl'"

log_ok "aliases configured: k -> kubectl, t -> talosctl"

# fzf: Ctrl-R fuzzy history, Ctrl-T file picker, Alt-C cd, **<TAB> fuzzy completion
# shellcheck disable=SC2016 # written to the rc files unexpanded on purpose
ensure_alias_line "$HOME/.bashrc" 'eval "$(fzf --bash)"'
ensure_alias_line "$HOME/.zshrc" 'source <(fzf --zsh)'
log_ok "fzf key bindings + fuzzy completion enabled"




echo ""
echo "✅ All tools installed, completions generated, and aliases configured."
