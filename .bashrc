
# ==========================================
# Interactive shell
# ==========================================

case $- in
    *i*) ;;
    *) return ;;
esac


# ==========================================
# History and shell options
# ==========================================

HISTCONTROL=ignoreboth
shopt -s histappend
shopt -s checkwinsize

HISTSIZE=10000
HISTFILESIZE=20000


# ==========================================
# Environment variables and PATH
# ==========================================

# Default editors
[ -z "$EDITOR" ] && export EDITOR="vim"
[ -z "$GIT_EDITOR" ] && export GIT_EDITOR="vim"

# Homebrew
if [ -x /home/linuxbrew/.linuxbrew/bin/brew ]; then
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

# Go
export GOPATH="$HOME/go"
export PATH="$PATH:/usr/local/go/bin:$GOPATH/bin"

# Node Version Manager
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"


# ==========================================
# WSL directory behavior
# ==========================================

# Start in home directory if launched from /mnt
if [[ "$PWD" == /mnt/* ]]; then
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


# ==========================================
# Command colors
# ==========================================

if command -v dircolors >/dev/null 2>&1; then
    eval "$(dircolors -b)"
fi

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
alias lla='ls -lah'

# Docker
alias dc='docker compose'

dceb() {
    docker compose exec "$1" bash
}


# ==========================================
# Prompt colors
# ==========================================

# Customize these colors to your preference.
# Format: \[\033[STYLE;COLORm\]

COLOR_RESET='\[\e[0m\]'
COLOR_USER='\[\e[1;32m\]'    # Green
COLOR_PATH='\[\e[1;34m\]'    # Blue
COLOR_GIT='\[\e[1;35m\]'    # Magenta
COLOR_VENV='\[\e[1;36m\]'    # Cyan
COLOR_ARROW='\[\e[1;33m\]'    # Yellow
COLOR_CLOCK='\[\033[0;90m\]'  # Gray

# ==========================================
# Python virtual environment
# ==========================================

get_venv() {
    if [[ -n "$VIRTUAL_ENV" ]]; then
        printf '(%s)' "$(basename "$VIRTUAL_ENV")"
    fi
}


# ==========================================
# Git branch and status
# ==========================================

get_git_branch() {
    git rev-parse --is-inside-work-tree &>/dev/null || return

    local branch
    local dirty=""

    branch=$(git symbolic-ref --quiet --short HEAD 2>/dev/null) ||
        branch=$(git rev-parse --short HEAD 2>/dev/null)

    if [[ -n $(git status --porcelain 2>/dev/null) ]]; then
        dirty="*"
    fi

    printf '(%s%s)' "$branch" "$dirty"
}

# ==========================================
# Prompt
# ==========================================

get_prompt_path() {
    if [[ "$PWD" == "$HOME" ]]; then
        printf '~'
    elif [[ "$PWD" == "$HOME/"* ]]; then
        printf '%s' "${PWD#"$HOME"/}"
    else
        printf '%s' "$PWD"
    fi
}

set_prompt() {
    local git
    local venv
    local clock
    local path

    git=$(get_git_branch)
    venv=$(get_venv)
    clock=$(date '+%H:%M:%S')
    path=$(get_prompt_path)

    PS1="${COLOR_CLOCK}${clock}${COLOR_RESET} "

    if [[ -n "$venv" ]]; then
        PS1+="${COLOR_VENV}${venv}${COLOR_RESET} "
    fi

    PS1+="${COLOR_USER}\u${COLOR_RESET}"
    PS1+="@"
    PS1+="${COLOR_HOST}\h${COLOR_RESET}"
    PS1+=":"
    PS1+="${COLOR_PATH}${path}${COLOR_RESET}"

    if [[ -n "$git" ]]; then
        PS1+=" ${COLOR_GIT}${git}${COLOR_RESET}"
    fi

    PS1+="${COLOR_ARROW} $ ${COLOR_RESET}"
}

PROMPT_COMMAND='set_prompt'
