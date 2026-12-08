" Tags: vim-gutentags keeps a tags file per project (any dir with .git, .hg, ...)
" up to date in the background with universal-ctags. Tag files live outside the
" project in ~/.cache/vim/tags; gutentags adds that file to the buffer's 'tags',
" so Ctrl-], :tag, ,f and ,F (smart_jump_to_tag.vim) find them.
let g:gutentags_cache_dir = expand('~/.cache/vim/tags')
if !isdirectory(g:gutentags_cache_dir)
  silent! call mkdir(g:gutentags_cache_dir, 'p', 0700)
endif
" Only tag files git knows about (respects .gitignore); plain ctags -R elsewhere.
let g:gutentags_file_list_command = {'markers': {'.git': 'git ls-files --cached --others --exclude-standard'}}
" Don't run if there's no ctags binary.
let g:gutentags_enabled = executable('ctags')
