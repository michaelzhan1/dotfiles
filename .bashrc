
# ==========================================
# Interactive shell
# ==========================================

case $- in
    *i*) ;;
    *) return ;;
esac


# ==========================================
# Platform detection
# ==========================================

# Git Bash / MSYS / Cygwin on Windows, or WSL on Linux
if [[ "$OSTYPE" == msys* || "$OSTYPE" == cygwin* ]]; then
    PLATFORM="Windows"
elif [[ -n "$WSL_DISTRO_NAME" ]] || grep -qi microsoft /proc/version 2>/dev/null; then
    PLATFORM="WSL"
else
    PLATFORM=""
fi


# ==========================================
# History and shell options
# ==========================================

HISTCONTROL=ignoreboth
shopt -s histappend
shopt -s checkwinsize
shopt -s globstar

HISTSIZE=10000
HISTFILESIZE=20000

# Show date and time for each entry in `history`
HISTTIMEFORMAT='%F %T '

# Fix small typos in directory names: `cd` prints the corrected path,
# and Tab completion fixes the word on the command line
shopt -s cdspell
shopt -s dirspell

# Don't let `>` overwrite an existing file (use `>|` to force)
set -o noclobber

# Case-insensitive Tab completion, treating - and _ as equal
bind "set completion-ignore-case on"
bind "set completion-map-case on"

# List all matches on the first Tab instead of the second
bind "set show-all-if-ambiguous on"

# Add a trailing / when completing a symlink to a directory
bind "set mark-symlinked-directories on"

# Up/Down arrows search history for lines starting with what's typed
bind '"\e[A": history-search-backward'
bind '"\e[B": history-search-forward'

[ -x /usr/bin/lesspipe ] && eval "$(SHELL=/bin/sh lesspipe)"


# ==========================================
# Environment variables and PATH
# ==========================================

# Default editors
[ -z "$EDITOR" ] && export EDITOR="vim"

# Go
export GOPATH="$HOME/go"
export PATH="$PATH:/usr/local/go/bin:$GOPATH/bin"

# Node Version Manager
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"

# Proxies
unset http_proxy https_proxy HTTP_PROXY HTTPS_PROXY


# ==========================================
# WSL directory behavior
# ==========================================

