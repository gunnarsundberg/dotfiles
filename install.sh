#!/bin/sh
set -eu

if [ "${CODER:-}" != true ] || [ "$(uname -s)" != Linux ]; then
    echo 'This install hook is for Ubuntu Coder workspaces; use chezmoi init elsewhere.' >&2
    exit 1
fi
. /etc/os-release
if [ "$ID" != ubuntu ]; then
    echo 'This install hook requires Ubuntu.' >&2
    exit 1
fi

repo=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
bin="$HOME/.local/bin"
export PATH="$bin:$PATH"
if ! command -v chezmoi >/dev/null 2>&1; then
    version=2.74.2
    case $(uname -m) in
        x86_64) arch=amd64; checksum=5f2024119a1860f18f2243b892dd43a79f0fefe2ebef9786ee143f4d5fd69ccb ;;
        aarch64) arch=arm64; checksum=bb1521dd02aff3967d61937213110e79ddd6e181e0856cf51e80dba01fda245f ;;
        *) echo 'Unsupported architecture for chezmoi.' >&2; exit 1 ;;
    esac
    asset="chezmoi_${version}_linux_${arch}.tar.gz"
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    curl -fsSL "https://github.com/twpayne/chezmoi/releases/download/v$version/$asset" -o "$tmp/$asset"
    printf '%s  %s\n' "$checksum" "$tmp/$asset" | sha256sum --check
    tar -xzf "$tmp/$asset" -C "$tmp" chezmoi
    install -Dm755 "$tmp/chezmoi" "$bin/chezmoi"
fi

config=$(chezmoi execute-template '{{ .chezmoi.configFile }}')
if [ ! -f "$config" ]; then
    : "${DOTFILES_EMAIL:?Set DOTFILES_EMAIL to your work Git email for the first install}"
    chezmoi --source "$repo" init --no-tty \
        --promptChoice 'Machine role=work' \
        --promptString "Git email=$DOTFILES_EMAIL" \
        --promptString 'Git SSH signing key (public key or path; leave blank to disable signing)=' \
        --promptBool 'Is this machine an Apple T2 Mac?=false' \
        --promptBool 'Is this a headless machine?=true'
fi
profile=$(chezmoi execute-template '{{ get . "role" }} {{ dig "features" "headless" false . }}')
if [ "$profile" != 'work true' ] || [ "$(chezmoi source-path)" != "$repo" ]; then
    echo "Existing chezmoi config does not select the work/headless profile and source $repo; review $config before continuing." >&2
    exit 1
fi

if [ "${DOTFILES_DRY_RUN:-0}" = 1 ]; then
    exec chezmoi apply --no-tty --dry-run --verbose
fi
exec chezmoi apply --no-tty
