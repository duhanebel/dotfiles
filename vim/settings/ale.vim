" ALE — linting, fixing, LSP (replaces syntastic). Missing tools are skipped.
" (g:ale_completion_enabled is set in vimrc, before ALE loads.)

" syntastic behaved like this: check on open and on save, not while typing.
let g:ale_lint_on_text_changed = 'never'
let g:ale_lint_on_insert_leave = 0
let g:ale_lint_on_enter = 1
let g:ale_lint_on_save = 1

" syntastic_enable_signs=1 / auto_jump=0: ALE defaults.
" syntastic_auto_loc_list=1: open the location list when there are problems,
" close it when there are none.
let g:ale_set_loclist = 1
let g:ale_open_list = 1
let g:ale_keep_list_window_open = 0
" (syntastic's "quiet warnings" has no ALE equivalent; warnings are shown.)

" llvm-mc (asm linter) is usually not on PATH: Homebrew's llvm is keg-only.
if !executable('llvm-mc')
  for s:p in ['/opt/homebrew/opt/llvm/bin/llvm-mc', '/usr/local/opt/llvm/bin/llvm-mc']
    if executable(s:p)
      let g:ale_asm_llvm_mc_executable = s:p
      break
    endif
  endfor
  unlet! s:p
endif

let g:ale_linters = {
      \ 'sh':         ['shellcheck', 'language_server'],
      \ 'bash':       ['shellcheck', 'language_server'],
      \ 'ruby':       ['rubocop', 'ruby_lsp'],
      \ 'python':     ['ruff', 'pyright'],
      \ 'javascript': ['eslint'],
      \ 'swift':      ['swiftlint'] + (executable('sourcekit-lsp') ? ['sourcekitlsp'] : []),
      \ 'c':          ['clangd', 'clangtidy', 'cppcheck'],
      \ 'cpp':        ['clangd', 'clangtidy', 'cppcheck'],
      \ 'asm':        [executable(get(g:, 'ale_asm_llvm_mc_executable', 'llvm-mc')) ? 'llvm_mc' : 'gcc', 'asm_lsp'],
      \ 'nasm':       ['nasm', 'asm_lsp'],
      \ 'z8a':        ['asm_lsp'],
      \ }

" :ALEFix (not run on save)
let g:ale_fixers = {
      \ '*':      ['remove_trailing_lines', 'trim_whitespace'],
      \ 'sh':     ['shfmt'],
      \ 'ruby':   ['rubocop'],
      \ 'python': ['ruff', 'ruff_format'],
      \ 'c':      ['clang-format'],
      \ 'cpp':    ['clang-format'],
      \ }

" --- C / C++: clangd (LSP: completion, :ALEGoToDefinition, :ALEHover), plus
" clang-tidy / cppcheck when installed. clangd is found on PATH. ALE looks for
" compile_commands.json in the project root and in these build dirs and passes
" -compile-commands-dir to clangd.
let g:ale_c_parse_compile_commands = 1
let g:ale_c_build_dir_names = ['build', 'build/Debug', 'build/Release', 'bin']

" --- Assembly
" GAS (.s/.S, filetype asm): llvm-mc if available, else gcc/clang. Both assemble
" for the host CPU unless told otherwise. Pick the target per buffer with
"   :AsmArch x86_64        (or aarch64, armv7, x86_64-apple-macos, ...)
" or put `asm-arch=<triple>` in a comment in the first 5 lines of the file.
" (gcc's -target works only when `gcc` is clang, as on macOS.)
function! s:AsmArch(triple) abort
  let b:ale_asm_llvm_mc_options = '--triple=' . a:triple
  let b:ale_asm_gcc_options = '-Wall -target ' . a:triple
  if exists(':ALELint') | ALELint | endif
endfunction
command! -nargs=1 AsmArch call s:AsmArch(<q-args>)

function! s:AsmArchFromHeader() abort
  let l:m = matchlist(join(getline(1, 5), ' '), 'asm-arch[=:]\s*\([A-Za-z0-9_.-]\+\)')
  if !empty(l:m)
    call s:AsmArch(l:m[1])
  endif
endfunction
" NASM (.asm/.nasm): nasm defaults to -f bin, which rejects `global`/`extern`.
" Pick the output format like a typical kernel/OS build does: flat binaries have
" an ORG (boot sectors) -> bin; `bits 64` -> elf64; otherwise elf (32-bit).
" Override with b:ale_nasm_nasm_options (e.g. in ~/.vimrc.local).
function! s:NasmFormat() abort
  if exists('b:ale_nasm_nasm_options') | return | endif
  if search('\c^\s*\[\=org\>', 'nw')
    let b:ale_nasm_nasm_options = '-f bin'
  elseif search('\c^\s*\[\=bits\s\+64', 'nw')
    let b:ale_nasm_nasm_options = '-f elf64'
  else
    let b:ale_nasm_nasm_options = '-f elf'
  endif
endfunction

augroup dotfiles_asm_arch
  autocmd!
  autocmd FileType asm call s:AsmArchFromHeader()
  autocmd FileType nasm call s:NasmFormat()
augroup END

" asm-lsp (x86/x86-64, ARM/ARM64, RISC-V, Z80, AVR, 6502, MIPS): hover,
" completion, diagnostics. Configure per project with .asm-lsp.toml.
function! s:AsmLspRoot(buffer) abort
  for l:marker in ['.asm-lsp.toml', 'compile_commands.json', 'compile_flags.txt']
    let l:found = ale#path#FindNearestFile(a:buffer, l:marker)
    if !empty(l:found) | return fnamemodify(l:found, ':h') | endif
  endfor
  let l:git = ale#path#FindNearestDirectory(a:buffer, '.git')
  return !empty(l:git) ? fnamemodify(l:git, ':h:h') : expand('#' . a:buffer . ':p:h')
endfunction
if executable('asm-lsp')
  for s:ft in ['asm', 'nasm', 'z8a']
    call ale#linter#Define(s:ft, {
          \ 'name': 'asm_lsp',
          \ 'lsp': 'stdio',
          \ 'executable': 'asm-lsp',
          \ 'command': '%e',
          \ 'project_root': function('s:AsmLspRoot'),
          \ })
  endfor
  unlet! s:ft
endif

" --- Swift: swiftlint (if installed) + sourcekit-lsp (ALE's bundled linter, from
" PATH; on macOS /usr/bin/sourcekit-lsp is the Xcode shim). Project root:
" nearest Package.swift, else the dir holding an .xcodeproj / .xcworkspace.
function! s:SwiftRoot(buffer) abort
  let l:pkg = ale#path#FindNearestFile(a:buffer, 'Package.swift')
  if !empty(l:pkg)
    return fnamemodify(l:pkg, ':h')
  endif
  let l:dir = fnamemodify(bufname(a:buffer), ':p:h')
  while 1
    if !empty(glob(l:dir . '/*.xcodeproj', 1, 1)) || !empty(glob(l:dir . '/*.xcworkspace', 1, 1))
      return l:dir
    endif
    let l:parent = fnamemodify(l:dir, ':h')
    if l:parent ==# l:dir | return '' | endif
    let l:dir = l:parent
  endwhile
endfunction
let g:ale_root = extend(get(g:, 'ale_root', {}), {'sourcekitlsp': function('s:SwiftRoot')})
