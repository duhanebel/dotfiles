#
# macOS-only aliases (from YADR's aliases.zsh). Ignored elsewhere.
#
[[ $OSTYPE == darwin* ]] || return 0

# MacVim's terminal vim, when installed.
if (( $+commands[mvim] )); then
  alias vim="mvim"
fi

# TODOS
# This uses NValt (NotationalVelocity alt fork) - http://brettterpstra.com/project/nvalt/
# to find the note called 'todo'
alias todo='open nvalt://find/todo'

# Forward port 80 to 3000
alias portforward='sudo ipfw add 1000 forward 127.0.0.1,3000 ip from any to any 80 in'

# Finder
alias showFiles='defaults write com.apple.finder AppleShowAllFiles YES; killall Finder /System/Library/CoreServices/Finder.app'
alias hideFiles='defaults write com.apple.finder AppleShowAllFiles NO; killall Finder /System/Library/CoreServices/Finder.app'

# Homebrew
alias brewu='brew update && brew upgrade && brew cleanup && brew doctor'
alias ibrew='arch --x86_64 /usr/local/Homebrew/bin/brew'
