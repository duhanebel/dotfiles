#!/bin/sh
# Dotfiles installer — POSIX sh (macOS /bin/sh, Linux dash/bash).
#
#   ./install.sh [install|update|uninstall] [--minimal] [--no-packages] [--dry-run]
#
#   install    (default) submodules, packages, symlinks, history migration, vim plugins
#   update     git pull --ff-only, bump Prezto submodule, relink, vim PlugUpgrade/PlugUpdate,
#              brew bundle (macOS)
#   uninstall  remove the symlinks that point into this repo (backups are kept)
#
#   --minimal      servers: zsh + vim + tmux + git + inputrc only; implies --no-packages
#   --no-packages  don't install system packages / tools
#   --dry-run      print what would be done, change nothing
#   --yes          don't ask before continuing when ~/.yadr has local changes
#   --fqdn-prompt     show user@full.domain.name in the prompt on this machine (for remote hosts)
#   --no-fqdn-prompt  back to the short hostname; without either flag the current choice is kept
#
# Honours $HOME (so it can be tested with a throwaway HOME).

set -eu

DOTFILES=$(cd -P "$(dirname "$0")" && pwd -P)
ACTION=install
MINIMAL=0
PACKAGES=1
DRY_RUN=0
ASSUME_YES=0
FQDN_PROMPT=""   # 1 = enable, 0 = disable, empty = leave as is
OS=$(uname -s)
TIMESTAMP=$(date +%Y%m%d-%H%M%S)
BACKUP_DIR="$HOME/.dotfiles-backup/$TIMESTAMP"
STATE_DIR="$HOME/.local/state/dotfiles"
SUDO=""

usage() {
  sed -n '2,19p' "$0" | sed 's/^# \{0,1\}//'
}

for arg in "$@"; do
  case $arg in
    install|update|uninstall) ACTION=$arg ;;
    --minimal) MINIMAL=1; PACKAGES=0 ;;
    --no-packages) PACKAGES=0 ;;
    --dry-run|-n) DRY_RUN=1 ;;
    --yes|-y) ASSUME_YES=1 ;;
    --fqdn-prompt) FQDN_PROMPT=1 ;;
    --no-fqdn-prompt) FQDN_PROMPT=0 ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Unknown argument: %s\n\n' "$arg" >&2; usage >&2; exit 2 ;;
  esac
done

# ---------------------------------------------------------------- helpers

