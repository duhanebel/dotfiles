#
# Prezto compatibility overrides.
#
# This repo tracks upstream Prezto (sorin-ionescu/prezto, master); YADR pinned a
# 2016 fork. Each line below keeps one 2016 behaviour on top of upstream. Delete
# a line to adopt upstream's behaviour instead (the comment says what that is).
#
# Upstream changes ADOPTED on purpose (no override here):
#   - Ctrl-_ in vi insert mode = undo                  (2016: unbound)
#   - INC_APPEND_HISTORY no longer set; SHARE_HISTORY still shares history live
#   - INTERACTIVE_COMMENTS set: `# text` at the prompt is a comment
#   - gpf = git push --force-with-lease, gpF = git push --force
#   - gSu = git submodule update --remote --recursive
#   - run-help is zsh's real run-help (2016: alias run-help=man)
#   - history file is ~/.zsh_history (install.sh migrated ~/.zhistory once)
#   - Ctrl-Space (^@) in vi insert mode = glob-alias expansion (2016: unbound;
#     emacs ^@ no longer set-mark-command)
#   - BRACE_CCL not set: {abc} stays literal (2016: expanded to `a b c`)
#

# git-info verbose: needed for the skwp prompt's added/modified/untracked dots.
# Upstream default: non-verbose (only branch/ahead/behind, no dirty markers).
zstyle ':prezto:module:git:info' verbose 'yes'

# vicmd `v`: edit the command line in $VISUAL.
# Upstream: `v` = visual-mode (edit-command-line moved to Ctrl-X Ctrl-E).
bindkey -M vicmd 'v' edit-command-line

# vicmd `#`: comment out the line and accept it.
# Upstream: `#` = vi-pound-insert (toggles the comment, doesn't accept).
bindkey -M vicmd '#' pound-insert

# AUTO_NAME_DIRS: a parameter holding an absolute dir becomes ~name (prompt shows ~name).
# Upstream: option unset.
setopt AUTO_NAME_DIRS

# gwC: git clean -f.
# Upstream: gwC is `git clean -d --force` (also removes untracked directories).
alias gwC='git clean -f'

# sl: typo guard for ls.
# Upstream: no `sl` alias (command not found / steam locomotive).
alias sl='ls'

# Upstream 'utility' defines a `trash` function (macOS); 2016 did not.
# Upstream: `trash` moves files to the macOS Trash.
(( $+functions[trash] )) && unfunction trash
