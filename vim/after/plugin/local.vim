" Loaded after all plugins, so local mappings can override plugin ones.
if filereadable(expand("~/.vimrc.local"))
  source ~/.vimrc.local
endif