say()  { printf '==> %s\n' "$*"; }
info() { printf '    %s\n' "$*"; }
warn() { printf 'WARNING: %s\n' "$*" >&2; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

# Run a command, or just print it with --dry-run.
run() {
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '    [dry-run] %s\n' "$*"
  else
    "$@"
  fi
}

# Move $HOME/<rel> into the backup dir, preserving its relative path.
backup() {
  _rel=$1
  _dest="$BACKUP_DIR/$_rel"
  info "backup ~/$_rel -> $_dest"
  run mkdir -p "$(dirname "$_dest")"
  run mv "$HOME/$_rel" "$_dest"
}

# link <path in repo> <path relative to $HOME>
link() {
  _src="$DOTFILES/$1"
  _rel=$2
  _dst="$HOME/$_rel"
  [ -e "$_src" ] || die "missing in repo: $1"
  if [ -L "$_dst" ] && [ "$(readlink "$_dst")" = "$_src" ]; then
    return 0
  fi
  if [ -e "$_dst" ] || [ -L "$_dst" ]; then
    backup "$_rel"
  fi
  info "link ~/$_rel -> $_src"
  [ -d "$(dirname "$_dst")" ] || run mkdir -p "$(dirname "$_dst")"
  run ln -s "$_src" "$_dst"
}

# unlink <path relative to $HOME>: remove only if it is our symlink
unlink_ours() {
  _dst="$HOME/$1"
  if [ -L "$_dst" ]; then
    case $(readlink "$_dst") in
      "$DOTFILES"/*) info "remove ~/$1"; run rm "$_dst" ;;
    esac
  fi
}

# The managed files: "<repo path> <home path>" per line.
links_common() {
  cat <<EOF
zsh/zshenv .zshenv
zsh/zprofile .zprofile
zsh/zshrc .zshrc
zsh/zlogin .zlogin
zsh/zlogout .zlogout
zsh/zpreztorc .zpreztorc
zsh/prezto .zprezto
vim/vimrc .vimrc
vim .vim
tmux/tmux.conf .tmux.conf
git/gitconfig .gitconfig
git/gitignore .gitignore
misc/inputrc .inputrc
EOF
}
links_full() {
  cat <<EOF
misc/editrc .editrc
misc/gemrc .gemrc
misc/pryrc .pryrc
misc/ctags.d/default.ctags .ctags.d/default.ctags
tmux/tmuxp .config/tmuxp
EOF
}
links_macos() {
  echo "git/macos.gitconfig .gitconfig.macos"
}
all_links() {
  links_common
  [ "$MINIMAL" -eq 1 ] || links_full
  [ "$OS" != Darwin ] || links_macos
}

# ---------------------------------------------------------------- steps

ensure_git() {
  have git && return 0
  if [ "$PACKAGES" -eq 1 ] && [ "$OS" = Linux ] && linux_sudo; then
    linux_install git
  fi
  have git || die "git is required. Install it (e.g. 'sudo apt-get install git') and re-run."
}

submodules() {
  say "Prezto submodule"
  if [ ! -e "$DOTFILES/.git" ]; then
    warn "$DOTFILES is not a git checkout; skipping submodules"
  elif ! run git -C "$DOTFILES" submodule update --init --recursive; then
    warn "git submodule update failed"
  fi
  if [ "$DRY_RUN" -eq 0 ] && [ ! -s "$DOTFILES/zsh/prezto/init.zsh" ]; then
    warn "zsh/prezto is empty: zsh will start without Prezto until 'git submodule update --init --recursive' works"
  fi
}

# Sets SUDO to "" (root) or "sudo" (passwordless); returns 1 if neither.
linux_sudo() {
  if [ "$(id -u)" -eq 0 ]; then
    SUDO=""
  elif have sudo && sudo -n true 2>/dev/null; then
    SUDO="sudo"
  else
    return 1
  fi
}

linux_install() {
  # Install packages one at a time so a missing package doesn't block the rest.
  for _pkg in "$@"; do
    if have apt-get; then
      run $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y -q "$_pkg" >/dev/null || warn "apt-get: could not install $_pkg"
    elif have dnf; then
      run $SUDO dnf install -y -q "$_pkg" || warn "dnf: could not install $_pkg"
    elif have pacman; then
      run $SUDO pacman -S --needed --noconfirm "$_pkg" || warn "pacman: could not install $_pkg"
    else
      warn "no supported package manager (apt-get/dnf/pacman); install $_pkg yourself"
    fi
  done
}

packages_macos() {
  say "Homebrew packages"
  if ! have brew; then
    warn "Homebrew is not installed. Install it from https://brew.sh :"
    info '/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
    info "then run: brew bundle --file=$DOTFILES/Brewfile"
    return 0
  fi
  # Exuberant ctags (formula "ctags") and universal-ctags both install `ctags`.
  if brew list --formula ctags >/dev/null 2>&1; then
    warn "old Exuberant ctags is installed and conflicts with universal-ctags; run: brew uninstall ctags"
  fi
  run brew bundle --file="$DOTFILES/Brewfile" || warn "brew bundle reported errors"
}

packages_linux() {
  say "System packages"
  SUDO=""
  if linux_sudo; then
    if have apt-get; then
      run $SUDO apt-get update -q >/dev/null || warn "apt-get update failed"
      linux_install zsh vim tmux git ripgrep universal-ctags shellcheck zoxide pipx npm \
        clangd clang-format cppcheck bear nasm
    elif have dnf; then
      linux_install zsh vim-enhanced tmux git ripgrep ctags ShellCheck zoxide pipx npm \
        clang-tools-extra cppcheck bear nasm
    elif have pacman; then
      linux_install zsh vim tmux git ripgrep ctags shellcheck zoxide python-pipx npm \
        clang cppcheck bear nasm
    else
      warn "no supported package manager found"
    fi
  else
    warn "no root/passwordless sudo: not installing system packages"
  fi

  _missing=""
  for _cmd in zsh vim tmux git rg ctags shellcheck; do
    have "$_cmd" || _missing="$_missing $_cmd"
  done
  [ -z "$_missing" ] || warn "still missing:$_missing (ask an admin, or use Homebrew on Linux)"

  # zoxide: fall back to the upstream installer into ~/.local/bin (no sudo needed)
  if ! have zoxide && [ ! -x "$HOME/.local/bin/zoxide" ]; then
    if have curl; then
      info "installing zoxide into ~/.local/bin"
      if [ "$DRY_RUN" -eq 1 ]; then
        info "[dry-run] curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | sh -s -- --bin-dir \"$HOME/.local/bin\""
      else
        curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh \
          | sh -s -- --bin-dir "$HOME/.local/bin" >/dev/null || warn "zoxide install failed"
      fi
    else
      warn "zoxide not installed (no curl); see https://github.com/ajeetdsouza/zoxide"
    fi
  fi

  # tmuxp (session manager)
  if ! have tmuxp && [ ! -x "$HOME/.local/bin/tmuxp" ]; then
    if have pipx; then
      run pipx install tmuxp || warn "pipx install tmuxp failed"
    elif have python3 && python3 -m pip --version >/dev/null 2>&1; then
      run python3 -m pip install --user tmuxp || warn "pip install --user tmuxp failed (try pipx)"
    else
      warn "tmuxp not installed: install pipx, then 'pipx install tmuxp'"
    fi
  fi

  # Python linters / language server for ALE
  for _tool in ruff pyright; do
    have "$_tool" && continue
    if have pipx; then
      run pipx install "$_tool" || warn "pipx install $_tool failed"
    else
      warn "$_tool not installed: install pipx, then 'pipx install $_tool'"
    fi
  done

  # asm-lsp (assembly language server): cargo, no root needed
  if ! have asm-lsp && [ ! -x "$HOME/.cargo/bin/asm-lsp" ]; then
    if have cargo; then
      run cargo install asm-lsp || warn "cargo install asm-lsp failed"
    else
      warn "asm-lsp not installed: install Rust (https://rustup.rs), then 'cargo install asm-lsp'"
    fi
  fi

  # bash-language-server (npm), only into a user-writable npm prefix
  if ! have bash-language-server; then
    if have npm; then
      _prefix=$(npm config get prefix 2>/dev/null || true)
      if [ -n "$_prefix" ] && [ -w "$_prefix" ] \
         && { [ ! -e "$_prefix/lib/node_modules" ] || [ -w "$_prefix/lib/node_modules" ]; }; then
        run npm install -g bash-language-server || warn "npm install -g bash-language-server failed"
      else
        warn "npm prefix '$_prefix' is not writable; to install bash-language-server without sudo:"
        info "npm config set prefix ~/.local && npm install -g bash-language-server"
      fi
    else
      warn "bash-language-server not installed (needs npm): npm install -g bash-language-server"
    fi
  fi
}

# ruby-lsp + rubocop into the active rbenv Ruby (never the system Ruby, never sudo).
# $1: install | update
ruby_gems() {
  [ "$MINIMAL" -eq 0 ] && [ "$PACKAGES" -eq 1 ] || return 0
  say "Ruby gems (ruby-lsp, rubocop)"
  if ! have rbenv && [ -x "$HOME/.rbenv/bin/rbenv" ]; then
    PATH="$HOME/.rbenv/bin:$PATH"
  fi
  if have rbenv; then
    _rbver=$(rbenv version-name 2>/dev/null || true)
    if [ -z "$_rbver" ] || [ "$_rbver" = system ]; then
      info "rbenv selects the system Ruby (or an uninstalled version): skipping, gems there would need sudo."
      info "Install one with 'rbenv install <version>' + 'rbenv global <version>', then run ./install.sh update"
      return 0
    fi
    _gem="rbenv exec gem"
  elif have ruby; then
    case $(command -v ruby) in
      /usr/bin/ruby|/bin/ruby)
        info "only the system Ruby is available: skipping (gems there would need sudo); install rbenv + a Ruby"
        return 0 ;;
    esac
    _gem="gem"
  else
    info "no Ruby found: skipping"
    return 0
  fi
  for _g in ruby-lsp rubocop; do
    if $_gem list -i "^${_g}\$" >/dev/null 2>&1; then
      if [ "$1" = update ]; then
        run $_gem update "$_g" || warn "gem update $_g failed"
      fi
    else
      run $_gem install "$_g" || warn "gem install $_g failed"
    fi
  done
}

packages() {
  [ "$PACKAGES" -eq 1 ] || return 0
  case $OS in
    Darwin) packages_macos ;;
    Linux) packages_linux ;;
    *) warn "unsupported OS $OS: not installing packages" ;;
  esac
}

symlinks() {
  say "Symlinks"
  migrate_safe_directories
  all_links | while read -r _from _to; do
    link "$_from" "$_to"
  done
  retire_yadr_links
  # Links earlier versions of this repo made but no longer manage
  for _old in .ctags; do
    unlink_ours "$_old"
  done
  # Persistent undo directory (same path as before: ~/.vim/backups)
  if [ ! -d "$DOTFILES/vim/backups" ]; then
    run mkdir -p "$DOTFILES/vim/backups"
  fi
}

# Before ~/.gitconfig (a real file) is replaced: keep its safe.directory entries
# in the untracked ~/.gitconfig.local (only if that doesn't exist yet).
migrate_safe_directories() {
  _old="$HOME/.gitconfig"
  _local="$HOME/.gitconfig.local"
  [ -f "$_old" ] && [ ! -L "$_old" ] || return 0
  [ ! -e "$_local" ] || return 0
  git config -f "$_old" --get-all safe.directory 2>/dev/null | while IFS= read -r _dir; do
    [ -n "$_dir" ] || continue
    if [ -f "$_local" ] && git config -f "$_local" --get-all safe.directory 2>/dev/null | grep -qxF -- "$_dir"; then
      continue
    fi
    info "keep safe.directory $_dir in ~/.gitconfig.local"
    run git config -f "$_local" --add safe.directory "$_dir"
  done
}

# Symlinks directly in $HOME that point into ~/.yadr and that we don't replace
# (e.g. ~/.rdebugrc): move them into the backup dir. ~/.yadr itself is untouched.
retire_yadr_links() {
  for _path in "$HOME"/.[!.]* "$HOME"/*; do
    [ -L "$_path" ] || continue
    _rel=${_path#"$HOME"/}
    # managed paths are handled (backed up + replaced) by link()
    if all_links | awk -v r="$_rel" '$2 == r { found = 1 } END { exit !found }'; then
      continue
    fi
    case $(readlink "$_path") in
      "$HOME/.yadr"|"$HOME/.yadr/"*)
        info "unmanaged YADR link ~/$_rel -> $(readlink "$_path")"
        backup "$_rel"
        ;;
    esac
  done
}

# One-off: import fasd's frecency data into zoxide (once zoxide is installed).
import_fasd() {
  _marker="$STATE_DIR/fasd-imported"
  [ -f "$HOME/.fasd" ] || return 0
  [ ! -e "$_marker" ] || return 0
  _zoxide=$(command -v zoxide 2>/dev/null || true)
  [ -n "$_zoxide" ] || { [ -x "$HOME/.local/bin/zoxide" ] && _zoxide="$HOME/.local/bin/zoxide"; } || return 0
  say "Importing ~/.fasd into zoxide (one-off; ~/.fasd is left as is)"
  # zoxide >= 0.11: `import fasd` (reads $_FASD_DATA); older: `import --from=z <file>`
  # (fasd's db uses z's path|rank|time format).
  if "$_zoxide" import --help 2>/dev/null | grep -q '^ *fasd '; then
    set -- env _FASD_DATA="$HOME/.fasd" "$_zoxide" import fasd --merge
  else
    set -- "$_zoxide" import --from=z "$HOME/.fasd" --merge
  fi
  if run "$@"; then
    run mkdir -p "$STATE_DIR"
    if [ "$DRY_RUN" -eq 1 ]; then
      info "[dry-run] create $_marker"
    else
      date > "$_marker"
    fi
  else
    warn "zoxide import failed; will retry next run"
  fi
}

# One-off: copy YADR's ~/.zhistory to upstream Prezto's ~/.zsh_history.
migrate_history() {
  _marker="$STATE_DIR/zhistory-migrated"
  [ -f "$HOME/.zhistory" ] || return 0
  [ ! -e "$_marker" ] || return 0
  say "Migrating zsh history ~/.zhistory -> ~/.zsh_history (one-off)"
  if [ -e "$HOME/.zsh_history" ] || [ -L "$HOME/.zsh_history" ]; then
    # copy, don't move: the live file is replaced right after
    info "backup ~/.zsh_history -> $BACKUP_DIR/.zsh_history"
    run mkdir -p "$BACKUP_DIR"
    run cp -p "$HOME/.zsh_history" "$BACKUP_DIR/.zsh_history"
  fi
  run cp -p "$HOME/.zhistory" "$HOME/.zsh_history"
  run mkdir -p "$STATE_DIR"
  if [ "$DRY_RUN" -eq 1 ]; then
    info "[dry-run] create $_marker"
  else
    date > "$_marker"
  fi
  info "~/.zhistory is left untouched; shells still on the old setup keep writing to it."
}

vim_plugins() {
  # $1: vim ex commands, e.g. "+PlugInstall"
  have vim || { warn "vim not found: skipping plugins"; return 0; }
  say "Vim plugins ($*)"
  if [ "$DRY_RUN" -eq 1 ]; then
    info "[dry-run] vim -E -s -i NONE -u $HOME/.vimrc $* +qa"
    return 0
  fi
  _before=$(plug_count)
  vim -E -s -i NONE -u "$HOME/.vimrc" "$@" +qa </dev/null >/dev/null 2>&1 \
    || warn "vim $* reported errors; run it inside vim to see them"
  _after=$(plug_count)
  info "$_after plugins installed ($((_after - _before)) new)"
}

# Number of plugin directories in ~/.vim/plugged (the plug#begin path).
plug_count() {
  set -- "$HOME/.vim/plugged"/*/
  if [ -d "$1" ]; then echo $#; else echo 0; fi
}

# Per-machine prompt choice: the marker file makes the skwp prompt show
# user@full.domain.name (zsh/prompts/prompt_skwp_setup reads it).
prompt_host() {
  _marker="$STATE_DIR/prompt-fqdn"
  case $FQDN_PROMPT in
    1)
      say "Prompt: full domain name"
      if [ "$DRY_RUN" -eq 1 ]; then
        info "[dry-run] touch $_marker"
      else
        mkdir -p "$STATE_DIR" && : > "$_marker"
      fi
      ;;
    0)
      say "Prompt: short hostname"
      run rm -f "$_marker"
      ;;
    *)
      if [ -e "$_marker" ]; then
        info "prompt shows the full domain name (change with --no-fqdn-prompt)"
      fi
      ;;
  esac
}