# Start in home directory if launched from /mnt
if [[ "$PLATFORM" == "WSL" && "$PWD" == /mnt/* ]]; then
    cd "$HOME"
fi


# ==========================================
# Command completions
# ==========================================

# Standard Bash completion
if ! shopt -oq posix; then
    if [ -f /usr/share/bash-completion/bash_completion ]; then
        . /usr/share/bash-completion/bash_completion
    elif [ -f /etc/bash_completion ]; then
        . /etc/bash_completion
    fi
fi

# Git for Windows: if git completion isn't loaded yet, load it the first
# time Tab is pressed after `git` instead of on every startup
_git_completion_file="${MINGW_PREFIX:-/mingw64}/share/git/completion/git-completion.bash"
if [[ "$PLATFORM" == "Windows" && -r "$_git_completion_file" ]] &&
    ! declare -F __git_main >/dev/null; then
    _git_completion_lazy() {
        complete -r git gitk
        . "$_git_completion_file"
        return 124  # tells bash to retry completion with the real handler
    }
    complete -o bashdefault -o default -o nospace -F _git_completion_lazy git gitk
fi


# ==========================================
# Command colors
# ==========================================

# dircolors output is cached in a file, so startup doesn't spawn a process.
# Delete the cache file to regenerate it.
_dircolors_cache="$HOME/.cache/dircolors.bash"
if [[ ! -s "$_dircolors_cache" ]] && command -v dircolors >/dev/null 2>&1; then
    mkdir -p "${_dircolors_cache%/*}" && dircolors -b >| "$_dircolors_cache"
fi
[[ -s "$_dircolors_cache" ]] && . "$_dircolors_cache"
unset _dircolors_cache

alias ls='ls --color=auto'
alias grep='grep --color=auto'


# ==========================================
# Aliases
# ==========================================

# UI
alias c='clear'

# Navigation
alias ..='cd ..'
alias ...='cd ../..'

# ls
alias ll='ls -lah'
alias la='ls -A'
alias l='ls -CF'

# Docker
alias dc='docker compose'
alias docker-rm='docker rm -v -f $(docker ps -aq)'

dceb() {
    docker compose exec "$1" bash
}

# Port
portkill() {
    sudo kill -9 $(sudo lsof -t -i:"$1")
}


# ==========================================
# Prompt colors
# ==========================================

# Customize these colors to your preference.
# Format: \[\033[STYLE;COLORm\]

COLOR_RESET='\[\e[0m\]'
COLOR_PLATFORM='\[\e[1;31m\]' # Red
COLOR_PATH='\[\e[1;34m\]'    # Blue
COLOR_GIT='\[\e[1;35m\]'    # Magenta
COLOR_VENV='\[\e[1;36m\]'    # Cyan
COLOR_ARROW='\[\e[1;33m\]'    # Yellow
COLOR_CLOCK='\[\033[0;90m\]'  # Gray

# ==========================================
# Git branch and status
# ==========================================

# Shows (branch), (branch*) with uncommitted changes to tracked files,
# and (branch|REBASE), (branch|MERGING) etc. mid-operation.
#
# The branch and state come from reading files in .git directly, with no
# git process. Only the * check runs git (one `git diff`), which is slow
# on Windows, so it is off there by default. Set to 1 to turn it on.
GIT_PROMPT_DIRTY=1
[[ "$PLATFORM" == "Windows" ]] && GIT_PROMPT_DIRTY=0

set_git_info() {
    PROMPT_GIT=""

    # Walk up from the current directory to find .git
    local dir=$PWD
    while [[ ! -e "$dir/.git" ]]; do
        [[ -z "$dir" ]] && return
        dir=${dir%/*}
    done

    # .git is a directory, or (worktrees/submodules) a file pointing to one
    local gitdir="$dir/.git"
    if [[ -f "$gitdir" ]]; then
        read -r gitdir < "$gitdir"
        gitdir=${gitdir#gitdir: }
        [[ "$gitdir" == /* || "$gitdir" == [A-Za-z]:* ]] || gitdir="$dir/$gitdir"
    fi

    # Branch name, or short commit hash when HEAD is detached
    local head branch
    read -r head < "$gitdir/HEAD" 2>/dev/null || return
    if [[ "$head" == "ref: "* ]]; then
        branch=${head#ref: }
        branch=${branch#refs/heads/}
    else
        branch=${head:0:7}
    fi

    # In-progress operation
    local state=""
    if [[ -d "$gitdir/rebase-merge" || -d "$gitdir/rebase-apply" ]]; then
        state="|REBASE"
        local f
        for f in "$gitdir/rebase-merge/head-name" "$gitdir/rebase-apply/head-name"; do
            if [[ -r "$f" ]]; then
                read -r branch < "$f"
                branch=${branch#refs/heads/}
                break
            fi
        done
    elif [[ -f "$gitdir/MERGE_HEAD" ]]; then
        state="|MERGING"
    elif [[ -f "$gitdir/CHERRY_PICK_HEAD" ]]; then
        state="|CHERRY-PICKING"
    elif [[ -f "$gitdir/REVERT_HEAD" ]]; then
        state="|REVERTING"
    elif [[ -f "$gitdir/BISECT_LOG" ]]; then
        state="|BISECTING"
    fi

    # Uncommitted changes to tracked files (staged or not)
    local dirty=""
    if (( GIT_PROMPT_DIRTY )); then
        git diff --no-ext-diff --quiet HEAD -- 2>/dev/null
        (( $? == 1 )) && dirty="*"
    fi

    PROMPT_GIT="(${branch}${dirty}${state})"
}


# ==========================================
# Prompt
# ==========================================

# These set variables instead of printing, because capturing output with
# $(...) starts a subshell, which costs ~90 ms each in Git Bash.

set_prompt_path() {
    if [[ "$PWD" == "$HOME" ]]; then
        PROMPT_PATH='~'
    elif [[ "$PWD" == "$HOME/"* ]]; then
        PROMPT_PATH=${PWD#"$HOME"/}
    else
        PROMPT_PATH=$PWD
    fi
}

set_prompt() {
    set_git_info
    set_prompt_path

    # Variable text is added as '${VAR}' so bash shows it as-is, even if a
    # folder or branch name contains $ or backticks
    PS1=""

    # \t is bash's built-in HH:MM:SS clock
    PS1+="${COLOR_CLOCK}\t${COLOR_RESET} "

    if [[ -n "$PLATFORM" ]]; then
        PS1+="${COLOR_PLATFORM}${PLATFORM}${COLOR_RESET} "
    fi

    if [[ -n "$VIRTUAL_ENV" ]]; then
        PS1+="${COLOR_VENV}"'(${VIRTUAL_ENV##*/})'"${COLOR_RESET} "
    fi

    PS1+="\u@\h"
    PS1+=" "
    PS1+="${COLOR_PATH}"'${PROMPT_PATH}'"${COLOR_RESET}"

    if [[ -n "$PROMPT_GIT" ]]; then
        PS1+=" ${COLOR_GIT}"'${PROMPT_GIT}'"${COLOR_RESET}"
    fi

    PS1+="${COLOR_ARROW} $ ${COLOR_RESET}"
}

# history -a: save each command to ~/.bash_history right away
PROMPT_COMMAND='history -a; set_prompt'