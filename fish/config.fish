# ~/.config/fish/config.fish
# Минимальный чистый конфиг. Никаких плагинов, только встроенные возможности fish.

# Без приветствия
set -g fish_greeting

# Всё ниже нужно только в интерактивном шелле
status is-interactive; or return

# ── PATH и переменные ───────────────────────────────────────────
fish_add_path -g ~/.local/bin

set -gx EDITOR nano
set -gx VISUAL $EDITOR
set -gx PAGER less
set -gx LESS -R

# ── Цвета ───────────────────────────────────────────────────────
set -g fish_color_normal       normal
set -g fish_color_command      green
set -g fish_color_param        normal
set -g fish_color_option       cyan
set -g fish_color_quote        yellow
set -g fish_color_error        red --bold
set -g fish_color_comment      brblack
set -g fish_color_operator     cyan
set -g fish_color_end          magenta
set -g fish_color_escape       cyan
set -g fish_color_redirection  cyan
set -g fish_color_autosuggestion brblack
set -g fish_color_valid_path   --underline
set -g fish_color_selection    --background=brblack
set -g fish_pager_color_progress    brblack
set -g fish_pager_color_prefix      cyan --bold
set -g fish_pager_color_completion  normal
set -g fish_pager_color_description brblack

# ── Git в промпте ───────────────────────────────────────────────
set -g __fish_git_prompt_showdirtystate 1
set -g __fish_git_prompt_showuntrackedfiles 1
set -g __fish_git_prompt_color_branch brblack
set -g __fish_git_prompt_char_dirtystate '*'
set -g __fish_git_prompt_char_untrackedfiles '+'

# ── Промпт: ~/путь (ветка) ❯ ────────────────────────────────────
# Стрелка зелёная, если прошлая команда успешна, и красная, если нет.
function fish_prompt
    set -l last_status $status

    set_color blue
    echo -n (prompt_pwd)

    set_color brblack
    echo -n (fish_vcs_prompt ' (%s)')

    if test $last_status -eq 0
        set_color green
    else
        set_color red
    end
    echo -n ' ❯ '
    set_color normal
end

# Справа: время выполнения, если команда шла дольше 3 секунд
function fish_right_prompt
    if set -q CMD_DURATION; and test $CMD_DURATION -gt 3000
        set_color brblack
        printf '%ds' (math -s0 $CMD_DURATION / 1000)
        set_color normal
    end
end

# ── Сокращения (abbr раскрываются при вводе, видно, что выполнится) ──
abbr -a .. 'cd ..'
abbr -a ... 'cd ../..'

abbr -a g   git
abbr -a gs  'git status'
abbr -a ga  'git add'
abbr -a gc  'git commit'
abbr -a gp  'git push'
abbr -a gl  'git pull'
abbr -a gd  'git diff'

abbr -a fpu  'flatpak update'
abbr -a pinecone 'flatpak run io.github.elyprismlauncher.ElyPrismLauncher'

# ── Алиасы ──────────────────────────────────────────────────────
alias ls  'ls --color=auto --group-directories-first'
alias ll  'ls -lAh --color=auto --group-directories-first'
alias grep 'grep --color=auto'

# ── Функции ─────────────────────────────────────────────────────
# mkcd папка: создать папку и перейти в неё
function mkcd --description 'mkdir + cd'
    mkdir -p -- $argv[1]; and cd -- $argv[1]
end

# extract файл: распаковать почти любой архив
function extract --description 'Распаковать архив'
    switch $argv[1]
        case '*.tar.gz' '*.tgz';  tar xzf $argv[1]
        case '*.tar.bz2';         tar xjf $argv[1]
        case '*.tar.xz';          tar xJf $argv[1]
        case '*.tar';             tar xf  $argv[1]
        case '*.zip';             unzip   $argv[1]
        case '*.7z';              7z x    $argv[1]
        case '*';                 echo "Неизвестный формат: $argv[1]"; return 1
    end
end

# Цвета из обоев (перекрывают настройки выше)
source ~/.config/fish/material-you.fish
