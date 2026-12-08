# Homebrew packages these dotfiles need (macOS). `brew bundle --file=Brewfile`
# (install.sh does this unless --no-packages / --minimal).

brew "zsh"
brew "git"
brew "tmux"
brew "tmuxp"               # tmux session manager (configs in tmux/tmuxp)
brew "macvim"              # provides vim + mvim (terminal `vim` is MacVim's)
brew "ripgrep"             # :Ag / :Ack in vim
brew "zoxide"              # `z` / `zz` in zsh (replaces fasd)
brew "universal-ctags"     # reads ~/.ctags.d/*.ctags; conflicts with the dead Exuberant "ctags" formula

# Ruby
brew "rbenv"
brew "ruby-build"

# Linters / language servers used by ALE in vim
brew "shellcheck"
brew "shfmt"
brew "bash-language-server"
brew "ruff"
brew "pyright"
brew "swiftlint"          # Swift lint (sourcekit-lsp comes with Xcode)

# C / C++ / assembly (clangd + clang-format come from Xcode / your own llvm)
brew "bear"                # bear -- make  => compile_commands.json
brew "cppcheck"
brew "asm-lsp"             # assembly language server (x86, ARM, RISC-V, Z80, ...)

# Ruby tools are gems in the active rbenv Ruby, installed by install.sh
# (ruby-lsp, rubocop) — not formulae.
