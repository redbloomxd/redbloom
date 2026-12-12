# material-you: файл перезаписывается шеллом
set -g fish_color_normal f9e0dd
set -g fish_color_command f9b6ae --bold
set -g fish_color_keyword ffcf93
set -g fish_color_param f9e0dd
set -g fish_color_option e7bdb8
set -g fish_color_quote ffe0bd
set -g fish_color_error f97386 --bold
set -g fish_color_comment 84716f
set -g fish_color_operator ffcf93
set -g fish_color_end f9b6ae
set -g fish_color_escape ffe0bd
set -g fish_color_redirection e7bdb8
set -g fish_color_autosuggestion 84716f
set -g fish_color_valid_path --underline
set -g fish_color_selection --background=76453f
set -g fish_color_search_match --background=76453f
set -g fish_pager_color_progress 84716f
set -g fish_pager_color_prefix f9b6ae --bold
set -g fish_pager_color_completion f9e0dd
set -g fish_pager_color_description bca6a3
set -g fish_pager_color_selected_background --background=76453f
set -gx LS_COLORS 'di=1;38;2;249;182;174:ln=38;2;255;224;189:ex=1;38;2;255;207;147:*.png=38;2;231;189;184:*.jpg=38;2;231;189;184:*.jpeg=38;2;231;189;184:*.webp=38;2;231;189;184:*.gif=38;2;231;189;184:*.mp4=38;2;231;189;184:*.mkv=38;2;231;189;184:*.mp3=38;2;231;189;184:*.flac=38;2;231;189;184:*.blend=38;2;231;189;184:*.zip=38;2;249;115;134:*.7z=38;2;249;115;134:*.tar=38;2;249;115;134:*.gz=38;2;249;115;134:*.xz=38;2;249;115;134:*.rpm=38;2;249;115;134'

function __my_pill --argument-names bg ink text
    set_color $bg; echo -n \ue0b6
    set_color -b $bg $ink --bold; echo -n $text
    set_color normal; set_color $bg; echo -n \ue0b4
    set_color normal
end

function fish_prompt
    set -l last $status
    # обои сменились: подхватываем новые цвета без перезапуска
    set -l f ~/.config/fish/material-you.fish
    set -l m (path mtime -- $f)
    if test "$m" != "$__my_mtime"
        set -g __my_mtime $m
        source $f
    end
    echo
    __my_pill f9b6ae 61332e (prompt_pwd)
    set -l branch (command git branch --show-current 2>/dev/null)
    if test -n "$branch"
        echo -n ' '
        __my_pill ffcf93 644515 "$branch"
    end
    if test $last -eq 0
        set_color f9b6ae
    else
        set_color f97386
    end
    echo -n ' ❯ '
    set_color normal
end

function fish_right_prompt
    if set -q CMD_DURATION; and test $CMD_DURATION -gt 3000
        __my_pill 513431 dfb6b0 (math -s0 $CMD_DURATION / 1000)s
    end
end
