# ==========================================
# History and shell options
# ==========================================

HISTSIZE=10000
SAVEHIST=20000
HISTFILE="$HOME/.zsh_history"

setopt INC_APPEND_HISTORY
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_EXPIRE_DUPS_FIRST
setopt EXTENDED_HISTORY
setopt NO_CLOBBER
setopt CORRECT
setopt AUTO_LIST


# ==========================================
# Completion
# ==========================================

# Docker Desktop completions
if [[ -d "$HOME/.docker/completions" ]]; then
    fpath=("$HOME/.docker/completions" $fpath)
fi

autoload -Uz compinit
compinit

# Case-insensitive completion
zstyle ':completion:*' matcher-list \
    'm:{a-z}={A-Z}' \
    'r:|[-_]=* r:|=*'

# Completion spelling corrections
zstyle ':completion:*' completer _complete _correct


# ==========================================
# Key bindings
# ==========================================

autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search

# Up/Down arrows search history by current input prefix
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search

# Alternative arrow key sequences
bindkey '^[OA' up-line-or-beginning-search
bindkey '^[OB' down-line-or-beginning-search


# ==========================================
# Environment variables
# ==========================================

export EDITOR="${EDITOR:-vim}"

# Go
export GOPATH="$HOME/go"
export PATH="$PATH:/usr/local/go/bin:$GOPATH/bin"

# Remove proxy settings
unset http_proxy https_proxy HTTP_PROXY HTTPS_PROXY


# ==========================================
# Lesspipe
# ==========================================

if [[ -x /usr/bin/lesspipe ]]; then
    eval "$(SHELL=/bin/sh /usr/bin/lesspipe)"
fi


# ==========================================
# Command colors
# ==========================================

if command -v dircolors >/dev/null 2>&1; then
    eval "$(dircolors -b)"
fi


# ==========================================
# Aliases
# ==========================================

# Navigation
alias ..='cd ..'
alias ...='cd ../..'

# General
alias c='clear'

# ls (cross-platform color support)
if [[ "$OSTYPE" == darwin* || "$OSTYPE" == *bsd* ]]; then
    alias ls='ls -G'
else
    alias ls='ls --color=auto'
fi

alias ll='ls -lah'
alias la='ls -A'
alias l='ls -CF'
alias lla='ls -al'

# Docker
alias dc='docker compose'
alias docker-rm='docker rm -v -f $(docker ps -aq)'


# ==========================================
# Functions
# ==========================================

# Docker Compose: execute bash in a service container
dceb() {
    if (( $# == 0 )); then
        echo "Usage: dceb [compose-options...] <service>" >&2
        return 1
    fi

    local -a args=("$@")
    local service="${args[-1]}"
    args[-1]=()

    docker compose "${args[@]}" exec "$service" bash
}

# Kill process listening on a specified port
portkill() {
    if [[ -z "$1" ]]; then
        echo "Usage: portkill <port>" >&2
        return 1
    fi

    local pids
    pids=$(sudo lsof -t -i:"$1" 2>/dev/null)
    if [[ -z "$pids" ]]; then
        echo "No process listening on port $1"
        return 0
    fi

    echo "$pids" | xargs sudo kill -9
}


# ==========================================
# NVM
# ==========================================

export NVM_DIR="$HOME/.nvm"

[[ -s "$NVM_DIR/nvm.sh" ]] && source "$NVM_DIR/nvm.sh"


# ==========================================
# Prompt colors
# ==========================================

COLOR_RESET='%f%k%u%b'
COLOR_PATH='%B%F{blue}'
COLOR_GIT='%B%F{magenta}'
COLOR_VENV='%B%F{cyan}'
COLOR_ARROW='%B%F{yellow}'
COLOR_CLOCK='%F{8}'


# ==========================================
# Git branch and status
# ==========================================

GIT_PROMPT_DIRTY=1

set_git_info() {
    PROMPT_GIT=""

    # Find Git directory (supports worktrees and submodules)
    local gitdir
    gitdir=$(git rev-parse --absolute-git-dir 2>/dev/null) || return

    # Branch name, or short commit hash when HEAD is detached
    local head branch
    IFS= read -r head < "$gitdir/HEAD" 2>/dev/null || return

    if [[ "$head" == "ref: "* ]]; then
        branch=${head#ref: }
        branch=${branch#refs/heads/}
    else
        branch=$(git rev-parse --short=7 HEAD 2>/dev/null) || return
    fi

    # In-progress operation
    local state=""

    if [[ -d "$gitdir/rebase-merge" || -d "$gitdir/rebase-apply" ]]; then
        state="|REBASE"

        local f
        for f in "$gitdir/rebase-merge/head-name" "$gitdir/rebase-apply/head-name"; do
            if [[ -r "$f" ]]; then
                IFS= read -r branch < "$f"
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

    # Uncommitted changes to tracked files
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

set_prompt_path() {
    if [[ "$PWD" == "$HOME" ]]; then
        PROMPT_PATH='~'
    elif [[ "$PWD" == "$HOME/"* ]]; then
        PROMPT_PATH="~/${PWD#"$HOME"/}"
    else
        PROMPT_PATH=$PWD
    fi
}

set_prompt() {
    set_git_info
    set_prompt_path

    PROMPT="${COLOR_CLOCK}%D{%H:%M:%S}${COLOR_RESET} "

    # Virtual environment
    if [[ -n "$VIRTUAL_ENV" ]]; then
        PROMPT+="${COLOR_VENV}(${VIRTUAL_ENV:t})${COLOR_RESET} "
    fi

    # Username and hostname
    PROMPT+="%n@%m "

    # Working directory
    PROMPT+="${COLOR_PATH}${PROMPT_PATH}${COLOR_RESET}"

    # Git branch and status
    if [[ -n "$PROMPT_GIT" ]]; then
        PROMPT+=" ${COLOR_GIT}${PROMPT_GIT}${COLOR_RESET}"
    fi

    # Prompt character
    PROMPT+="${COLOR_ARROW} $ ${COLOR_RESET}"
}

autoload -Uz add-zsh-hook
add-zsh-hook precmd set_prompt

# No right-side prompt
RPROMPT=""
