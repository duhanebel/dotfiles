# tmuxp sessions

This directory is linked to `~/.config/tmuxp`, so every `*.yaml` here is a
session `tmuxp load <name>` can start.

Workflow:

1. Arrange a tmux session by hand (windows, splits, working dirs, commands).
2. Snapshot it: `tmuxp freeze <session>` — save it as `~/.config/tmuxp/<name>.yaml`.
3. Edit the YAML: drop noise, set `start_directory`, add `shell_command`s.
4. Commit it in this repo (`tmux/tmuxp/<name>.yaml`).
5. Next time (any machine): `tmuxp load <name>` (add `-d` to start detached).

See `example.yaml` for the format.