shell_hint() {
  case ${SHELL:-} in
    */zsh) ;;
    *)
      if have zsh; then
        say "Default shell is ${SHELL:-unknown}; to switch to zsh run:"
        info "chsh -s \"$(command -v zsh)\""
      else
        warn "zsh is not installed"
      fi
      ;;
  esac
}

# ---------------------------------------------------------------- YADR safety net
#
# Before touching anything, save local YADR customisations (uncommitted changes,
# local commits, stashes, untracked files, dirty submodules, hook files) into
# $BACKUP_DIR/yadr-local/. ~/.yadr is only read: no index refresh, no locks.

YADR_FOUND=0
YADR_REPORT=""

yadr_stash_show() {
  yadr_git stash show -p --binary --include-untracked "$1" 2>/dev/null \
    || yadr_git stash show -p --binary "$1"
}

yadr_subgit() {
  GIT_OPTIONAL_LOCKS=0 git --no-optional-locks -c core.fsmonitor=false -C "$YADR_DIR/$_sp" "$@"
}

yadr_git() {
  GIT_OPTIONAL_LOCKS=0 git --no-optional-locks -c core.fsmonitor=false -C "$YADR_DIR" "$@"
}

# yadr_save <relative name> < content : write (or, with --dry-run, measure) it.
# Returns 0 if the content was non-empty.
yadr_save() {
  _ys_file="$YADR_OUT/$1"
  if [ "$DRY_RUN" -eq 1 ]; then
    _ys_n=$(wc -c | tr -d ' ')
  else
    mkdir -p "$(dirname "$_ys_file")"
    cat > "$_ys_file"
    _ys_n=$(wc -c < "$_ys_file" | tr -d ' ')
    [ "$_ys_n" -gt 0 ] || rm -f "$_ys_file"
  fi
  [ "$_ys_n" -gt 0 ] || return 1
  yadr_note "$1 ($_ys_n bytes)"
}

