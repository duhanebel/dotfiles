# dotfiles

zsh (Prezto) + Vim + tmux + git for macOS and Linux. This repo was extracted from a
10-year-old [YADR](https://github.com/skwp/dotfiles) install. It keeps the same prompt,
key bindings and aliases and drops everything that wasn't used. Prezto tracks upstream
master, vim-plug replaces Vundle, ALE replaces syntastic/neocomplete, and one plain
POSIX `install.sh` links everything into `$HOME` and can be re-run safely.

This README is the user guide and the reference. Every alias, key binding and plugin
listed below was taken from a freshly installed environment (macOS, `./install.sh
--no-packages`), not from memory. macOS-only items are tagged ****.

## Contents

- [Quick start](#quick-start)
- [Migrating a Mac from YADR](#migrating-a-mac-from-yadr)
- [Repo layout](#repo-layout)
- [How it's wired](#how-its-wired)
- [Customising: local, untracked files](#customising-local-untracked-files)
- Reference
  - [Zsh](#zsh): [Prezto modules](#prezto-modules), [prompt](#prompt), [key bindings](#key-bindings), [aliases](#aliases), [functions](#functions-and-widgets), [tools](#tool-integrations)
  - [Git](#git)
  - [Vim](#vim): [plugins](#plugins), [key maps](#key-maps), [commands](#commands)
  - [tmux](#tmux)
  - [Language support](#language-support)
  - [Other dotfiles](#other-dotfiles)
  - [Homebrew packages](#homebrew-packages-brewfile)
- [Changes from YADR](#changes-from-yadr)
- [Updating](#updating)
- [Troubleshooting](#troubleshooting)
- [Learning zsh](#learning-zsh)
- [Credits](#credits)

---

## Quick start

```sh
git clone --recursive <this repo> ~/Development/dotfiles
cd ~/Development/dotfiles
./install.sh --dry-run       # see what would happen first
./install.sh
```

| command | what it does |
|---|---|
| `./install.sh` | Full install: Prezto submodule, packages, symlinks, history migration, Ruby gems, vim plugins. macOS installs packages with `brew bundle`. Linux uses apt-get/dnf/pacman when it has root or passwordless sudo. |
| `./install.sh --minimal` | For servers: links zsh, vim, tmux, git and inputrc only. Implies `--no-packages`. |
| `./install.sh --no-packages` | Symlinks and vim plugins only. No system packages or gems. |
| `./install.sh --dry-run` (`-n`) | Prints every action and changes nothing. |
| `./install.sh --yes` (`-y`) | Doesn't ask before continuing when `~/.yadr` has local customisations. |
| `./install.sh update` | `git pull --ff-only`, bump Prezto, relink, `:PlugUpgrade`/`:PlugUpdate`, `brew bundle` , update gems. See [Updating](#updating). |
| `./install.sh uninstall` | Removes only the symlinks that point into this repo. Backups are kept. |
| `./install.sh --help` | Prints usage. |

You can combine flags, e.g. `./install.sh update --no-packages`.

**macOS:** install [Homebrew](https://brew.sh) first. Without it the installer prints the
install command and the `brew bundle` line to run afterwards, and carries on.

**Linux (full):** with root or passwordless sudo, it installs `zsh vim tmux git ripgrep
ctags shellcheck zoxide pipx npm`, clang tools, `cppcheck bear nasm` (package names
vary by distro). It then installs, without sudo: zoxide (upstream installer into
`~/.local/bin` if there's no package), tmuxp/ruff/pyright (pipx), asm-lsp (`cargo
install`), and bash-language-server (`npm -g`, only if the npm prefix is writable). It
warns about anything still missing.

**Linux (minimal):** `./install.sh --minimal` installs no packages and links only
`.zsh*`, `.zprezto`, `.vimrc`, `.vim`, `.tmux.conf`, `.gitconfig`, `.gitignore`, `.inputrc`.

**Behaviour:**

- The installer is plain POSIX `sh` (macOS `/bin/sh`, dash, bash). It is idempotent,
  so a second run does nothing.
- If a file it manages already exists and isn't already its symlink, it moves it into
  `~/.dotfiles-backup/<timestamp>/`. That includes old symlinks into `~/.yadr`. Any other
  symlink in `~` that points into `~/.yadr` (e.g. `~/.rdebugrc`) is moved there too.
  It never deletes `~/.yadr`.
- It respects `$HOME`, so you can try it on a scratch home:
  `HOME=/tmp/h ./install.sh --no-packages`.
- If your login shell isn't zsh, it prints the `chsh -s …` command for you to run.
- One-off migrations, each recorded in `~/.local/state/dotfiles/`:
  - `~/.zhistory` is copied to `~/.zsh_history` (marker `zhistory-migrated`).
  - `~/.fasd` is imported into zoxide once zoxide is installed (marker `fasd-imported`).
    This happens on install or `update`.
  - `safe.directory` entries from an old real `~/.gitconfig` move to `~/.gitconfig.local`.

**Uninstall:** `./install.sh uninstall`. Then restore whatever you want from
`~/.dotfiles-backup/<timestamp>/` by hand.

## Migrating a Mac from YADR

1. Clone this repo and run `./install.sh --dry-run` first.
2. Before it changes anything, the installer reads `~/.yadr` and lists your local
   customisations. It only runs read-only git commands, so `.git` is never written. It
   looks for:
   - uncommitted changes
   - commits ahead of `origin/master` (or `master`) and other local branches
   - stashes and untracked files
   - dirty submodules (e.g. a `zsh/prezto` edit)
   - non-empty YADR hook files (`~/.zsh.before`, `~/.zsh.after`, `~/.zsh.prompts`,
     `~/.vimrc.before`, `~/.vimrc.after`, `~/.gvimrc`, `~/.vim/.vundles.local`, …)

   For `~/.secrets` it reports only that the file exists and the variable names, never
   the values.
3. A real run saves these to `~/.dotfiles-backup/<timestamp>/yadr-local/`:

   | file | contents | how to re-apply |
   |---|---|---|
   | `uncommitted.patch` | uncommitted changes, against YADR's HEAD | `git apply` |
   | `commits.patch`, `branch-*.patch` | local commits and branches | `git am` |
   | `stash-N.patch` | stashes | `git apply` |
   | `untracked.tar`, `untracked-files.txt` | untracked files | `tar -xf` |
   | `submodule-*.patch` | dirty submodules | `git apply` |
   | `home-hooks/` | copies of the hook files | |
   | `summary.txt` | everything found | |

   In a terminal it then asks `Continue installing? [y/N]`. Answering no stops before
   anything is linked. Without a terminal it continues and repeats the warning at the
   end. `--yes` skips the question.
4. Port what you still want into this repo, or into the
   [local files](#customising-local-untracked-files).
5. The check runs once per machine. Delete `~/.local/state/dotfiles/yadr-checked` to
   run it again.
6. **Close every old terminal after the cut-over.** Shells still running the old setup
   keep writing history to `~/.zhistory`.

## Repo layout

```
install.sh            installer (install | update | uninstall)
Brewfile              Homebrew packages (macOS)
zsh/
  zshenv zprofile zshrc zlogin zlogout zpreztorc   -> ~/.zshenv ~/.zprofile ...
  prezto/             upstream Prezto, git submodule (branch master) -> ~/.zprezto
  prompts/            prompt_skwp_setup (wins over Prezto's own copy)
  conf.d/             *.zsh, sourced in order after Prezto
    10-prezto-compat.zsh   2016-Prezto behaviours kept on top of upstream
    20-path.zsh            PATH de-dup, ~/.local/bin first
    30-aliases.zsh         shell + git aliases
    31-global-aliases.zsh  global aliases, fn()
    40-keybindings.zsh     vi mode, ^A ^E ^R ^X^L, numpad
    50-tools.zsh           zmv, noglob git, grep colours, zoxide, kubectl, iTerm2
    60-macos.zsh           macOS-only aliases
    70-prompt.zsh          prompt skwp
    90-secrets.zsh         sources ~/.secrets
vim/                  -> ~/.vim   (vimrc -> ~/.vimrc)
  vimrc  plugins.vim  autoload/plug.vim (vendored vim-plug)
  settings/*.vim      one file per topic/plugin, sourced alphabetically
  after/plugin/local.vim   sources ~/.vimrc.local
  ftdetect/asm.vim  ftplugin/gitcommit.vim
  plugged/ backups/   git-ignored: plugins, persistent undo
tmux/
  tmux.conf           -> ~/.tmux.conf
  tmuxp/              -> ~/.config/tmuxp (session YAMLs, README, example.yaml)
git/
  gitconfig gitignore -> ~/.gitconfig ~/.gitignore
  macos.gitconfig     -> ~/.gitconfig.macos (macOS only)
misc/
  inputrc             -> ~/.inputrc
  editrc gemrc pryrc  -> ~/.editrc ~/.gemrc ~/.pryrc        (not with --minimal)
  ctags.d/default.ctags -> ~/.ctags.d/default.ctags          (not with --minimal)
```

## How it's wired

**zsh**, in load order:

1. `~/.zshenv` (every shell). If this is a non-login shell at `SHLVL` 1, it sources `~/.zprofile`.
2. `~/.zprofile` (login). Sets `BROWSER=open`  and `EDITOR`/`VISUAL`/`PAGER` defaults,
   `LANG`, puts `/usr/local/{bin,sbin}` first in `path`, sets `LESS='-F -g -i -M -R -S -w -X
   -z-4'`, `lesspipe`, `TMPDIR`/`TMPPREFIX`, then runs `brew shellenv` for the first
   Homebrew it finds (`/opt/homebrew`, `/usr/local`, Linuxbrew).
3. `~/.zshrc` (interactive). It sets `$DOTFILES` to the repo root (resolved through the
   symlink), then runs:
   1. `~/.zprezto/init.zsh`, which loads the modules listed in `~/.zpreztorc`;
   2. `zsh/conf.d/*.zsh`, in lexical order;
   3. `~/.zshrc.local`, if it exists.
4. `~/.zlogin` (login, after zshrc). Compiles the completion dump in the background and
   prints `fortune -s` if fortune is installed.
5. `~/.zlogout`: "Thank you. Come again!"

**vim:** `~/.vimrc` runs in this order:

1. `~/.vimrc.before`
2. general settings and `mapleader=,`
3. `g:ale_completion_enabled`
4. `plugins.vim` (vim-plug, into `~/.vim/plugged`)
5. `packadd! matchit`
6. options
7. every `settings/*.vim` alphabetically. `yadr-keymap-mac.vim` loads everywhere except
   Linux and `yadr-keymap-linux.vim` only on Linux.

Then Vim loads the plugins, and finally `after/plugin/local.vim` sources `~/.vimrc.local`.
That file loads last, so its maps override plugin maps.

**tmux:** `~/.tmux.conf`, then `~/.tmux.conf.local` (`source-file -q`).

**git:** `~/.gitconfig` includes `~/.gitconfig.macos`, `~/.gitconfig.user` and
`~/.gitconfig.local`, in that order. Git ignores include files that don't exist.

## Customising: local, untracked files

None of these files are in the repo. Create the ones you need.

| file | loaded by | use it for |
|---|---|---|
| `~/.zshrc.local` | `zshrc`, last | machine-specific zsh: aliases, PATH, overrides |
| `~/.secrets` | `conf.d/90-secrets.zsh` | `export TOKEN=…` env vars (API tokens) |
| `~/.vimrc.before` | `vimrc`, first | settings needed before plugins load (e.g. `g:yadr_disable_solarized_enhancements`) |
| `~/.vimrc.local` | `vim/after/plugin/local.vim` | vim settings/maps after all plugins (can override plugin maps) |
| `~/.tmux.conf.local` | `tmux.conf`, last | tmux overrides |
| `~/.gitconfig.user` | `gitconfig` `[include]` | `[user] name = … / email = …` |
| `~/.gitconfig.local` | `gitconfig` `[include]`, last | machine-specific git, e.g. `[safe] directory = …` |

To change something for every machine, edit the repo. To turn off one Prezto
compatibility tweak, delete its line in `zsh/conf.d/10-prezto-compat.zsh`.

---

# Reference

## Zsh

### Prezto modules

Prezto is a submodule at `zsh/prezto` that tracks
[sorin-ionescu/prezto](https://github.com/sorin-ionescu/prezto) master. `~/.zpreztorc`
loads these modules, in this order:

| module | what it does here |
|---|---|
| [environment](https://github.com/sorin-ionescu/prezto/tree/master/modules/environment) | general shell options, smart URL quoting, bracketed paste, `less`/termcap colours |
| [terminal](https://github.com/sorin-ionescu/prezto/tree/master/modules/terminal) | sets the terminal tab/window title (`auto-title 'yes'`) |
| [editor](https://github.com/sorin-ionescu/prezto/tree/master/modules/editor) | ZLE key bindings: loaded in emacs style, then switched to vi by `40-keybindings.zsh` |
| [history](https://github.com/sorin-ionescu/prezto/tree/master/modules/history) | history options (`SHARE_HISTORY`, de-dup…), `HISTFILE=~/.zsh_history`, `history-stat` |
| [directory](https://github.com/sorin-ionescu/prezto/tree/master/modules/directory) | `AUTO_CD`, `AUTO_PUSHD`, `-`, `d`, `1`…`9` |
| [spectrum](https://github.com/sorin-ionescu/prezto/tree/master/modules/spectrum) | 256-colour helper arrays (`$FG`, `$BG`) |
| [utility](https://github.com/sorin-ionescu/prezto/tree/master/modules/utility) | `ls`/`grep` colours, `nocorrect`/`noglob` wrappers, safe-ops `-i` aliases, coloured `diff`/`make`/`wdiff`, misc functions |
| [completion](https://github.com/sorin-ionescu/prezto/tree/master/modules/completion) | zsh-completions + completion styles (case-insensitive, menus) |
| [archive](https://github.com/sorin-ionescu/prezto/tree/master/modules/archive) | `archive`, `unarchive`, `lsarchive` |
| [git](https://github.com/sorin-ionescu/prezto/tree/master/modules/git) | ~190 `g*` aliases, `git-info` for the prompt, helper commands |
| [osx](https://github.com/sorin-ionescu/prezto/tree/master/modules/osx)  | `cdf`, `pushdf`, `pfd`, `pfs`, `ql`, `mand`, `manp`, `tab`… (no-op on Linux) |
| [ruby](https://github.com/sorin-ionescu/prezto/tree/master/modules/ruby) | initialises **rbenv**, `ruby-info` for the prompt, `rb*` bundler aliases |
| [syntax-highlighting](https://github.com/sorin-ionescu/prezto/tree/master/modules/syntax-highlighting) | fish-style command-line highlighting |
| [history-substring-search](https://github.com/sorin-ionescu/prezto/tree/master/modules/history-substring-search) | type part of a command, then Up/Down (or `k`/`j` in vicmd) |
| [ssh](https://github.com/sorin-ionescu/prezto/tree/master/modules/ssh) (**Linux only**) | starts/reuses `ssh-agent`. Skipped on macOS, where launchd/Keychain provide the agent |
| [prompt](https://github.com/sorin-ionescu/prezto/tree/master/modules/prompt) | prompt system. Theme is `off`, because `70-prompt.zsh` runs `prompt skwp` |

Other `zpreztorc` settings: case-insensitive matching (`case-sensitive 'no'`), colour
on, editor `key-bindings 'emacs'` (vi is switched on later), and `ssh-agent forwarding
'yes'`.

#### Compatibility overrides (`zsh/conf.d/10-prezto-compat.zsh`)

YADR pinned a 2016 Prezto fork. Each line in this file keeps one 2016 behaviour on top
of upstream. Delete a line to get upstream's behaviour.

| override | effect here | what upstream would do |
|---|---|---|
| `zstyle ':prezto:module:git:info' verbose 'yes'` | the prompt shows added/deleted/modified/untracked dots | non-verbose git-info: branch/ahead/behind only |
| `bindkey -M vicmd 'v' edit-command-line` | `Esc v` edits the command line in `$VISUAL` | `v` is visual mode (edit-command-line moves to `^X^E`) |
| `bindkey -M vicmd '#' pound-insert` | `Esc #` comments out the line and accepts it | `vi-pound-insert`: toggles the comment and doesn't accept |
| `setopt AUTO_NAME_DIRS` | a parameter holding an absolute path becomes `~name` | option unset |
| `alias gwC='git clean -f'` | removes untracked files only | `git clean -d --force` (also removes untracked dirs) |
| `alias sl='ls'` | typo guard | no `sl` alias |
| `unfunction trash` | no `trash` function | `trash` moves files to the macOS Trash |

These upstream changes were **adopted** on purpose, so there's no override for them:

- `Ctrl-_` in vi insert mode is undo (2016: unbound).
- `INC_APPEND_HISTORY` is no longer set. `SHARE_HISTORY` still shares history live.
- `INTERACTIVE_COMMENTS` is set, so `# text` at the prompt is a comment.
- `gpf` is `git push --force-with-lease` and `gpF` is `git push --force`.
- `gSu` is `git submodule update --remote --recursive`.
- `run-help` is zsh's real `run-help` (2016: `alias run-help=man`).
- The history file is `~/.zsh_history` (install.sh migrated `~/.zhistory` once).
- `Ctrl-Space` (`^@`) in vi insert mode expands glob aliases (2016: unbound).
- `BRACE_CCL` isn't set, so `{abc}` stays literal (2016: expanded to `a b c`).

### Prompt

The prompt is **skwp**, in `zsh/prompts/prompt_skwp_setup`. `conf.d/70-prompt.zsh` puts
that directory first in `fpath`, so this copy wins over Prezto's.

```
user@host ~/path (branch●●●●) $                                  [3.3.0]
```

- Purple `%n`, orange `%m`, green `%~`.
- In a git repo: `(branch)` in turquoise, followed by dots for **added** (green),
  **deleted** (orange), **modified** (hot pink) and **untracked** (purple) files.
- `RPROMPT`: the active Ruby version from `ruby-info` (rbenv), in blue.
- Terminals without 256 colours get the basic cyan/yellow/magenta/red/green palette.
- Unlike YADR's copy, it doesn't write `prompt.showinfo` into every repo's
  `.git/config`. Branch names are shown literally, never evaluated.

### Key bindings

The shell runs in **vi mode** (`bindkey -v`), and `EDITOR`/`VISUAL` are `vim`. Esc
switches to command mode (`vicmd`). This table leaves out standard vi motions and
self-insert keys.

**Insert mode (`viins`, also the `main` keymap)**

| key | action | from |
|---|---|---|
| `Ctrl-A` / `Ctrl-E` | beginning / end of line | this repo (YADR) |
| `Ctrl-R` | `history-incremental-search-backward` | this repo (YADR) |
| `Ctrl-X Ctrl-L` | insert the **output of the last command** (re-runs it) | this repo (YADR) |
| numpad `0` `.` Enter (`^[Op` `^[Ol` `^[OM`) | type `0` / `.` / Enter | this repo (YADR) |
| `Ctrl-X Ctrl-S` | prepend `sudo ` to the line | Prezto editor |
| `Ctrl-Space` (`^@`) | expand aliases (incl. global) under the cursor | Prezto editor |
| `Ctrl-_` | undo | Prezto editor |
| `Ctrl-Q`, `Esc q`, `Esc Q` | `push-line-or-edit`: stash the line, run another, get it back | Prezto editor |
| `Esc e` / `Esc E` | `expand-cmd-path`: replace the command with its full path | Prezto editor |
| `Esc m` / `Esc M` | `copy-prev-shell-word` | Prezto editor |
| `Tab` | complete, with a "…" indicator while it works | Prezto editor |
| `Shift-Tab` | previous completion in the menu | Prezto editor |
| Up / Down (`^[OA` `^[OB`) | history-substring-search up / down | Prezto history-substring-search |
| `Ctrl-Left` / `Ctrl-Right`, `Esc Esc ←/→` | word back / forward | Prezto editor |
| `Insert` / `Delete` | overwrite mode / delete char | Prezto editor |
| `Space` | `magic-space` (expands `!!` history refs) | Prezto editor |
| `Ctrl-D` / `Ctrl-G` | list choices / list expansions | zsh |
| `Ctrl-U` / `Ctrl-W` / `Ctrl-H` | kill line / word / char backwards | zsh |
| `Ctrl-L` | clear screen | zsh |
| `Esc` | to command mode | zsh |

**Command mode (`vicmd`)**

| key | action | from |
|---|---|---|
| `v` | edit the command line in `$VISUAL` | compat override |
| `Ctrl-X Ctrl-E` | edit the command line in `$VISUAL` | Prezto editor |
| `#` | comment out the line and accept it (saved in history) | compat override |
| `k` / `j`, Up / Down | history-substring-search up / down | Prezto history-substring-search |
| `/` / `?` | history pattern search forward / backward | Prezto editor |
| `u` / `Ctrl-R` | undo / redo | Prezto editor |
| `V` | visual line mode | zsh |
| `ga` | `what-cursor-position` | zsh |
| `gg` / `G` | first / last history line | zsh |
| `gu` `gU` `g~` (`guu` `gUU` `g~~`) | lower / upper / swap case | zsh |
| `Ctrl-P` / `Ctrl-N` | up / down history | zsh |
| `=` / `Ctrl-D` | list choices | zsh |

### Aliases

There are **380** aliases in a loaded shell on macOS: 9 global, 103 regular ones from
this repo, 267 from Prezto modules, and zsh's own `which-command=whence`. `zz` (repo) is
defined only when zoxide is installed. Run `sa <text>` (Prezto) to search them.

#### From this repo

Where a repo alias has the same name as a Prezto alias, the repo wins, because conf.d
loads after Prezto.

**Processes, listing, moving around** (`30-aliases.zsh`)

| alias | expands to | notes |
|---|---|---|
| `psa` | `ps aux` | |
| `psg` | `ps aux \| grep ` | `psg ruby` |
| `psr` | `ps aux \| grep ruby` | |
| `cdb` | `cd -` | |
| `cls` | `clear;ls` | |
| `cl` | `clear` | |
| `df` | `df -h` | overrides Prezto `df -kh` |
| `du` | `du -h -d 2` | overrides Prezto `du -kh` |
| `ls` | macOS: `ls -Gh` · Linux: `ls --color=auto` | overrides Prezto |
| `ll` | macOS: `ls -alGh` · Linux: `ls -alh --color=auto` | overrides Prezto `ls -lh`. Prezto's `la lr lk lt lc lu lm` build on it |
| `lsg` | `ll \| grep` | `lsg foo`: list and filter |
| `lh` | `ls -alt \| head` | the most recently modified files |
| `l` | `less` | overrides Prezto `ls -1A` |
| `less` | `less -r` | raw control chars |
| `tf` | `tail -f` | |
| `screen` | `TERM=screen screen` | |
| `gz` | `tar -zcvf` | `gz out.tgz dir/` |
| `ka9` | `killall -9` | |
| `k9` | `kill -9` | |
| `:q` | `exit` | |
| `myip` | `ifconfig \| grep -oh "10\.[0-9]*.[0-9]*.[0-9]*" \| grep -v ".255"` | only finds 10.x addresses |

**Editing these dotfiles** (`30-aliases.zsh`)

| alias | expands to | notes |
|---|---|---|
| `ae` | `vim $DOTFILES/zsh/conf.d/30-aliases.zsh` | alias edit |
| `ar` | `source $DOTFILES/zsh/conf.d/30-aliases.zsh` | alias reload (this shell) |
| `gar` | `killall -HUP -u "$USER" zsh` | reload aliases in **all** running zsh (a `TRAPHUP` re-sources the file) |
| `ve` | `vim ~/.vimrc` | |
| `ze` | `vim ~/.zshrc` | |

**Git shortcuts (30-aliases.zsh)**

Many of these call [git config aliases](#git-config-aliases) (`git co`, `git ci`, `git l`…).

| alias | expands to | notes |
|---|---|---|
| `gs` | `git status` | overrides Prezto (`git stash`) |
| `gst`, `gstsh` | `git stash` | |
| `gsp` | `git stash pop` | |
| `gsa` | `git stash apply` | |
| `gsh`, `gshw`, `gshow` | `git show` | |
| `gi` | `vim .gitignore` | |
| `gcm`, `gcim` | `git ci -m` | |
| `gci` | `git ci` | = `git commit` |
| `gco`, `co` | `git co` | = `git checkout` |
| `gcp` | `git cp` | = `git cherry-pick -x` |
| `ga` | `git add -A` | |
| `gap` | `git add -p` | |
| `guns` | `git unstage` | = `git reset HEAD` |
| `gunc` | `git uncommit` | = `git reset --soft HEAD^` |
| `gm` | `git merge` | |
| `gms` | `git merge --squash` | |
| `gam` | `git amend --reset-author` | |
| `grv` | `git remote -v` | |
| `grr` | `git remote rm` | |
| `grad` | `git remote add` | |
| `gr` | `git rebase` | |
| `gra` | `git rebase --abort` | |
| `ggrc` | `git rebase --continue` | |
| `gbi` | `git rebase --interactive` | |
| `gl`, `glg`, `glog` | `git l` | graph log |
| `gf`, `gfch` | `git fetch` | |
| `gfp` | `git fetch --prune` | |
| `gfa` | `git fetch --all` | |
| `gfap` | `git fetch --all --prune` | |
| `gd` | `git diff` | overrides Prezto (`git ls-files`) |
| `gdc` | `git diff --cached -w` | |
| `gds` | `git diff --staged -w` | |
| `gb` | `git b` | = `git branch -v` |
| `grb` | `git recent-branches` | 15 most recent branches |
| `gpub` | `grb publish` | legacy (git_remote_branch syntax) |
| `gtr` | `grb track` | legacy (git_remote_branch syntax) |
| `gpl` | `git pull` | |
| `gplr` | `git pull --rebase` | |
| `gps` | `git push` | |
| `gpsh` | ``git push -u origin `git rev-parse --abbrev-ref HEAD` `` | push and track the current branch |
| `gnb` | `git nb` | = `git checkout -b` |
| `grs` | `git reset` | |
| `grsh` | `git reset --hard` | |
| `gcln` | `git clean` | |
| `gclndf` | `git clean -df` | |
| `gclndfx` | `git clean -dfx` | |
| `gsm` | `git submodule` | |
| `gsmi` | `git submodule init` | |
| `gsmu` | `git submodule update` | |
| `gt` | `git t` | = `git tag -n` |
| `gbg` / `gbb` | `git bisect good` / `bad` | |
| `gdmb` | `git branch --merged \| grep -v "\*" \| xargs -n 1 git branch -d` | delete merged branches |
| `hpr` | `hub pull-request` | needs `hub` |
| `spb` | ``git checkout -b `sp \| tail -2 \| grep '#' \| …` `` | branch named after the current Sprintly item (legacy) |
| `sp` | `sprintly` | legacy |
| `sgi` | `sudo gem install --no-ri --no-rdoc` | legacy (modern gem rejects `--no-ri`) |

**Prezto compat** (`10-prezto-compat.zsh`)

| alias | expands to |
|---|---|
| `gwC` | `git clean -f` |
| `sl` | `ls` |

**Tools** (`50-tools.zsh`)

| alias | expands to | notes |
|---|---|---|
| `git` | `noglob git` | so `ga *foo*` passes the pattern to git |
| `rm` | `nocorrect rm` | overrides Prezto's safe-ops `rm -i`. **`rm` doesn't prompt.** Use `rmi` for that |
| `zmv` | `noglob zmv -W` | `zmv *.txt *.md` |
| `zz` | `zi` | interactive zoxide; only when zoxide is installed |

**macOS** (`60-macos.zsh`)

| alias | expands to |
|---|---|
| `vim`  | `mvim` (only if `mvim` exists, i.e. MacVim's terminal vim) |
| `brewu`  | `brew update && brew upgrade && brew cleanup && brew doctor` |
| `ibrew`  | `arch --x86_64 /usr/local/Homebrew/bin/brew` (Intel Homebrew under Rosetta) |
| `showFiles` / `hideFiles`  | show / hide dotfiles in Finder (`defaults write … AppleShowAllFiles`; restarts Finder) |
| `todo`  | `open nvalt://find/todo` (nvALT) |
| `portforward`  | `sudo ipfw add 1000 forward 127.0.0.1,3000 ip from any to any 80 in` (legacy: ipfw is gone from modern macOS) |

**Global aliases** (`31-global-aliases.zsh`). These expand anywhere on the line.

| alias | expands to | example |
|---|---|---|
| `...` | `../..` | `cd ...` |
| `....` | `../../..` | |
| `.....` | `../../../..` | |
| `C` | `\| wc -l` | `ls C` |
| `G` | `\| grep` | `ps aux G ruby` |
| `H` | `\| head` | |
| `L` | `\| less` | |
| `N` | `\| /dev/null` | (pipes into /dev/null, as in YADR) |
| `S` | `\| sort` | |

#### From Prezto modules

These tables show the values from a loaded shell on macOS. On Linux, `o` is `xdg-open`,
`pbcopy`/`pbpaste` map to xclip/xsel, and `topc`/`topm` sort by `%CPU`/`%MEM`. Aliases
that this repo redefines are listed under each table.

<details><summary><b>utility</b> (50 aliases) · <a href="https://github.com/sorin-ionescu/prezto/tree/master/modules/utility">README</a></summary>

| alias | expands to |
|---|---|
| `_` | `sudo` |
| `ack` | `nocorrect ack` |
| `b` | `${(z)BROWSER}` |
| `bower` | `noglob bower` |
| `cd` | `nocorrect cd` |
| `cp` | `nocorrect cp -i` |
| `cpi` | `nocorrect cp -i` |
| `diffu` | `diff --unified` |
| `e` | `${(z)VISUAL:-${(z)EDITOR}}` |
| `ebuild` | `nocorrect ebuild` |
| `fc` | `noglob fc` |
| `find` | `noglob find` |
| `ftp` | `noglob ftp` |
| `gcc` | `nocorrect gcc` |
| `get` | `curl --continue-at - --location --progress-bar --remote-name --remote-time` |
| `gist` | `nocorrect gist` |
| `grep` | `nocorrect grep --color=auto` |
| `heroku` | `nocorrect heroku` |
| `history` | `noglob history` |
| `http-serve` | `python3 -m http.server` |
| `la` | `ll -A` |
| `lc` | `lt -c` |
| `lk` | `ll -Sr` |
| `lm` | `la \| "$PAGER"` |
| `ln` | `nocorrect ln -i` |
| `lni` | `nocorrect ln -i` |
| `locate` | `noglob locate` |
| `lr` | `ll -R` |
| `lt` | `ll -tr` |
| `lu` | `lt -u` |
| `man` | `nocorrect man` |
| `mkdir` | `nocorrect mkdir -p` |
| `mv` | `nocorrect mv -i` |
| `mvi` | `nocorrect mv -i` |
| `mysql` | `nocorrect mysql` |
| `o` | `open` |
| `p` | `${(z)PAGER}` |
| `pbc` | `pbcopy` |
| `pbp` | `pbpaste` |
| `po` | `popd` |
| `pu` | `pushd` |
| `rake` | `noglob rake` |
| `rmi` | `nocorrect rm -i` |
| `rsync` | `noglob rsync` |
| `sa` | `alias \| grep -i` |
| `scp` | `noglob scp` |
| `sftp` | `noglob sftp` |
| `topc` | `top -o cpu` |
| `topm` | `top -o vsize` |
| `type` | `type -a` |

Overridden by this repo (see above): `df`, `du`, `l`, `ll`, `ls`, `rm`.

</details>

<details><summary><b>directory</b> (11 aliases) · <a href="https://github.com/sorin-ionescu/prezto/tree/master/modules/directory">README</a></summary>

| alias | expands to |
|---|---|
| `-` | `cd -` |
| `1` | `cd +1` |
| `2` | `cd +2` |
| `3` | `cd +3` |
| `4` | `cd +4` |
| `5` | `cd +5` |
| `6` | `cd +6` |
| `7` | `cd +7` |
| `8` | `cd +8` |
| `9` | `cd +9` |
| `d` | `dirs -v` |

</details>

<details><summary><b>history</b> (1 alias) · <a href="https://github.com/sorin-ionescu/prezto/tree/master/modules/history">README</a></summary>

| alias | expands to |
|---|---|
| `history-stat` | `history 0 \| awk ''{print $2}'' \| sort \| uniq -c \| sort -n -r \| head` |

</details>

<details><summary><b>osx</b> (2 aliases) · <a href="https://github.com/sorin-ionescu/prezto/tree/master/modules/osx">README</a></summary>

| alias | expands to |
|---|---|
| `cdf` | `cd "$(pfd)"` |
| `pushdf` | `pushd "$(pfd)"` |

</details>

<details><summary><b>ruby</b> (10 aliases) · <a href="https://github.com/sorin-ionescu/prezto/tree/master/modules/ruby">README</a></summary>

| alias | expands to |
|---|---|
| `rb` | `ruby` |
| `rbb` | `bundle` |
| `rbbc` | `bundle clean` |
| `rbbe` | `bundle exec` |
| `rbbI` | `rbbi \ && bundle package \ && print .bundle >>! .gitignore \ && print vendor/assets >>! .gitignore \ && print vendor/bundle >>! .gitignore \ && print vendor/cache >>! .gitignore` |
| `rbbi` | `bundle install --path vendor/bundle` |
| `rbbl` | `bundle list` |
| `rbbo` | `bundle open` |
| `rbbp` | `bundle package` |
| `rbbu` | `bundle update` |

</details>

<details><summary><b>git</b> (193 aliases) · <a href="https://github.com/sorin-ionescu/prezto/tree/master/modules/git">README</a></summary>

Overridden by this repo (see [shell git aliases](#git-shortcuts-30-aliaseszsh)): `gb`, `gcm`, `gco`, `gcp`, `gd`, `gdc`, `gf`, `gfa`, `gl`, `glg`, `gm`, `gr`, `gra`, `grs`, `gs`, `gsa`, `gsp`, `gt`, `gwC`.

**Git**

| alias | expands to |
|---|---|
| `g` | `git` |

**Branch (b)**

| alias | expands to |
|---|---|
| `gba` | `git branch --all --verbose` |
| `gbc` | `git checkout -b` |
| `gbd` | `git branch --delete` |
| `gbD` | `git branch --delete --force` |
| `gbl` | `git branch --verbose` |
| `gbL` | `git branch --all --verbose` |
| `gbm` | `git branch --move` |
| `gbM` | `git branch --move --force` |
| `gbr` | `git branch --move` |
| `gbR` | `git branch --move --force` |
| `gbs` | `git show-branch` |
| `gbS` | `git show-branch --all` |
| `gbv` | `git branch --verbose` |
| `gbV` | `git branch --verbose --verbose` |
| `gbx` | `git branch --delete` |
| `gbX` | `git branch --delete --force` |

**Commit (c)**

| alias | expands to |
|---|---|
| `gc` | `git commit --verbose` |
| `gcS` | `git commit --verbose --gpg-sign` |
| `gca` | `git commit --verbose --all` |
| `gcaS` | `git commit --verbose --all --gpg-sign` |
| `gcmS` | `git commit --message --gpg-sign` |
| `gcam` | `git commit --all --message` |
| `gcO` | `git checkout --patch` |
| `gcf` | `git commit --amend --reuse-message HEAD` |
| `gcfS` | `git commit --amend --reuse-message HEAD --gpg-sign` |
| `gcF` | `git commit --verbose --amend` |
| `gcFS` | `git commit --verbose --amend --gpg-sign` |
| `gcP` | `git cherry-pick --no-commit` |
| `gcr` | `git revert` |
| `gcR` | `git reset "HEAD^"` |
| `gcs` | `git show` |
| `gcsS` | `git show --pretty=short --show-signature` |
| `gcl` | `git-commit-lost` |
| `gcy` | `git cherry --verbose --abbrev` |
| `gcY` | `git cherry --verbose` |

**Conflict (C)**

| alias | expands to |
|---|---|
| `gCl` | `git --no-pager diff --name-only --diff-filter=U` |
| `gCa` | `git add $(gCl)` |
| `gCe` | `git mergetool $(gCl)` |
| `gCo` | `git checkout --ours --` |
| `gCO` | `gCo $(gCl)` |
| `gCt` | `git checkout --theirs --` |
| `gCT` | `gCt $(gCl)` |

**Data (d)**

| alias | expands to |
|---|---|
| `gdx` | `git ls-files --deleted` |
| `gdm` | `git ls-files --modified` |
| `gdu` | `git ls-files --other --exclude-standard` |
| `gdk` | `git ls-files --killed` |
| `gdi` | `git status --porcelain --short --ignored \| sed -n "s/^!! //p"` |

**Fetch (f)**

| alias | expands to |
|---|---|
| `gfc` | `git clone` |
| `gfcr` | `git clone --recurse-submodules` |
| `gfm` | `git pull` |
| `gfma` | `git pull --autostash` |
| `gfr` | `git pull --rebase` |
| `gfra` | `git pull --rebase --autostash` |

**Flow (F)**

| alias | expands to |
|---|---|
| `gFi` | `git flow init` |
| `gFf` | `git flow feature` |
| `gFb` | `git flow bugfix` |
| `gFl` | `git flow release` |
| `gFh` | `git flow hotfix` |
| `gFs` | `git flow support` |
| `gFfl` | `git flow feature list` |
| `gFfs` | `git flow feature start` |
| `gFff` | `git flow feature finish` |
| `gFfp` | `git flow feature publish` |
| `gFft` | `git flow feature track` |
| `gFfd` | `git flow feature diff` |
| `gFfr` | `git flow feature rebase` |
| `gFfc` | `git flow feature checkout` |
| `gFfm` | `git flow feature pull` |
| `gFfx` | `git flow feature delete` |
| `gFbl` | `git flow bugfix list` |
| `gFbs` | `git flow bugfix start` |
| `gFbf` | `git flow bugfix finish` |
| `gFbp` | `git flow bugfix publish` |
| `gFbt` | `git flow bugfix track` |
| `gFbd` | `git flow bugfix diff` |
| `gFbr` | `git flow bugfix rebase` |
| `gFbc` | `git flow bugfix checkout` |
| `gFbm` | `git flow bugfix pull` |
| `gFbx` | `git flow bugfix delete` |
| `gFll` | `git flow release list` |
| `gFls` | `git flow release start` |
| `gFlf` | `git flow release finish` |
| `gFlp` | `git flow release publish` |
| `gFlt` | `git flow release track` |
| `gFld` | `git flow release diff` |
| `gFlr` | `git flow release rebase` |
| `gFlc` | `git flow release checkout` |
| `gFlm` | `git flow release pull` |
| `gFlx` | `git flow release delete` |
| `gFhl` | `git flow hotfix list` |
| `gFhs` | `git flow hotfix start` |
| `gFhf` | `git flow hotfix finish` |
| `gFhp` | `git flow hotfix publish` |
| `gFht` | `git flow hotfix track` |
| `gFhd` | `git flow hotfix diff` |
| `gFhr` | `git flow hotfix rebase` |
| `gFhc` | `git flow hotfix checkout` |
| `gFhm` | `git flow hotfix pull` |
| `gFhx` | `git flow hotfix delete` |
| `gFsl` | `git flow support list` |
| `gFss` | `git flow support start` |
| `gFsf` | `git flow support finish` |
| `gFsp` | `git flow support publish` |
| `gFst` | `git flow support track` |
| `gFsd` | `git flow support diff` |
| `gFsr` | `git flow support rebase` |
| `gFsc` | `git flow support checkout` |
| `gFsm` | `git flow support pull` |
| `gFsx` | `git flow support delete` |

**Grep (g)**

| alias | expands to |
|---|---|
| `gg` | `git grep` |
| `ggi` | `git grep --ignore-case` |
| `ggl` | `git grep --files-with-matches` |
| `ggL` | `git grep --files-without-matches` |
| `ggv` | `git grep --invert-match` |
| `ggw` | `git grep --word-regexp` |

**Index (i)**

| alias | expands to |
|---|---|
| `gia` | `git add` |
| `giA` | `git add --patch` |
| `giu` | `git add --update` |
| `gid` | `git diff --no-ext-diff --cached` |
| `giD` | `git diff --no-ext-diff --cached --word-diff` |
| `gii` | `git update-index --assume-unchanged` |
| `giI` | `git update-index --no-assume-unchanged` |
| `gir` | `git reset` |
| `giR` | `git reset --patch` |
| `gix` | `git rm -r --cached` |
| `giX` | `git rm -r --force --cached` |

**Log (l)**

| alias | expands to |
|---|---|
| `gls` | `git log --topo-order --stat --pretty=format:"$_git_log_medium_format"` |
| `gld` | `git log --topo-order --stat --patch --full-diff --pretty=format:"$_git_log_medium_format"` |
| `glo` | `git log --topo-order --pretty=format:"$_git_log_oneline_format"` |
| `glb` | `git log --topo-order --pretty=format:"$_git_log_brief_format"` |
| `glc` | `git shortlog --summary --numbered` |
| `glS` | `git log --topo-order --show-signature --pretty=format:"${_git_log_medium_format}"` |

**Merge (m)**

| alias | expands to |
|---|---|
| `gmC` | `git merge --no-commit` |
| `gmF` | `git merge --no-ff` |
| `gma` | `git merge --abort` |
| `gmt` | `git mergetool` |

**Push (p)**

| alias | expands to |
|---|---|
| `gp` | `git push` |
| `gpf` | `git push --force-with-lease` |
| `gpF` | `git push --force` |
| `gpa` | `git push --all` |
| `gpA` | `git push --all && git push --tags` |
| `gpt` | `git push --tags` |
| `gpc` | `git push --set-upstream origin "$(git-branch-current 2> /dev/null)"` |
| `gpp` | `git pull origin "$(git-branch-current 2> /dev/null)" && git push origin "$(git-branch-current 2> /dev/null)"` |

**Rebase (r)**

| alias | expands to |
|---|---|
| `grc` | `git rebase --continue` |
| `gri` | `git rebase --interactive` |

**Remote (R)**

| alias | expands to |
|---|---|
| `gR` | `git remote` |
| `gRl` | `git remote --verbose` |
| `gRa` | `git remote add` |
| `gRx` | `git remote rm` |
| `gRm` | `git remote rename` |
| `gRu` | `git remote update` |
| `gRp` | `git remote prune` |
| `gRs` | `git remote show` |
| `gRb` | `git-hub-browse` |

**Stash (s)**

| alias | expands to |
|---|---|
| `gsx` | `git stash drop` |
| `gsX` | `git-stash-clear-interactive` |
| `gsl` | `git stash list` |
| `gsL` | `git-stash-dropped` |
| `gsd` | `git stash show --patch --stat` |
| `gsr` | `git-stash-recover` |
| `gss` | `git stash save --include-untracked` |
| `gsS` | `git stash save --patch --no-keep-index` |
| `gsw` | `git stash save --include-untracked --keep-index` |

**Submodule (S)**

| alias | expands to |
|---|---|
| `gS` | `git submodule` |
| `gSa` | `git submodule add` |
| `gSf` | `git submodule foreach` |
| `gSi` | `git submodule init` |
| `gSI` | `git submodule update --init --recursive` |
| `gSl` | `git submodule status` |
| `gSm` | `git-submodule-move` |
| `gSs` | `git submodule sync` |
| `gSu` | `git submodule update --remote --recursive` |
| `gSx` | `git-submodule-remove` |

**Tag (t)**

| alias | expands to |
|---|---|
| `gtl` | `git tag --list` |
| `gts` | `git tag --sign` |
| `gtv` | `git verify-tag` |

**Working Copy (w)**

| alias | expands to |
|---|---|
| `gws` | `git status --ignore-submodules=$_git_status_ignore_submodules --short` |
| `gwS` | `git status --ignore-submodules=$_git_status_ignore_submodules` |
| `gwd` | `git diff --no-ext-diff` |
| `gwD` | `git diff --no-ext-diff --word-diff` |
| `gwr` | `git reset --soft` |
| `gwR` | `git reset --hard` |
| `gwc` | `git clean --dry-run` |
| `gwx` | `git rm -r` |
| `gwX` | `git rm -r --force` |

**Worktree management (W)**

| alias | expands to |
|---|---|
| `gWa` | `git worktree add` |
| `gWl` | `git worktree list` |
| `gWx` | `git worktree remove` |
| `gWX` | `git worktree remove --force` |
| `gWm` | `git worktree move` |
| `gWc` | `git worktree prune` |

</details>

### Functions and widgets

**From this repo**

| name | where | what |
|---|---|---|
| `insert-last-command-output` (widget, `^X^L`) | `40-keybindings.zsh` | inserts the output of the previous command (re-runs it) |
| `fn <text>` | `31-global-aliases.zsh` | `ls **/*text*`: find files by name |
| `zmv` | `50-tools.zsh` (autoloaded) | batch rename: `zmv '(*).txt' '$1.md'`, or `zmv *.txt *.md` via the `-W` alias |
| `TRAPHUP` | `30-aliases.zsh` | re-sources `30-aliases.zsh` on SIGHUP (used by `gar`) |
| `__git_files` | `50-tools.zsh` | faster git completion (completes local files only) |
| `prompt_skwp_setup` / `prompt_skwp_precmd` | `zsh/prompts/` | the prompt |

**From Prezto** (most useful)

| module | functions |
|---|---|
| utility | `mkdcd dir` (mkdir + cd), `cdls`, `pushdls`, `popdls`, `slit` (print columns), `find-exec pat cmd`, `psu`, `dut` (disk usage), `prep`, `psub`, `zsh-help`, coloured `diff`/`make`/`wdiff` wrappers |
| archive | `archive name.tgz files…`, `unarchive file`, `lsarchive file` |
| osx  | `pfd` / `pfs` (Finder dir / selection), `cdf`, `ql` (Quick Look), `mand`/`manp` (man in Dash / Preview), `tab` (new Terminal tab), `osx-rm-dir-metadata`, `osx-ls-download-history`, `osx-rm-download-history` |
| git | `git-info`, `git-root`, `git-dir`, `git-branch-current`, `git-commit-lost`, `git-hub-browse`, `git-hub-shorten-url`, `git-stash-clear-interactive`, `git-stash-dropped`, `git-stash-recover`, `git-submodule-move`, `git-submodule-remove` |
| ruby | `ruby-info`, `ruby-app-root`, `rbenv` (shell function from `rbenv init`) |
| editor | widgets `prepend-sudo`, `glob-alias`, `expand-or-complete-with-indicator`, `pound-toggle` |
| prezto | `zprezto-update` (prefer `./install.sh update`, which also records the gitlink) |

### Tool integrations

All of these are in `conf.d/50-tools.zsh` unless noted. Each loads only if the tool is
installed.

| tool | what's wired |
|---|---|
| [zoxide](https://github.com/ajeetdsouza/zoxide) | `eval "$(zoxide init zsh --cmd z)"`: `z foo` jumps, `zi`/`zz` pick interactively. Replaces fasd. `~/.fasd` is imported once |
| rbenv | initialised by Prezto's `ruby` module; the version is shown in `RPROMPT` |
| kubectl | `source <(kubectl completion zsh)` |
| iTerm2 shell integration | sources `~/.iterm2_shell_integration.zsh` if it exists, also inside tmux, as YADR did. The script guards against double-loading |
| grep | match colour bold yellow: `GREP_COLORS='mt=1;33'` on GNU grep ≥ 3.8, else `GREP_COLOR='1;33'` |
| PATH | `typeset -U path`; `~/.local/bin` first (`20-path.zsh`) |
| Homebrew | `brew shellenv` in `zprofile` |
| fortune | `fortune -s` at login (`zlogin`), if installed |

fzf is **not** configured.

## Git

`git/gitconfig` is linked as `~/.gitconfig`. Name and email go in `~/.gitconfig.user`.

### git config aliases

All 43, from `git config --get-regexp '^alias\.'`:

| group | alias | runs |
|---|---|---|
| add | `a` | `add` |
| | `chunkyadd` | `add --patch` |
| branch | `b` | `branch -v` |
| | `recent-branches` | `!git for-each-ref --count=15 --sort=-committerdate refs/heads/ --format='%(refname:short)'` |
| commit | `c` | `commit -m` |
| | `ca` | `commit -am` |
| | `ci` | `commit` |
| | `amend`, `ammend` | `commit --amend` |
| checkout | `co` | `checkout` |
| | `nb` | `checkout -b` |
| cherry-pick | `cp` | `cherry-pick -x` |
| diff | `d` | `diff` |
| | `dc` | `diff --cached` |
| | `last` | `diff HEAD^` |
| log | `l` | `log --graph --date=short` |
| | `changes` | `log --pretty=format:"%h %cr %cn %Cgreen%s%Creset" --name-status` |
| | `short` | `log --pretty=format:"%h %cr %cn %Cgreen%s%Creset"` |
| | `simple` | `log --pretty=format:" * %s"` |
| | `shortnocolor` | `log --pretty=format:"%h %cr %cn %s"` |
| | `filelog` | `log -u` |
| | `contributors` | `shortlog --summary --numbered --email` |
| pull / push | `pl` | `pull` |
| | `ps` | `push` |
| rebase | `rc` | `rebase --continue` |
| | `rs` | `rebase --skip` |
| remote | `r` | `remote -v` |
| reset | `unstage` | `reset HEAD` |
| | `uncommit` | `reset --soft HEAD^` |
| merge | `mt` | `mergetool` |
| stash | `ss` | `stash` |
| | `sl` | `stash list` |
| | `sa` | `stash apply` |
| | `sd` | `stash drop` |
| | `snapshot` | `!git stash save "snapshot: $(date)" && git stash apply "stash@{0}"` (stash without losing changes) |
| | `snapshots` | `!git stash list --grep snapshot` |
| status | `s`, `st`, `stat` | `status` |
| tag | `t` | `tag -n` |
| svn | `svnr` | `svn rebase` |
| | `svnd` | `svn dcommit` |
| | `svnl` | `svn log --oneline --show-commit` |

### Other settings

| setting | value |
|---|---|
| `format.pretty` | `%C(blue)%ad%Creset %C(yellow)%h%C(green)%d%Creset %C(blue)%s %C(magenta) [%an]%Creset` (date, hash, refs, subject, author) |
| `diff.algorithm` | `patience` |
| `diff.mnemonicprefix` | `true` (`i/ w/ c/ o/` instead of `a/ b/`) |
| `rerere.enabled` | `true` (remember conflict resolutions) |
| `push.default` | `upstream` |
| `branch.autosetupmerge` | `true` |
| `merge.summary` / `merge.verbosity` | `true` / `1` |
| `mergetool.prompt` / `difftool.prompt` | `false` |
| `apply.whitespace` | `nowarn` |
| `core.autocrlf` | `false` |
| `core.excludesfile` | `~/.gitignore` (OS junk, ctags/cscope files, vim swap/undo, `.sass-cache`) |
| `advice.statusHints` | `false` |
| colours | `color.ui`, plus custom branch/diff colours |
| `[include]` | `~/.gitconfig.macos`, `~/.gitconfig.user`, `~/.gitconfig.local` (missing files are ignored) |

**macOS only (`git/macos.gitconfig` → `~/.gitconfig.macos`):** `core.editor = mvim -f`,
`diff.tool` and `merge.tool` = **Kaleidoscope** (`ksdiff`), and a `mvimdiff` mergetool
(fugitive `:Gdiff`). On Linux, git uses `$EDITOR` (vim).

## Vim

The leader is **`,`**. Settings worth knowing about:

- 2-space soft tabs, `nowrap`, line numbers, `hidden` buffers.
- incsearch, hlsearch, ignorecase, smartcase.
- Indent folding, off by default.
- No swap or backup files. **Persistent undo** is stored in `~/.vim/backups`.
- `modeline` is off.
- `shell=bash -l`, `grepprg=git grep`.
- Colour scheme solarized (dark), lightline status bar.
- ALE completion is on.

### Plugins

There are 75 plugins in `vim/plugins.vim`, managed by vim-plug. Use `:PlugInstall`,
`:PlugUpdate`, `:PlugClean`, `:PlugUpgrade`, or `./install.sh update`.

<details open><summary><b>Ruby</b> (6)</summary>

| plugin | purpose |
|---|---|
| [tpope/vim-rake](https://github.com/tpope/vim-rake) | `:A`/`:R` navigation and `:Rake` in non-Rails Ruby projects (active in Rake projects) |
| [vim-ruby/vim-ruby](https://github.com/vim-ruby/vim-ruby) | Ruby syntax, indent, omni-completion, `]m`/`[m` |
| [keith/rspec.vim](https://github.com/keith/rspec.vim) | RSpec syntax highlighting |
| [skwp/vim-iterm-rspec](https://github.com/skwp/vim-iterm-rspec) | run specs in an iTerm pane (`,rs`, `,rl`)  |
| [ck3g/vim-change-hash-syntax](https://github.com/ck3g/vim-change-hash-syntax) | `:ChangeHashSyntax`: `:a => 1` → `a: 1` |
| [tpope/vim-bundler](https://github.com/tpope/vim-bundler) | `:Bundle`, `:Bopen`, gem paths for tags and `gf` |
</details>

<details open><summary><b>Languages, linting, snippets</b> (8)</summary>

| plugin | purpose |
|---|---|
| [vim-polyglot/vim-polyglot](https://github.com/vim-polyglot/vim-polyglot) | syntax/indent packs for ~150 languages |
| [dense-analysis/ale](https://github.com/dense-analysis/ale) | lint, fix, LSP and completion (replaces syntastic + neocomplete). See [Language support](#language-support) |
| [garbas/vim-snipmate](https://github.com/garbas/vim-snipmate) | snippets: type a trigger, then `Tab` |
| [honza/vim-snippets](https://github.com/honza/vim-snippets) | the snippet library |
| [jtratner/vim-flavored-markdown](https://github.com/jtratner/vim-flavored-markdown) | GitHub-flavoured Markdown (`*.md` → `ghmarkdown`) |
| [nelstrom/vim-markdown-preview](https://github.com/nelstrom/vim-markdown-preview) | `:Mm`: preview Markdown in the browser |
| [skwp/vim-html-escape](https://github.com/skwp/vim-html-escape) | `,he` / `,hu`: HTML-escape / unescape |
| [jparise/vim-graphql](https://github.com/jparise/vim-graphql) | GraphQL syntax |
</details>

<details open><summary><b>Swift / Go</b> (2)</summary>

| plugin | purpose |
|---|---|
| [keith/swift.vim](https://github.com/keith/swift.vim) | Swift syntax and indent |
| [fatih/vim-go](https://github.com/fatih/vim-go) | Go: `:GoBuild`, `:GoTest`, `:GoDef`, gofmt on save… (`:GoInstallBinaries` for its tools) |
</details>

<details open><summary><b>Git</b> (4)</summary>

| plugin | purpose |
|---|---|
| [tpope/vim-fugitive](https://github.com/tpope/vim-fugitive) | `:Git`, `:Gdiffsplit`, `:Git blame`, `:Gread`, `:Gwrite`… |
| [gregsexton/gitv](https://github.com/gregsexton/gitv) | `:Gitv`: gitk-like history browser |
| [tpope/vim-git](https://github.com/tpope/vim-git) | syntax for git commit/rebase/config files |
| [mattn/vim-gist](https://github.com/mattn/vim-gist) | `:Gist`: post a buffer or selection to gist.github.com |
</details>

<details open><summary><b>Navigation and search</b> (11)</summary>

| plugin | purpose |
|---|---|
| [ctrlpvim/ctrlp.vim](https://github.com/ctrlpvim/ctrlp.vim) | fuzzy file finder (`,t`), buffers (`,b`), tags in file (`Cmd-Shift-M` ) |
| [preservim/nerdtree](https://github.com/preservim/nerdtree) | file tree (`Ctrl-\`, `Cmd-Shift-N` ) |
| [jistr/vim-nerdtree-tabs](https://github.com/jistr/vim-nerdtree-tabs) | one NERDTree shared across tabs |
| [mileszs/ack.vim](https://github.com/mileszs/ack.vim) | `:Ack` with **ripgrep**. `:Ag`/`:AgFile` shims (replaces ag.vim) |
| [justinmk/vim-sneak](https://github.com/justinmk/vim-sneak) | `Space`+2 chars jumps forward, `S`+2 chars back |
| [easymotion/vim-easymotion](https://github.com/easymotion/vim-easymotion) | `,,w`, `,,b`, … (also `,Esc` / `,Shift-Esc`) |
| [henrik/vim-indexed-search](https://github.com/henrik/vim-indexed-search) | "match 3 of 12" when searching |
| [nelstrom/vim-visual-star-search](https://github.com/nelstrom/vim-visual-star-search) | `*`/`#` on a visual selection. `,*` vimgreps the project |
| [skwp/greplace.vim](https://github.com/skwp/greplace.vim) | `:Gsearch`, edit the results buffer, then `:Greplace`: search and replace across files |
| [christoomey/vim-tmux-navigator](https://github.com/christoomey/vim-tmux-navigator) | `Ctrl-h/j/k/l` moves across vim splits and tmux panes |
| [bogado/file-line](https://github.com/bogado/file-line) | `vim file.rb:42` opens at line 42 |
</details>

<details open><summary><b>Editing</b> (19)</summary>

| plugin | purpose |
|---|---|
| [tpope/vim-surround](https://github.com/tpope/vim-surround) | `cs"'`, `ds(`, `ysiw]`, visual `S`. Extra `#` / `v` → `#{}`, `-` / `=` → ERB tags |
| [tpope/vim-repeat](https://github.com/tpope/vim-repeat) | `.` repeats plugin maps |
| [tpope/vim-unimpaired](https://github.com/tpope/vim-unimpaired) | `[`/`]` pairs (`[q`, `]b`, `[e` bubble lines…) |
| [tpope/vim-abolish](https://github.com/tpope/vim-abolish) | `:S` smart substitute, `crs`/`crc`/`cru` case coercion |
| [tpope/vim-endwise](https://github.com/tpope/vim-endwise) | auto-insert `end` (Ruby, sh, vim…) |
| [tpope/vim-ragtag](https://github.com/tpope/vim-ragtag) | HTML/ERB tag helpers |
| [tomtom/tcomment_vim](https://github.com/tomtom/tcomment_vim) | `gcc` line, `gc{motion}`, `gcp` paragraph, `Cmd-/` |
| [Raimondi/delimitMate](https://github.com/Raimondi/delimitMate) | auto-close quotes and brackets |
| [AndrewRadev/splitjoin.vim](https://github.com/AndrewRadev/splitjoin.vim) | `sj` split / `sk` join one-liners (also `gS`/`gJ`) |
| [briandoll/change-inside-surroundings.vim](https://github.com/briandoll/change-inside-surroundings.vim) | `,ci` / `,cas`: change inside / around the nearest surrounding |
| [godlygeek/tabular](https://github.com/godlygeek/tabular) | `:Tabularize /=` alignment (`Cmd-Shift-A` ) |
| [vim-scripts/camelcasemotion](https://github.com/vim-scripts/camelcasemotion) | `W`/`B`/`E` move by CamelCase/snake_case word parts |
| [mg979/vim-visual-multi](https://github.com/mg979/vim-visual-multi) | multiple cursors: `,mc`, then `Ctrl-n`/`Ctrl-p`/`Ctrl-x` (replaces vim-multiple-cursors) |
| [chrisbra/NrrwRgn](https://github.com/chrisbra/NrrwRgn) | `:NR` / `,nr`: edit a region in its own buffer |
| [skwp/YankRing.vim](https://github.com/skwp/YankRing.vim) | yank history: `,yr`, then `Ctrl-p`/`Ctrl-n` after a paste to cycle |
| [sjl/gundo.vim](https://github.com/sjl/gundo.vim) | `,u`: undo tree browser (needs Vim with +python3) |
| [keith/investigate.vim](https://github.com/keith/investigate.vim) | `gK`: look up the word under the cursor in Dash/docs |
| [goldfeld/ctrlr.vim](https://github.com/goldfeld/ctrlr.vim) | `Ctrl-R` in the command line searches history |
| [editorconfig/editorconfig-vim](https://github.com/editorconfig/editorconfig-vim) | honours `.editorconfig` |
</details>

<details open><summary><b>Text objects</b> (11)</summary>

| plugin | objects |
|---|---|
| [kana/vim-textobj-user](https://github.com/kana/vim-textobj-user) | framework for the ones below |
| [austintaylor/vim-indentobject](https://github.com/austintaylor/vim-indentobject) | `ai` / `ii`: indent level |
| [bootleq/vim-textobj-rubysymbol](https://github.com/bootleq/vim-textobj-rubysymbol) | `a:` / `i:`: Ruby symbol |
| [coderifous/textobj-word-column.vim](https://github.com/coderifous/textobj-word-column.vim) | `ac` / `ic`: column of words (great with visual block) |
| [kana/vim-textobj-datetime](https://github.com/kana/vim-textobj-datetime) | `ada` / `ida`…: dates and times |
| [kana/vim-textobj-entire](https://github.com/kana/vim-textobj-entire) | `ae` / `ie`: entire buffer |
| [kana/vim-textobj-function](https://github.com/kana/vim-textobj-function) | `af` / `if`: function (C, Java, Vim) |
| [thinca/vim-textobj-function-javascript](https://github.com/thinca/vim-textobj-function-javascript) | `af` / `if` for JavaScript |
| [lucapette/vim-textobj-underscore](https://github.com/lucapette/vim-textobj-underscore) | `a_` / `i_`: between underscores |
| [nelstrom/vim-textobj-rubyblock](https://github.com/nelstrom/vim-textobj-rubyblock) | `ar` / `ir`: Ruby `do…end` block |
| [wellle/targets.vim](https://github.com/wellle/targets.vim) | many more: `cin)`, `da,`, `ci'` from outside the quotes, separators, arguments (`aa`/`ia`) |

The repo also adds `an`/`in`/`al`/`il`: next / last `(` `[` `{` `'` `"` object
(`din'`, `canb`). Vim's own `%` matching uses the bundled **matchit**.
</details>

<details open><summary><b>Project, sessions, tags</b> (4)</summary>

| plugin | purpose |
|---|---|
| [ludovicchabant/vim-gutentags](https://github.com/ludovicchabant/vim-gutentags) | keeps a per-project tags file up to date in the background (universal-ctags). Tags live in `~/.cache/vim/tags` (replaces AutoTag) |
| [xolox/vim-session](https://github.com/xolox/vim-session) | `:SaveSession` / `:OpenSession` (no autoload/autosave) |
| [xolox/vim-misc](https://github.com/xolox/vim-misc) | library for vim-session |
| [vim-scripts/lastpos.vim](https://github.com/vim-scripts/lastpos.vim) | reopen files at the last cursor position |
</details>

<details open><summary><b>Appearance</b> (5)</summary>

| plugin | purpose |
|---|---|
| [skwp/vim-colors-solarized](https://github.com/skwp/vim-colors-solarized) | Solarized, with YADR's tweaks in `settings/solarized.vim` |
| [itchyny/lightline.vim](https://github.com/itchyny/lightline.vim) | status line: mode, git branch, read-only flag, file name |
| [preservim/vim-indent-guides](https://github.com/preservim/vim-indent-guides) | `,ig`: indent guides |
| [xsunsmile/showmarks](https://github.com/xsunsmile/showmarks) | marks in the sign column (`,mt` toggle, `,mm` place, `,mh` clear, `,ma` clear all) |
| [chrisbra/Colorizer](https://github.com/chrisbra/Colorizer) | `:ColorHighlight`: colour `#rrggbb` codes |
</details>

<details open><summary><b>Utilities and libraries</b> (5)</summary>

| plugin | purpose |
|---|---|
| [vim-scripts/sudo.vim](https://github.com/vim-scripts/sudo.vim) | `vim sudo:/etc/hosts` (also see `:w!!`) |
| [vim-scripts/AnsiEsc.vim](https://github.com/vim-scripts/AnsiEsc.vim) | `:AnsiEsc`: render ANSI colour codes (logs) |
| [mattn/webapi-vim](https://github.com/mattn/webapi-vim) | HTTP/JSON library for vim-gist |
| [MarcWeber/vim-addon-mw-utils](https://github.com/MarcWeber/vim-addon-mw-utils) | library for snipmate |
| [tomtom/tlib_vim](https://github.com/tomtom/tlib_vim) | library for snipmate |
</details>

### Key maps

Everything below is defined in `vimrc` and `vim/settings/*.vim`, plus the plugin maps you
are likely to use. In the "mode" column, n = normal, v = visual, x = visual only,
o = operator-pending, i = insert, c = command line. A blank mode means n+v+o.

On **macOS** the `Cmd` maps (`<D-…>`) work in **MacVim's GUI** only. On **Linux** the
same maps use **Alt** (`<A-…>`, from `yadr-keymap-linux.vim`) and work in gVim or in
terminals that send Meta.

<details open><summary><b>Files, buffers, windows, tabs</b></summary>

| key | mode | action | source |
|---|---|---|---|
| `,t` | n | CtrlP: fuzzy-find files (git ls-files) | ctrlp |
| `,b` | n | CtrlP: buffers | ctrlp.vim |
| `Cmd-Shift-M`  / — | n | CtrlP: jump to a tag (method) in this file | ctrlp.vim |
| `Cmd-Shift-P`  / — | n | clear the CtrlP cache | ctrlp.vim |
| `Ctrl-\` | n | NERDTree: reveal the current file (or toggle) | yadr-keymap |
| `Cmd-Shift-N`  / `Alt-Shift-N` | n | toggle NERDTree | keymap-mac/linux |
| `,z` / `,x` | n | previous / next buffer | yadr-keymap |
| `Q` | n | close the window, or delete the buffer if it's the last window on it | yadr-window-killer |
| `vv` / `ss` | n | vertical / horizontal split | yadr-keymap |
| `Ctrl-h/j/k/l` | n | move to the split or tmux pane left/down/up/right | vim-tmux-navigator |
| `,gz` | | zoom: close the other windows (`Ctrl-w o`) | yadr-keymap |
| `Ctrl-w f` / `Ctrl-w gf` | n | open the file under the cursor in a split / new tab (creates it if missing) | yadr-keymap |
| `,gf` | n | open the file under the cursor (`path:line`) in a vertical split | gotofile |
| `Cmd-1`…`Cmd-9`  / `Alt-1`…`Alt-9` | | go to tab N | keymap-mac/linux |
| `Cmd-↑/↓/←/→`  / `Ctrl-↑/↓/←/→` | n | resize the window (Linux: Ctrl+arrows also bubble lines in visual mode, see below) | keymap-mac/linux |
| `,ocf` | n | open every changed git file in splits (`:OpenChangedFiles`) | open-changed-files |
| `,cf` / `,cr` / `,cn` | n | copy the file path (`~/…` / relative / name only) to the clipboard | yadr-keymap |
</details>

<details open><summary><b>Search</b></summary>

| key | mode | action | source |
|---|---|---|---|
| `,ag` | n | `:Ag ""`: ripgrep the project; the cursor waits inside the quotes | ack.vim settings |
| `,af` | n | `:AgFile ""`: find files whose path matches | ack.vim settings |
| `,k` | n / v | ripgrep the word under the cursor / the selection | search |
| `,K` | n | ripgrep the word up to the next `!` | search |
| `,gd` | n | ripgrep `def <word>` | search |
| `,gg` | n | `:Ag ""` prompt | search |
| `,gcf` | n | ripgrep for usages of the current file name | search |
| `,q/` | n | quickfix list of the last search in this file (vimgrep) | quickfix-search |
| `,qa/` | n | ripgrep the last search across the project | quickfix-search |
| `,qo` / `,qc` | n | open / close quickfix | yadr-keymap |
| `Ctrl-x` / `Ctrl-z` | n | next / previous quickfix entry (`:cn` / `:cp`) | yadr-keymap |
| `//` | n | clear search highlight | yadr-keymap |
| `,hl` | | toggle `hlsearch` | yadr-keymap |
| `*` / `#` | x | search for the selection | visual-star-search |
| `,*` | n / v | vimgrep the word / selection across the project | visual-star-search |
| `Space` / `S` | n | sneak forward / back (2 characters) | sneak |
| `,,w`, `,,b`, … · `,Esc` / `,Shift-Esc` | n | EasyMotion word jumps forward / back | easymotion |
| `,f` | n | jump to the tag under the cursor (`Ctrl-]`) | smart_jump_to_tag |
| `,F` | n | jump to the tag in a vertical split | smart_jump_to_tag |
| `,.` | n | go to the last edit location | yadr-keymap |
| `'` ↔ `` ` `` | n | swapped: `'a` jumps to the exact column of mark a | yadr-keymap |
</details>

<details open><summary><b>Editing</b></summary>

| key | mode | action | source |
|---|---|---|---|
| `0` ↔ `^` | n | swapped: `0` goes to the first non-blank | yadr-keymap |
| `Y` | n | yank to end of line (through YankRing) | yadr-keymap |
| `,yw` | n | yank the inner word from anywhere in it | yadr-keymap |
| `,ow` | n | overwrite the word with the yank register | yadr-keymap |
| `,yr` | n | show the YankRing | yankring |
| `Ctrl-p` / `Ctrl-n` | n | after a paste: replace it with the previous / next yank | YankRing |
| `,#` `,"` `,'` `` ,` `` | n / v | surround the word / selection with `#{}`, `""`, `''`, ``` `` ``` (visual: no backtick map) | yadr-keymap |
| `,(` `,)` `,[` `,]` `,{` `,}` | n / v | surround with brackets. Opening bracket = with inner spaces, closing = tight | yadr-keymap |
| `,ci` / `,cas` | n | change inside / around the nearest surrounding | change-inside-surroundings |
| `Cmd-'` `Cmd-"` `Cmd-(` `Cmd-)` `Cmd-[` `Cmd-]`  / `Alt-…` | n | jump to the next quote/bracket and change inside it | keymap-mac/linux |
| `Ctrl-↑` / `Ctrl-↓` | n / v | bubble the line(s) up / down | unimpaired (on Linux, normal-mode Ctrl-↑/↓ resizes windows instead) |
| `Cmd-j` / `Cmd-k`  | n / v | move by display line (`gj`/`gk`). See [Known quirks](#known-quirks) | yadr-wrapping |
| `Cmd-$` `Cmd-^` `Cmd-0`  | n / v | `g$`, `g^`, `g^` | yadr-wrapping |
| `Alt-j` / `Alt-k` (Linux) | n | next / previous paragraph. Ruby: method (`]m`/`[m`) | keymap-linux |
| `sj` / `sk` | n | split / join a one-liner | splitjoin |
| `gcc`, `gc{motion}` | n | toggle comment | tcomment |
| `gcp` | n | comment the paragraph | tComment |
| `Cmd-/`  / `Alt-/` | n, i | toggle comment on the line | keymap-mac/linux |
| `,_…` (`,__`, `,_p`, `,_b`, `,_i`, `,_r`, `,_a`, `,_n`, `,_s`, `,_Space`) | | tcomment variants (line, paragraph, block, inline, right, …) | tcomment |
| `Cmd-Shift-A`  / `Alt-Shift-A` | n / v | `:Tabularize /` prompt (align on a character) | keymap-mac/linux |
| `,mc` | n / x | start multi-cursor on the word / selection. Then `Ctrl-n` next, `Ctrl-p` remove, `Ctrl-x` skip, `Esc` quit | vim-visual-multi |
| `W` / `B` / `E` | n, x, o | CamelCase/underscore word motions | camelcasemotion |
| `,w` | n | strip trailing whitespace | yadr-whitespace-killer |
| `,u` | n | Gundo undo tree | gundo |
| `,nr` / `,Nr` | n, x / x | narrow region | NrrwRgn |
| `,he` / `,hu` | | HTML escape / unescape | vim-html-escape |
| `,gt` | v | run `tidy` on the selection | tidy |
| `,orb` | n | jump to the enclosing (outer) Ruby block | outerblock |
| `,rxit` | n | turn `pending(` specs into `xit` | rspec |
| `\bf` / `\sp` | n | wrap the line in `before { }` / `specify { }` | rspec |
| `,rs` / `,rl` | n | run the spec file / line in iTerm  | iterm-rspec |
| `,dg` / `,dp` | n | `:diffget` / `:diffput` | fugitive |
| `..` | n | in a fugitive tree/blob buffer: go up a directory | vim-fugitive |
| `,ig` | n | toggle indent guides | indent-guides |
| `,mt` `,mm` `,mh` `,ma` `,mo` | | ShowMarks toggle / place / clear / clear all / on | showmarks |
| `gK` | n / v | look up the word in the docs | investigate.vim |
</details>

<details open><summary><b>Insert mode, command line, abbreviations</b></summary>

| key | mode | action | source |
|---|---|---|---|
| `Ctrl-Space` | i | keyword completion (`Ctrl-n`) | completion |
| `Ctrl-a` | i | jump past the auto-closed quote (`<Esc>wa`) | yadr-keymap |
| `Ctrl-l` | i | insert ` => ` (hashrocket) | yadr-keymap |
| `Ctrl-k` / `Ctrl-j` | i | insert ERB `<%=  %>` / `<%  %>` | yadr-keymap |
| `Cmd-k` / `Cmd-d`  (`Alt-…`) | i | type `_` | keymap-mac/linux |
| `Cmd-Shift-K` / `Cmd-Shift-D`  (`Alt-…`) | i | type `-` | keymap-mac/linux |
| `Tab` | i, s | expand a snippet / jump to the next field | snipmate |
| `w!!` | c | write the file with sudo | yadr-sudo-write |
| `pry!` | abbrev | `require 'pry'; binding.pry` | abbr |
| `cl!` | abbrev | `console.log( )` | abbr |
| `rbf` | abbrev | `before { }` | abbr |
</details>

<details open><summary><b>Vim development</b></summary>

| key | mode | action |
|---|---|---|
| `,vc` | n | run the current line as an Ex command |
| `,vr` | n | source the current file |
| `Cmd-%`  / `Alt-%` | | source the current file |
| `,hi` | | show the highlight group under the cursor |
| `,hp` | | open the file in Safari  |
</details>

### Commands

| command | what | key |
|---|---|---|
| `:Ag[!] pattern` | `:Ack` with `rg --vimgrep --smart-case` (ag.vim compatible; `!` = don't jump to the first match) | `,ag`, `,k`, `,gg` |
| `:AgFile[!] pattern` | files whose path matches (`rg --files \| rg pattern`) into quickfix | `,af` |
| `:Ack`, `:AckAdd`, `:LAck`, … | ack.vim, backed by ripgrep | |
| `:AsmArch <triple>` | set the GAS lint target for this buffer (`x86_64`, `aarch64`, …) | — |
| `:OpenChangedFiles` | split-open every modified/added git file | `,ocf` |
| `:StripTrailingWhitespaces` | | `,w` |
| `:Wrap` | soft-wrap mode (`wrap linebreak nolist`, `showbreak=…`) | — |
| `:ALEGoToDefinition`, `:ALEFindReferences`, `:ALEHover`, `:ALERename`, `:ALECodeAction`, `:ALESymbolSearch` | LSP features | **commands only, no keys mapped** |
| `:ALEFix` | run the fixers (not run on save) | — |
| `:ALENext` / `:ALEPrevious`, `:ALEDetail` | step through problems (the location list also opens on its own) | — |
| `:ALEInfo` | which linters/LSPs are active for this buffer | — |
| `:Git …`, `:Gdiffsplit`, `:Gread`, `:Gwrite`, `:GBrowse` | fugitive | `,dg`/`,dp` in diffs |
| `:Gitv` | history browser | |
| `:Gsearch` → `:Greplace` | multi-file search and replace | |
| `:Tabularize /pat` | align | `Cmd-Shift-A`  |
| `:SaveSession` / `:OpenSession` | vim-session | |
| `:GundoToggle` | | `,u` |
| `:NERDTreeToggle`, `:NERDTreeFind` | | `Ctrl-\` |
| `:Plug*` | vim-plug | |

## tmux

`tmux/tmux.conf` needs **tmux ≥ 3.1**. The **prefix is `Ctrl-a`** (screen style), the
mouse is on, windows and panes start at **1**, copy mode and the command prompt use vi
keys, `escape-time 0`, history 10000, `default-terminal screen-256color`, and the
status bar is powerline-styled.

| key | action |
|---|---|
| `Ctrl-a a` | send a literal `Ctrl-a` |
| `Ctrl-a Ctrl-a` | last window |
| `Ctrl-a v` / `Ctrl-a Ctrl-v` | split side by side (50%, same directory) |
| `Ctrl-a s` / `Ctrl-a Ctrl-s` | split top/bottom (50%, same directory). This replaces the default session chooser |
| `Ctrl-a c` | new window in the current directory |
| `Ctrl-a H` `J` `K` `L` | resize the pane by 5 (repeatable) |
| `Ctrl-a e` / `Ctrl-a E` | synchronize panes on / off (type into every pane) |
| `Ctrl-a Ctrl-d` | detach |
| `Ctrl-a r` | reload `~/.tmux.conf` ("Reloaded!") |
| `Ctrl-h/j/k/l` (no prefix) | move between panes, or pass the key through to Vim (vim-tmux-navigator) |
| `Ctrl-h/j/k/l`, `Ctrl-\` in copy mode | select the pane left/down/up/right/last |

`Ctrl-a l` is unbound (`unbind l`). All other default tmux bindings are unchanged.
Overrides go in `~/.tmux.conf.local`.

**tmuxp sessions:** `tmux/tmuxp/` is linked as `~/.config/tmuxp`. Arrange a session by
hand, run `tmuxp freeze <session>`, save it as `tmux/tmuxp/<name>.yaml`, edit it,
commit it, and next time (on any machine) run `tmuxp load <name>` (`-d` starts it
detached). See `tmux/tmuxp/README.md` and `example.yaml`. This replaces TPM,
resurrect and continuum.

## Language support

ALE checks files on open and on save, not while you type, like syntastic did. Problems
show as signs and in the location list, which opens when there are problems and closes
when there are none. ALE skips any tool that isn't installed. `:ALEFix` runs the fixers;
every filetype also gets `remove_trailing_lines` and `trim_whitespace`.

| language | syntax | lint (ALE) | LSP (ALE) | fixer (`:ALEFix`) | tags (ctags) | installed by |
|---|---|---|---|---|---|---|
| sh / bash | Vim + polyglot | shellcheck | bash-language-server | shfmt | Sh | Brewfile · Linux: packages + `npm -g` (user prefix only) |
| Ruby | vim-ruby, rspec.vim | rubocop | ruby-lsp | rubocop | Ruby | `gem install` into the active **rbenv** Ruby (install.sh) |
| Python | polyglot | ruff | pyright | ruff, ruff_format | Python | Brewfile · Linux: pipx |
| C / C++ | Vim + polyglot | clang-tidy, cppcheck | clangd | clang-format | C, C++ | Xcode / your llvm + Brewfile (cppcheck, bear) · Linux packages |
| Swift | swift.vim | swiftlint | sourcekit-lsp (if on PATH; Xcode) | — | — (no Swift parser) | Brewfile (swiftlint) ; Xcode |
| Go | vim-go | ALE defaults: gofmt, golangci-lint, gopls, go vet | gopls (ALE default) | — | Go | not installed by install.sh. `:GoInstallBinaries` |
| JavaScript | polyglot | eslint | — | — | JavaScript | not installed |
| x86 NASM (`.asm`, `.nasm`) | `nasm` | nasm | asm-lsp | — | Asm | Brewfile (asm-lsp) · Linux: `nasm` package, `cargo install asm-lsp` |
| GAS x86/ARM (`.s`, `.S`) | `asm` | llvm-mc (Homebrew llvm), else gcc | asm-lsp | — | Asm | as above |
| Z80 (`.z80`, `.z8a`) | `z8a` | — (ALE has no Z80 linter) | asm-lsp | — | Asm | as above |

**Ruby gems:** install.sh never installs gems into the system Ruby, because that needs
sudo. If `rbenv version` says `system`, it skips them. After installing a new Ruby
(`rbenv install …`), run `./install.sh update` to get ruby-lsp and rubocop for it.

**Swift root:** sourcekit-lsp's project root is the nearest `Package.swift`, else the
directory that holds an `.xcodeproj` / `.xcworkspace`.

### C/C++ projects need compile_commands.json

clangd gets your include paths and flags only from a compilation database:

- CMake: `cmake -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON`. ALE finds it in `build/`,
  `build/Debug`, `build/Release` or `bin/`. You can also `ln -s build/compile_commands.json .`.
- Make: `bear -- make`.

### Assembly

- `*.asm` is detected as `nasm` (Vim's default would be GAS `asm`), unless the file says
  otherwise. Put `asmsyntax=<ft>` in a comment in the first 5 lines, e.g. `; asmsyntax=z8a`
  for a Z80 source named `.asm`, or use `:set ft=z8a`.
- **NASM format** is picked per file: an `ORG` gives `-f bin`, `bits 64` gives
  `-f elf64`, anything else gives `-f elf`. Override it per buffer with
  `b:ale_nasm_nasm_options`.
- **GAS** sources are checked for the **host** CPU (arm64 on Apple Silicon). For another
  target, add a marker in a comment in the first 5 lines, or run `:AsmArch`:

  ```asm
  # asm-arch=x86_64              (x86-64 GAS)
  // asm-arch=aarch64            (ARM64 GAS on an x86 Linux box)
  ```

  or `:AsmArch x86_64-linux-gnu`. For a whole project, put this in `~/.vimrc.local`:
  `autocmd FileType asm if expand('%:p') =~ '/myproj/' | AsmArch x86_64 | endif`.
  (`gcc -target` works only when `gcc` is clang, as on macOS.)
- **asm-lsp** reads `.asm-lsp.toml` in the project (instruction sets: x86, x86-64, arm,
  arm64, riscv, z80, …). Run `asm-lsp gen-config` to create one. Its project root is the
  nearest `.asm-lsp.toml`, `compile_commands.json` or `compile_flags.txt`, else the git root.

### Tags

universal-ctags reads `~/.ctags.d/default.ctags`:

- a CoffeeScript regex parser
- JSON is not tagged
- `.git`, `node_modules`, `vendor/bundle`, `tmp` and `log` are excluded
- `.nasm`, `.z80` and `.z8a` are mapped to the Asm parser

vim-gutentags regenerates tags in the background for any project with `.git` (or `.hg`,
…). It uses `git ls-files` for the file list and stores tags in `~/.cache/vim/tags`, not
in your repo. `Ctrl-]`, `,f` and `,F` work as before.

## Other dotfiles

| file | contents |
|---|---|
| `~/.inputrc` | `set editing-mode vi`: vi mode for every readline program (bash, irb, python, …) |
| `~/.editrc` | editline (libedit: macOS `python`, `sqlite3`, …): `bind -v` (vi mode), `^R` incremental history search, Tab completion |
| `~/.gemrc` | `gem: --no-document`, rubygems.org as the only source, verbose, no backtrace |
| `~/.pryrc` | loads [jazz_fingers](https://github.com/plribeiro3000/jazz_fingers) (coloured prompt, amazing_print) if installed, else prints a hint |
| `~/.ctags.d/default.ctags` | see [Tags](#tags) |
| `~/.config/tmuxp/` | tmuxp sessions (see [tmux](#tmux)) |

### Homebrew packages (`Brewfile`)

`brew bundle --file=Brewfile` installs these. install.sh runs it unless `--no-packages`
or `--minimal` is given.

| formula | why |
|---|---|
| `zsh`, `git`, `tmux` | the basics |
| `tmuxp` | tmux session manager |
| `macvim` | provides `vim` and `mvim` (the terminal `vim` is MacVim's) |
| `ripgrep` | `:Ag` / `:Ack` in vim |
| `zoxide` | `z` / `zz` |
| `universal-ctags` | tags. Conflicts with the dead Exuberant `ctags` formula |
| `rbenv`, `ruby-build` | Ruby versions |
| `shellcheck`, `shfmt`, `bash-language-server` | sh/bash |
| `ruff`, `pyright` | Python |
| `swiftlint` | Swift (sourcekit-lsp comes with Xcode) |
| `bear`, `cppcheck` | C/C++ (clangd and clang-format come from Xcode or your own llvm) |
| `asm-lsp` | assembly language server |

---

## Changes from YADR

**Removed or replaced**

| YADR | now |
|---|---|
| fasd (`a s d f`, `z`, …) | **zoxide**: `z foo`, `zz` (interactive). `d` is Prezto's `dirs -v` again. `~/.fasd` is imported once |
| Rails / Zeus / Spring: shell aliases (`zs`, `sr`, `dbm`, `rs`, `c`, …), `,vv` `,cc` `,j*` in vim, Spring/Zeus spec runners, rdebugrc | removed. `co` is now `git co`. Kept: rbenv, vim-ruby, rspec, endwise, rubyblock, gemrc, pryrc |
| YADR helper aliases (`yav`, `ydv`, `ylv`, `yup`, `yip`) | removed |
| 2016 Prezto fork | upstream Prezto master + [compat overrides](#compatibility-overrides-zshconfd10-prezto-compatzsh) |
| Vundle | **vim-plug** (vendored) |
| syntastic | **ALE** (checks on open and save, like syntastic did) |
| neocomplete (broken on Vim ≥ 8.2.1066) | **ALE completion** from the LSP servers; `Ctrl-Space` = `Ctrl-n` |
| rking/ag.vim | **ack.vim + ripgrep**, with `:Ag`/`:AgFile` shims. Every `,ag ,af ,k ,K ,gd ,gg ,gcf` map works as before |
| vim-multiple-cursors | **vim-visual-multi**, same keys (`,mc`, then `Ctrl-n`/`Ctrl-p`/`Ctrl-x`) |
| matchit.zip | Vim's bundled matchit (`packadd! matchit`) |
| AutoTag (needed Python 2, never worked in MacVim) | **vim-gutentags**, tags in `~/.cache/vim/tags` |
| Exuberant ctags (2009), `~/.ctags` | **universal-ctags**, `~/.ctags.d/default.ctags`. `brew uninstall ctags` first if the old formula is installed |
| fzf (plugin only), tmux.vim, vim-jsx, deoplete-swift, csapprox, gruvbox, base16, ctrlp-cmatcher (never enabled), vim-rails and other orphaned plugins | removed |
| tmux: TPM / resurrect / continuum declarations (they never loaded) | removed. Use **tmuxp** |
| reattach-to-user-namespace | removed (obsolete since tmux 2.6) |
| YADR's `C-\` tmux binding (never loaded) | not bound in the root table (in vim, `Ctrl-\` opens NERDTree) |
| `~/.zsh.before` / `~/.zsh.after` / `~/.zsh.prompts` | `~/.zshrc.local` |
| `~/.vimrc.after` | `~/.vimrc.local` (`~/.vimrc.before` is unchanged) |
| `0_path.zsh` awk PATH hack | `typeset -U path` |
| iTerm `zs`/`zl` spec maps (shadowed Vim's `zs`/`zl`) | removed. `,rs` / `,rl` remain |

**Behaviour changes adopted**

- History moved to Prezto's default `~/.zsh_history`, with a one-off copy from
  `~/.zhistory`. `~/.zhistory` itself is left untouched.
- Persistent undo is on, stored in `~/.vim/backups`.
- The upstream Prezto changes listed under [compat overrides](#compatibility-overrides-zshconfd10-prezto-compatzsh):
  `Ctrl-_` undo, `Ctrl-Space` glob-alias, `INTERACTIVE_COMMENTS`, no
  `INC_APPEND_HISTORY`, `gpf`/`gpF`, `gSu`, real `run-help`, no `BRACE_CCL`.
- The iTerm2 integration loads once. kubectl completion loads only if kubectl exists.
- macOS-only aliases live in `conf.d/60-macos.zsh`. `vim=mvim` applies only when mvim exists.
- GNU grep ≥ 3.8 gets `GREP_COLORS` instead of the deprecated `GREP_COLOR`.
- git: the same aliases and settings. Kaleidoscope and the `mvim` editor moved to
  `git/macos.gitconfig`, so Linux falls back to `$EDITOR`.
- tmux: a single file. Splits use `-l 50%`, which needs tmux ≥ 3.1. All keys are unchanged.
- The ssh Prezto module (formerly ssh-agent) loads on Linux only.

## Updating

```sh
./install.sh update
```

This runs, in order:

1. `git pull --ff-only` (only if the branch has an upstream).
2. `git submodule update --init --remote zsh/prezto`, which moves Prezto to upstream
   master. Prezto's own submodules are then checked out at the commits Prezto pins.
   If Prezto moved, it prints the commands to commit the new gitlink:
   `git add zsh/prezto && git commit -m 'Update Prezto'`.
3. Relinks, so new files appear in `~`, and imports `~/.fasd` into zoxide if that hasn't
   happened yet.
4. `vim +PlugUpgrade +PlugUpdate`.
5. `brew bundle`  (skipped with `--no-packages`).
6. `gem update ruby-lsp rubocop` in the active rbenv Ruby, or installs them if missing.

## Troubleshooting

- **`brew bundle` fails on universal-ctags:** the old Exuberant `ctags` formula is
  installed. Run `brew uninstall ctags`. install.sh warns about this.
- **"rbenv selects the system Ruby … skipping":** install a Ruby
  (`rbenv install 3.x && rbenv global 3.x`), then run `./install.sh update`.
- **clangd can't find headers:** generate `compile_commands.json`. See
  [C/C++](#cc-projects-need-compile_commandsjson).
- **Bogus assembly errors** (wrong CPU, `global` rejected): set the GAS target with
  `asm-arch=` or `:AsmArch`, or set the NASM format with `b:ale_nasm_nasm_options`. See
  [Assembly](#assembly).
- **What is ALE running?** Run `:ALEInfo` in the buffer.
- **Re-run the YADR customisation check:**
  `rm ~/.local/state/dotfiles/yadr-checked && ./install.sh --dry-run`.
- **Roll back:** run `./install.sh uninstall`, then move the files you want back from
  `~/.dotfiles-backup/<timestamp>/`. Use `command mv` if your `mv` is aliased to `mv -i`.
  `~/.yadr` is never touched, so you can relink YADR from there.
- **History looks empty or old:** a shell from the old setup is still writing to
  `~/.zhistory`. Close it and open a new terminal.
- **zsh starts without Prezto:** the submodule is empty. Run
  `git submodule update --init --recursive`.
- **Testing changes safely:** `HOME=$(mktemp -d) ./install.sh --no-packages --yes`.

### Known quirks

These are inherited from YADR and left as they are:

- vimrc maps `p`/`P` to auto-indent pasted text, but YankRing remaps `p`/`P`, so the
  auto-indent never runs.
- `settings/yankring.vim` maps the literal keys `C-y` (C, -, y), not `Ctrl-y`. Use `,yr`.
- `Cmd-j`/`Cmd-k` from `yadr-keymap-mac.vim` (paragraph/method jumps) are overridden by
  `yadr-wrapping.vim` (`gj`/`gk`), except in Ruby, RSpec and JavaScript buffers, which
  get buffer-local maps.
- `sgi` uses `--no-ri --no-rdoc`, which current RubyGems rejects. `portforward` uses
  `ipfw`, which modern macOS no longer has.

## Learning zsh

- [A User's Guide to the Z-Shell](https://zsh.sourceforge.io/Guide/) (Peter Stephenson).
  Chapter 4 covers the line editor, chapter 5 substitutions, chapter 6 completion.
- *From Bash to Z Shell* (Kiddle, Peek, Stephenson; Apress). The book on interactive zsh.
- The manual: `man zshzle` (widgets, key maps), `man zshexpn` (globbing, `**/*`, qualifiers),
  `man zshoptions`, `man zshcontrib` (`zmv`, `edit-command-line`). Inside the shell,
  `run-help <cmd>` opens help for a builtin.
- Prezto modules: `zsh/prezto/modules/*/README.md` and their `init.zsh`. The full option
  list is in `zsh/prezto/runcoms/zpreztorc`.
- `bindkey -M viins`, `bindkey -M vicmd` and `alias` show what's loaded right now.
- Vim: `:help plug`, `:help ale`, `:help visual-multi`, `:help ack`. Also `zoxide --help`
  and [tmuxp](https://tmuxp.git-pull.com).

## Credits

- [YADR (skwp/dotfiles)](https://github.com/skwp/dotfiles) by Yan Pritzker and
  contributors: the prompt, aliases, Vim key maps and settings, tmux config, and this
  README's structure.
- [Prezto](https://github.com/sorin-ionescu/prezto) by Sorin Ionescu and contributors.
- The authors of every plugin linked above. Steve Losh, Gary Bernhardt and Janus for the
  snippets credited in `vim/settings/`.
