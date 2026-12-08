#
# PATH: no duplicates (replaces YADR's 0_path.zsh awk hack); ~/.local/bin first.
#
typeset -U path PATH
path=("$HOME/.local/bin" $path)