# yadr_capture <relative name> <command...>: save a command's output
# (runs in the current shell, so notes/counters survive; no pipeline subshell)
yadr_capture() {
  _yc_name=$1; shift
  _yc_tmp=$(mktemp "${TMPDIR:-/tmp}/dotfiles-yadr.XXXXXX")
  "$@" > "$_yc_tmp" 2>/dev/null || true
  _yc_rc=0
  yadr_save "$_yc_name" < "$_yc_tmp" || _yc_rc=1
  rm -f "$_yc_tmp"
  return $_yc_rc
}

# yadr_note <line>: add a line to the summary
yadr_note() {
  YADR_REPORT="$YADR_REPORT$1
"
}

# Collects into $YADR_OUT; reads $YADR_DIR and hook files under $YADR_HOME.
# Sets YADR_FOUND to the number of things found.
yadr_collect() {
  YADR_FOUND=0
  YADR_REPORT=""
  _uncommitted=0 _commits=0 _branches=0 _stashes=0 _untracked=0 _subs=0 _hooks=0

  if yadr_git rev-parse --git-dir >/dev/null 2>&1; then
    # 1. staged + unstaged changes, as one patch against HEAD
    _uncommitted=$(yadr_git diff --name-only --ignore-submodules=dirty HEAD 2>/dev/null | grep -c . || true)
    if [ "$_uncommitted" -gt 0 ]; then
      yadr_capture uncommitted.patch yadr_git diff --binary --ignore-submodules=dirty HEAD || true
      yadr_note "  files: $(yadr_git diff --name-only --ignore-submodules=dirty HEAD | tr '\n' ' ')"
    fi

    # 2. local commits ahead of upstream YADR
    _base=""
    for _cand in origin/master master; do
      if yadr_git rev-parse --verify -q "$_cand^{commit}" >/dev/null 2>&1; then
        _base=$_cand
        break
      fi
    done
    if [ -z "$_base" ]; then
      yadr_note "no origin/master or master: local commits not checked"
    else
      _head=$(yadr_git rev-parse --abbrev-ref HEAD 2>/dev/null || echo HEAD)
      _commits=$(yadr_git rev-list --count "$_base..HEAD" 2>/dev/null || echo 0)
      if [ "$_commits" -gt 0 ]; then
        yadr_capture commits.patch yadr_git format-patch --stdout --binary "$_base..HEAD" || true
        yadr_note "  $_commits commit(s) on $_head ahead of $_base: $(yadr_git log --format=%s "$_base..HEAD" | tr '\n' ';')"
      fi
      for _br in $(yadr_git for-each-ref --format='%(refname:short)' refs/heads); do
        [ "$_br" != "$_head" ] || continue
        _n=$(yadr_git rev-list --count "$_base..$_br" 2>/dev/null || echo 0)
        [ "$_n" -gt 0 ] || continue
        _branches=$((_branches + 1))
        yadr_capture "branch-$(echo "$_br" | tr '/' '_').patch" \
          yadr_git format-patch --stdout --binary "$_base..$_br" || true
        yadr_note "  branch $_br: $_n commit(s) ahead of $_base"
      done
    fi

    # 3. stashes
    for _st in $(yadr_git stash list --format=%gd 2>/dev/null); do
      _num=$(echo "$_st" | sed 's/[^0-9]//g')
      yadr_capture "stash-$_num.patch" yadr_stash_show "$_st" || true
      _stashes=$((_stashes + 1))
    done

    # 4. untracked, non-ignored files
    _list=$(yadr_git ls-files --others --exclude-standard)
    if [ -n "$_list" ]; then
      _untracked=$(printf '%s\n' "$_list" | grep -c .)
      yadr_capture untracked-files.txt printf '%s\n' "$_list" || true
      if [ "$DRY_RUN" -eq 1 ]; then
        yadr_note "untracked.tar ($_untracked files)"
      else
        printf '%s\n' "$_list" | (cd "$YADR_DIR" && tar -cf "$YADR_OUT/untracked.tar" -T -) \
          && yadr_note "untracked.tar ($_untracked files)"
      fi
    fi

    # 5. uncommitted changes inside submodules (e.g. zsh/prezto)
    _subpaths=$(git config -f "$YADR_DIR/.gitmodules" --get-regexp '\.path$' 2>/dev/null | awk '{print $2}')
    for _sp in $_subpaths; do
      [ -e "$YADR_DIR/$_sp/.git" ] || continue
      _sname=$(echo "$_sp" | tr '/' '_')
      if yadr_capture "submodule-$_sname.patch" yadr_subgit diff --binary --ignore-submodules=dirty HEAD; then
        _subs=$((_subs + 1))
        yadr_note "  $_sp: $(yadr_subgit diff --name-only HEAD | tr '\n' ' ')"
      fi
    done
  else
    yadr_note "$YADR_DIR is not a git repository: repo checks skipped"
  fi

  # 6. YADR hook files in $HOME (copied, never moved)
  for _hook in .zsh.before .zsh.after .zsh.prompts .vimrc.before .vimrc.after \
               .yadr/vim/after/.vimrc.after .vim/.vundles.local .gvimrc; do
    _hp="$YADR_HOME/$_hook"
    if [ -d "$_hp" ]; then
      for _hf in $(find "$_hp" -type f -size +0 2>/dev/null); do
        _hooks=$((_hooks + 1))
        _rel=${_hf#"$YADR_HOME"/}
        yadr_save "home-hooks/$_rel" < "$_hf" || true
      done
    elif [ -f "$_hp" ] && [ -s "$_hp" ]; then
      _hooks=$((_hooks + 1))
      yadr_save "home-hooks/$_hook" < "$_hp" || true
    fi
  done
  if [ -f "$YADR_HOME/.secrets" ]; then
    # names only, never values; ~/.secrets is still sourced by the new zshrc
    yadr_note "~/.secrets exists (kept; still sourced). Variables: $(sed -n 's/^[[:space:]]*\(export[[:space:]]\{1,\}\)\{0,1\}\([A-Za-z_][A-Za-z0-9_]*\)=.*/\2/p' "$YADR_HOME/.secrets" | tr '\n' ' ')"
  fi

  YADR_COUNTS="uncommitted files: $_uncommitted, local commits: $_commits, other branches: $_branches, stashes: $_stashes, untracked files: $_untracked, dirty submodules: $_subs, hook files: $_hooks"
  YADR_FOUND=$((_uncommitted + _commits + _branches + _stashes + _untracked + _subs + _hooks))
  if [ "$YADR_FOUND" -gt 0 ]; then
    _yreport=$YADR_REPORT
    yadr_capture summary.txt printf 'YADR local customisations (%s)\n%s\n%s' "$(date)" "$YADR_COUNTS" "$_yreport" || true
    YADR_REPORT=$_yreport
  fi
}

YADR_WARNING=""

yadr_check() {
  YADR_DIR="$HOME/.yadr"
  YADR_HOME="$HOME"
  YADR_OUT="$BACKUP_DIR/yadr-local"
  [ -d "$YADR_DIR" ] || return 0
  if [ -e "$STATE_DIR/yadr-checked" ]; then
    info "~/.yadr: already checked ($(cat "$STATE_DIR/yadr-checked")); delete $STATE_DIR/yadr-checked to re-check"
    return 0
  fi
  say "Checking ~/.yadr for local customisations (read-only)"
  yadr_collect
  if [ "$YADR_FOUND" -eq 0 ]; then
    info "~/.yadr: no local customisations found"
    return 0
  fi
  if [ "$DRY_RUN" -eq 1 ]; then
    YADR_WARNING="~/.yadr has local customisations ($YADR_COUNTS); would save them to $YADR_OUT"
  else
    YADR_WARNING="~/.yadr has local customisations ($YADR_COUNTS); saved to $YADR_OUT (see summary.txt)"
  fi
  warn "$YADR_WARNING"
  printf '%s' "$YADR_REPORT" | sed 's/^/    /'
  info "Port anything you still want into this repo or the *.local files before relying on the new setup."
  if [ "$DRY_RUN" -eq 0 ] && [ "$ASSUME_YES" -eq 0 ] && [ -t 0 ] && [ -t 1 ]; then
    printf 'Continue installing? [y/N] '
    read -r _answer || _answer=""
    case $_answer in
      y|Y|yes|YES) ;;
      *) say "Aborted. Nothing was linked; the saved customisations are in $YADR_OUT"; exit 1 ;;
    esac
  fi
}

