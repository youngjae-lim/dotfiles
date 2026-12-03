#!/bin/zsh

##### Make sure "SHELL_PLUGIN_DIR" env var is set (set in env.zsh) #####

# Double check double check
function source_file() {
  [ -f ${SHELL_PLUGIN_DIR}/$1 ] && source ${SHELL_PLUGIN_DIR}/$1
}

# Load a plugin, downloading it first if it's missing. It loads in the same
# shell that downloads it: otherwise the first shell on a new machine runs
# without the plugins and saves a completion cache that lacks them, and
# later shells fail (zsh-autocomplete's ↑: "command not found:
# _autocomplete__history_lines").
function shell_plug() {
  local name=${1##*/}
  local dir=${SHELL_PLUGIN_DIR}/${name}
  if [[ ! -d $dir ]]; then
    # Into a temporary folder first, so an interrupted download leaves
    # nothing behind (a half-downloaded plugin would never load).
    rm -rf "$dir.tmp"
    if ! git clone --quiet "https://github.com/${1}.git" "$dir.tmp"; then
      rm -rf "$dir.tmp"
      return 1
    fi
    mv "$dir.tmp" "$dir"
  fi
  source_file ${name}/${name}.plugin.zsh || source_file ${name}/${name}.zsh
}

function shell_upgrade() {
  for repo in ${SHELL_PLUGIN_DIR}/*
  do
    echo "refreshing ${repo}:"
    cd ${repo} && git pull && cd - > /dev/null
  done
}

shell_plug marlonrichert/zsh-autocomplete         # real-time completion menu
shell_plug zsh-users/zsh-autosuggestions          # history-based suggestions
shell_plug zsh-users/zsh-syntax-highlighting      # command highlighting
shell_plug hlissner/zsh-autopair                  # auto-pair brackets/quotes
shell_plug zsh-users/zsh-history-substring-search # substring history search

# Arrow keys, fish-style (docs chapter 4). ↑/↓ step through past commands
# containing what's typed, in place; on an empty line, plain previous/next.
# zsh-autocomplete's menus stay on Alt+↑ (history) and Alt+↓ (completion).
# Must come after the plugins above: zsh-autocomplete binds the arrows itself.
HISTORY_SUBSTRING_SEARCH_ENSURE_UNIQUE=1   # each past command once
if (( $+functions[history-substring-search-up] )); then  # skip if it failed to download
  for keymap in viins vicmd; do
    bindkey -M $keymap '^[[A' history-substring-search-up   # ↑ (both terminal modes)
    bindkey -M $keymap '^[OA' history-substring-search-up
    bindkey -M $keymap '^[[B' history-substring-search-down # ↓
    bindkey -M $keymap '^[OB' history-substring-search-down
  done
  bindkey -M vicmd 'k' history-substring-search-up
  bindkey -M vicmd 'j' history-substring-search-down
  unset keymap
fi

# Ctrl+R: fuzzy search of the whole history with fzf (fragments in any order).
# Only fzf's key bindings, not its Tab completion (zsh-autocomplete owns Tab),
# and with its Ctrl+T and Alt+C turned off (Alt+C is a workspace key).
if (( $+commands[fzf] )); then
  () {
    local f=${commands[fzf]:A:h:h}/shell/key-bindings.zsh
    [[ -r $f ]] && FZF_CTRL_T_COMMAND= FZF_ALT_C_COMMAND= source $f
  }
fi
