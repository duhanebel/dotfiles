" Assembly filetypes.
"   *.s / *.S        -> asm  (GAS; Vim's default, untouched)
"   *.asm            -> nasm (Vim defaults to GAS `asm`), unless the file says
"                       otherwise: an `asmsyntax=<ft>` comment in the first 5
"                       lines, or Vim's MASM/TI heuristics. Z80 sources named
"                       .asm: add `; asmsyntax=z8a` near the top.
"   *.nasm           -> nasm (Vim's default)
"   *.z80 / *.z8a    -> z8a  (Vim's Z80 syntax)
autocmd BufNewFile,BufRead *.asm
      \ let b:asmsyntax = '' |
      \ call dist#ft#FTasmsyntax() |
      \ execute 'setlocal filetype=' . (b:asmsyntax ==# '' ? 'nasm' : b:asmsyntax)
autocmd BufNewFile,BufRead *.z80 setlocal filetype=z8a