# ---------------------------------------------------------------- actions

do_install() {
  say "Installing dotfiles from $DOTFILES into $HOME$( [ "$MINIMAL" -eq 1 ] && echo ' (minimal)')"
  ensure_git
  yadr_check
  submodules
  packages
  symlinks
  prompt_host
  migrate_history
  import_fasd
  ruby_gems install
  vim_plugins +PlugInstall
  shell_hint
  if [ "$DRY_RUN" -eq 0 ] && [ -d "$HOME/.yadr" ] && [ ! -e "$STATE_DIR/yadr-checked" ]; then
    mkdir -p "$STATE_DIR" && date > "$STATE_DIR/yadr-checked"
  fi
  [ -z "$YADR_WARNING" ] || warn "$YADR_WARNING"
  say "Done.$( [ -d "$BACKUP_DIR" ] && echo " Replaced files were moved to $BACKUP_DIR")"
}

do_update() {
  say "Updating $DOTFILES"
  ensure_git
  if git -C "$DOTFILES" rev-parse --abbrev-ref --symbolic-full-name '@{u}' >/dev/null 2>&1; then
    run git -C "$DOTFILES" pull --ff-only || warn "git pull --ff-only failed"
  else
    info "no upstream branch configured: skipping git pull"
  fi
  # Move Prezto to upstream master, then check out the nested submodules at the
  # commits Prezto pins (rather than their own remote tips).
  run git -C "$DOTFILES" submodule update --init --remote zsh/prezto \
    && run git -C "$DOTFILES/zsh/prezto" submodule update --init --recursive \
    || warn "Prezto submodule update failed"
  if ! git -C "$DOTFILES" diff --quiet -- zsh/prezto 2>/dev/null; then
    info "Prezto moved: review and commit the new gitlink:"
    info "  git -C \"$DOTFILES\" add zsh/prezto && git -C \"$DOTFILES\" commit -m 'Update Prezto'"
  fi
  symlinks
  prompt_host
  import_fasd
  vim_plugins +PlugUpgrade +PlugUpdate
  if [ "$PACKAGES" -eq 1 ] && [ "$OS" = Darwin ]; then
    packages_macos
  fi
  ruby_gems update
  say "Done."
}

do_uninstall() {
  say "Removing symlinks that point into $DOTFILES"
  MINIMAL=0
  all_links | while read -r _from _to; do
    unlink_ours "$_to"
  done
  links_macos | while read -r _from _to; do
    unlink_ours "$_to"
  done
  info "Backups (if any) are in $HOME/.dotfiles-backup/; restore them by hand."
}

# DOTFILES_SOURCE_ONLY=1 . ./install.sh  -> define functions only (for testing)
[ "${DOTFILES_SOURCE_ONLY:-0}" = 1 ] && return 0

case $ACTION in
  install) do_install ;;
  update) do_update ;;
  uninstall) do_uninstall ;;
esac
