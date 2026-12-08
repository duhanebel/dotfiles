#
# Tool integrations and small behaviours.
#

# Use zmv, which is amazing
autoload -U zmv
alias zmv="noglob zmv -W"

# Don't glob with zsh so `ga *foo*` passes the pattern to git.
alias git='noglob git'

# Override any `rm -i` alias, which makes rm prompt for every action.
alias rm='nocorrect rm'

# Makes git auto completion faster favouring for local completions
__git_files () {
    _wanted files expl 'local files' _files
}

# grep match colour: bold yellow. GNU grep >= 3.8 warns about GREP_COLOR,
# so use GREP_COLORS there; BSD/macOS grep and older GNU grep read GREP_COLOR.
_grep_version="$(command grep --version 2>/dev/null)"
if [[ $_grep_version == *'GNU grep'* ]]; then
  autoload -Uz is-at-least
  # First line looks like: "grep (GNU grep) 3.11"
  if is-at-least 3.8 "${${(s: :)${_grep_version%%$'\n'*}}[-1]}"; then
    unset GREP_COLOR
    export GREP_COLORS='mt=1;33'
  else
    export GREP_COLOR='1;33'
  fi
else
  export GREP_COLOR='1;33'
fi
unset _grep_version

# zoxide (replaces fasd): `z foo` jumps, `zz`/`zi` interactive.
if (( $+commands[zoxide] )); then
  eval "$(zoxide init zsh --cmd z)"
  alias zz=zi
fi

# kubectl completion. Only load real completion code: a broken or stub kubectl
# (seen on Linux) can print errors to stdout, which zsh would try to execute.
if (( $+commands[kubectl] )); then
  _kubectl_completion="$(kubectl completion zsh 2>/dev/null)" \
    && [[ $_kubectl_completion == *compdef* ]] \
    && eval "$_kubectl_completion"
  unset _kubectl_completion
fi

# iTerm2 shell integration, if installed (as in YADR: also inside tmux).
# To skip it inside tmux/other terminals, add a check such as
#   [[ $TERM_PROGRAM == iTerm.app || $LC_TERMINAL == iTerm2 ]]
# (the script itself also guards against double-loading).
if [[ -r ~/.iterm2_shell_integration.zsh ]]; then
  source ~/.iterm2_shell_integration.zsh
fi
