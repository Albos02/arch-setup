#
# ~/.bashrc
#

# If not running interactively, don't do anything
[[ $- != *i* ]] && return

alias ls='ls --color=auto'
alias grep='grep --color=auto'
PS1='[\u@\h \W]\$ '

# Default terminal editor for CLI tools.
export EDITOR=nano
export VISUAL=nano

# opencode
export PATH=/home/albos02/.opencode/bin:$PATH
# user scripts managed by arch-setup (fix-x11-display, quick-menu, ...)
export PATH="$HOME/.local/bin:$PATH"
alias c=opencode

# fzf key bindings and completion for interactive Bash shells.
if command -v fzf >/dev/null 2>&1; then
  eval "$(fzf --bash)"
fi
