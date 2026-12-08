" Multiple cursors via mg979/vim-visual-multi (replaces vim-multiple-cursors).
" Same keys as before: ,mc starts (word under cursor / visual selection);
" then Ctrl-n adds the next match, Ctrl-p removes the current one and goes
" back, Ctrl-x skips the current match, Esc quits.
let g:VM_default_mappings = 0
let g:VM_mouse_mappings = 0
let g:VM_maps = {}
let g:VM_maps['Find Under']         = ',mc'
let g:VM_maps['Find Subword Under'] = ',mc'
let g:VM_maps['Find Next']          = '<C-n>'
let g:VM_maps['Remove Region']      = '<C-p>'
let g:VM_maps['Skip Region']        = '<C-x>'
let g:VM_maps['Exit']               = '<Esc>'
