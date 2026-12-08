" Plugins, managed by vim-plug (vendored in vim/autoload/plug.vim).
"   :PlugInstall  :PlugUpdate  :PlugClean  :PlugUpgrade (or ./install.sh update)
" Order follows YADR's old vundle files (ruby, languages, git, appearance,
" textobjects, search, project, editing, swift, go).

call plug#begin('~/.vim/plugged')

" --- Ruby
Plug 'tpope/vim-rake'
Plug 'vim-ruby/vim-ruby'
Plug 'keith/rspec.vim'
Plug 'skwp/vim-iterm-rspec'
Plug 'ck3g/vim-change-hash-syntax'
Plug 'tpope/vim-bundler'

" --- Languages / linting
Plug 'vim-polyglot/vim-polyglot'
Plug 'garbas/vim-snipmate'
Plug 'honza/vim-snippets'
Plug 'jtratner/vim-flavored-markdown'
Plug 'dense-analysis/ale'                 " replaces syntastic + neocomplete
Plug 'nelstrom/vim-markdown-preview'
Plug 'skwp/vim-html-escape'
Plug 'jparise/vim-graphql'

" --- Git
Plug 'gregsexton/gitv'
Plug 'mattn/vim-gist'
Plug 'tpope/vim-fugitive'
Plug 'tpope/vim-git'

" --- Appearance
Plug 'chrisbra/Colorizer'
Plug 'skwp/vim-colors-solarized'
Plug 'itchyny/lightline.vim'
Plug 'xsunsmile/showmarks'

" --- Text objects
Plug 'austintaylor/vim-indentobject'
Plug 'bootleq/vim-textobj-rubysymbol'
Plug 'coderifous/textobj-word-column.vim'
Plug 'kana/vim-textobj-datetime'
Plug 'kana/vim-textobj-entire'
Plug 'kana/vim-textobj-function'
Plug 'kana/vim-textobj-user'
Plug 'lucapette/vim-textobj-underscore'
Plug 'preservim/vim-indent-guides'
Plug 'nelstrom/vim-textobj-rubyblock'
Plug 'thinca/vim-textobj-function-javascript'
Plug 'wellle/targets.vim'

" --- Search
Plug 'justinmk/vim-sneak'
Plug 'mileszs/ack.vim'                    " replaces rking/ag.vim (:Ag shims in settings/ack.vim)
Plug 'henrik/vim-indexed-search'
Plug 'nelstrom/vim-visual-star-search'
Plug 'skwp/greplace.vim'
Plug 'easymotion/vim-easymotion'

" --- Project
Plug 'jistr/vim-nerdtree-tabs'
Plug 'preservim/nerdtree'
Plug 'ctrlpvim/ctrlp.vim'
Plug 'xolox/vim-misc'
Plug 'xolox/vim-session'

" --- Editing
Plug 'AndrewRadev/splitjoin.vim'
Plug 'Raimondi/delimitMate'
Plug 'briandoll/change-inside-surroundings.vim'
Plug 'godlygeek/tabular'
Plug 'tomtom/tcomment_vim'
Plug 'vim-scripts/camelcasemotion'
Plug 'mg979/vim-visual-multi'             " replaces vim-multiple-cursors
Plug 'keith/investigate.vim'
Plug 'chrisbra/NrrwRgn'
Plug 'christoomey/vim-tmux-navigator'
Plug 'MarcWeber/vim-addon-mw-utils'
Plug 'bogado/file-line'
Plug 'mattn/webapi-vim'
Plug 'sjl/gundo.vim'
Plug 'skwp/YankRing.vim'
Plug 'tomtom/tlib_vim'
Plug 'tpope/vim-abolish'
Plug 'tpope/vim-endwise'
Plug 'tpope/vim-ragtag'
Plug 'tpope/vim-repeat'
Plug 'tpope/vim-surround'
Plug 'tpope/vim-unimpaired'
Plug 'vim-scripts/AnsiEsc.vim'
Plug 'ludovicchabant/vim-gutentags'      " replaces AutoTag (needed +python2)
Plug 'vim-scripts/lastpos.vim'
Plug 'vim-scripts/sudo.vim'
Plug 'goldfeld/ctrlr.vim'
Plug 'editorconfig/editorconfig-vim'

" --- Swift / Go (from the 'Custom config' commit)
Plug 'keith/swift.vim'
Plug 'fatih/vim-go'

call plug#end()
