#
# Prompt: skwp, from this repo's zsh/prompts (ahead of Prezto's own copy).
#
fpath=("$DOTFILES/zsh/prompts" $fpath)
autoload -Uz promptinit && promptinit
prompt skwp
