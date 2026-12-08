#
# Untracked secrets (tokens etc.), if present.
#
if [[ -r ~/.secrets ]]; then
  source ~/.secrets
fi
