# Homebrew (static output of `brew shellenv`; calling brew here costs seconds)
export HOMEBREW_PREFIX="/opt/homebrew"
export HOMEBREW_CELLAR="/opt/homebrew/Cellar"
export HOMEBREW_REPOSITORY="/opt/homebrew"
fpath[1,0]="/opt/homebrew/share/zsh/site-functions"
export FPATH
export PATH="/opt/homebrew/bin:/opt/homebrew/sbin${PATH+:$PATH}"
[ -z "${MANPATH-}" ] || { export MANPATH="${MANPATH%"${MANPATH##*[!:]}"}"; export MANPATH=":${MANPATH#"${MANPATH%%[!:]*}"}"; };
export INFOPATH="/opt/homebrew/share/info:${INFOPATH:-}"

if type brew &>/dev/null
then
  autoload -Uz compinit
  # Rebuild the dump only when Homebrew added or removed completions; otherwise trust it.
  if [[ /opt/homebrew/share/zsh/site-functions -nt ~/.zcompdump ]]; then
    compinit && compdump
  else
    compinit -C
  fi
fi

# Source a generated script from cache; regenerate when the tool's binary is newer than the cache.
_zcache=${XDG_CACHE_HOME:-$HOME/.cache}/zsh
[[ -d $_zcache ]] || mkdir -p $_zcache
_cached_source() {   # usage: _cached_source <name> <binary> <command...>
  local f=$_zcache/$1.zsh bin=${commands[$2]}; shift 2
  [[ -n $bin ]] || return 0
  if [[ ! -s $f || $bin -nt $f ]]; then
    "$@" >| $f 2>/dev/null || { rm -f $f; return 0; }
  fi
  source $f
}

export EDITOR="nvim"
export VISUAL="nvim"

# Use emacs keybindings (Ctrl+A/E, etc.) even though EDITOR=nvim would otherwise select vi mode
bindkey -e

# Option+Left/Right: move by word (terminal sends xterm-style ESC[1;3D / ESC[1;3C)
bindkey '^[[1;3D' backward-word
bindkey '^[[1;3C' forward-word

# vim mode:
# set -o vi

# Edit current command line in vim mode
autoload -U edit-command-line
zle -N edit-command-line
bindkey '√' edit-command-line # Option + v

source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh
source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# Set up fzf key bindings and fuzzy completion
_cached_source fzf fzf fzf --zsh
export FZF_DEFAULT_COMMAND='fd --type f --hidden --strip-cwd-prefix'
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_ALT_C_COMMAND='fd --type d --hidden --strip-cwd-prefix'

 # Set the history settings
HISTSIZE=10000000
SAVEHIST=10000000
HISTORY_IGNORE="(ls|cd|pwd|exit|cd)*"
HISTFILE="/Users/ssmirnov/.zhistory"
HIST_STAMPS="yyyy-mm-dd"
setopt INC_APPEND_HISTORY
setopt HIST_IGNORE_DUPS
setopt EXTENDED_HISTORY

unset ZSH_AUTOSUGGEST_USE_ASYNC

# Initialize starship.rs
# Bake PROMPT2 in at cache time and drop RPROMPT 
_cached_source starship starship zsh -c 'starship init zsh --print-full-init | grep -vE "^(PROMPT2|RPROMPT)="; print -r -- "PROMPT2=${(q)$(starship prompt --continuation)}"'

# Prompt Engineering starship.rs
PROMPT_NEEDS_NEWLINE=false

precmd() {
  if [[ "$PROMPT_NEEDS_NEWLINE" == true ]]; then
    echo
  fi
  PROMPT_NEEDS_NEWLINE=true
}

clear() {
  PROMPT_NEEDS_NEWLINE=false
  command clear
}

# Append a path to user scripts at the end
path+=('/Users/ssmirnov/.local/bin')

# Open yazi as y and set the cwd to the last visited directory in yazi
function y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	yazi "$@" --cwd-file="$tmp"
	IFS= read -r -d '' cwd < "$tmp"
	[ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
	rm -f -- "$tmp"
}

###############################################################
# Source zsh widgets
###############################################################
source ${HOME}/fzf-cd-global-widget.sh

###############################################################
#  to add local customizations, create '~/.localrc' and
#  add changes to it
###############################################################
[ -f "/Users/ssmirnov/.localrc" ] && source "/Users/ssmirnov/.localrc"
