" Search with ripgrep through mileszs/ack.vim (replaces rking/ag.vim).
let g:ackprg = 'rg --vimgrep --smart-case'

" ag.vim compatibility: :Ag behaved like :grep (jump to the first match),
" :Ag! did not jump — :Ack / :Ack! behave the same way.
command! -bang -nargs=* -complete=file Ag Ack<bang> <args>

" :AgFile — ag -g (list files whose path matches a pattern) via `rg --files`.
" (ack.vim's :AckFile passes -g, which means --glob to rg, so it can't be used.)
function! s:AgFile(bang, args) abort
  let l:pat = substitute(a:args, '^\s*\([''"]\)\(.*\)\1\s*$', '\2', '')
  if empty(l:pat)
    let l:pat = expand('<cword>')
  endif
  let l:files = systemlist('rg --files | rg --smart-case -e ' . shellescape(l:pat))
  call setqflist([], ' ', {'title': ':AgFile ' . a:args, 'lines': l:files, 'efm': '%f'})
  botright copen
  if !a:bang && !empty(l:files)
    wincmd p
    cfirst
  endif
endfunction
command! -bang -nargs=* -complete=file AgFile call s:AgFile(<bang>0, <q-args>)

" Open the Ag command and place the cursor into the quotes
nmap ,ag :Ag ""<Left>
nmap ,af :AgFile ""<Left>
