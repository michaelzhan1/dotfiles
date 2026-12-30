# Personal bin directories (added only if they exist and aren't already in PATH)
for _dir in "$HOME/.local/bin" "$HOME/bin"; do
    if [ -d "$_dir" ] && [[ ":$PATH:" != *":$_dir:"* ]]; then
        PATH="$_dir:$PATH"
    fi
done
unset _dir
export PATH

if [ -f ~/.bashrc ]; then
    . ~/.bashrc
fi

PROMPT_COMMAND=${PROMPT_COMMAND:+"$PROMPT_COMMAND ; "}'printf "\e]9;9;%s\e\\" "$(wslpath -w "$PWD")"'
