#!/usr/bin/env bash
# Comprueba la configuración completa, cuatro pruebas a la vez. Sale con 1 si algo falla.
# shortcut: solo Linux y NVIM_APPNAME por defecto; ampliar si se prueba desde Windows.
set -u
cd "$(dirname "$0")/../../../.." || exit 1

data="${XDG_DATA_HOME:-$HOME/.local/share}/nvim"
export plugins="$data/site/pack/core/opt"
export PATH="$data/mason/bin:$PATH" NVIM_LOG_FILE=/dev/null
export LSPCONFIG_RTP="$plugins/nvim-lspconfig" CONFORM_RTP="$plugins/conform.nvim"
tmp=$(mktemp -d) || exit 1
export tmp
trap 'rm -rf "$tmp"' EXIT

run() {
    case $1 in
        stylua) stylua --check . ;;
        luacheck) luacheck init.lua lua after lsp colors --globals vim Snacks --no-max-line-length --no-redefined --no-color -q ;;
        smoke) timeout 45 nvim --headless -i NONE -n -c 'luafile tests/neovim_language_smoke.lua' ;;
        docs_smoke)
            mkdir "$tmp/config" && ln -s "$PWD" "$tmp/config/nvim-docs" &&
                NVIM_APPNAME=nvim-docs XDG_CONFIG_HOME="$tmp/config" XDG_DATA_HOME="$tmp/data" \
                    XDG_STATE_HOME="$tmp/state" XDG_CACHE_HOME="$tmp/cache" \
                    timeout 45 nvim --headless -u init.lua -i NONE -n -l tests/neovim_docs_smoke.lua
            ;;
        *) timeout 45 nvim --headless -u NONE -i NONE --cmd "set rtp+=$plugins/nvim-lint" -l "tests/$1.lua" ;;
    esac
}

check() {
    local output
    if output=$(run "$1" 2>&1); then
        echo "ok     $1"
    else
        printf 'FALLO  %s\n%s\n' "$1" "$(tail -n 20 <<<"$output")"
        return 1
    fi
}
export -f run check

{
    printf '%s\n' smoke docs_smoke stylua luacheck
    for spec in tests/*_spec.lua; do basename "$spec" .lua; done
} | xargs -P 4 -I{} bash -c 'check "$1"' _ {} || exit 1
