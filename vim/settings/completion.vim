" Completion (replaces neocomplete, which is broken on Vim >= 8.2.1066).
" ALE provides as-you-type completion from LSP servers (ruby-lsp,
" bash-language-server, pyright) — see vimrc for g:ale_completion_enabled.
" neocomplete had no Tab/CR maps here; the only map was Ctrl-Space:

" Map standard Ctrl-N completion to Ctrl-Space
inoremap <C-Space> <C-n>

" Enable omni completion.
autocmd FileType css setlocal omnifunc=csscomplete#CompleteCSS
autocmd FileType html,markdown setlocal omnifunc=htmlcomplete#CompleteTags
autocmd FileType javascript setlocal omnifunc=javascriptcomplete#CompleteJS
autocmd FileType python setlocal omnifunc=python3complete#Complete
autocmd FileType xml setlocal omnifunc=xmlcomplete#CompleteTags
autocmd FileType ruby setlocal omnifunc=rubycomplete#Complete
