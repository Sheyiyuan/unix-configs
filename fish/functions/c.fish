function c --description '终端颜色色卡（优先 pastel，否则 ANSI 预览）'
    if type -q pastel
        pastel color $argv
        return
    end

    if test (count $argv) -eq 0
        for color in red green yellow blue magenta cyan white
            set_color $color
            printf '%s ' $color
        end
        set_color normal
        printf '\n'
    else
        for color in $argv
            set_color $color
            printf '%s\n' $color
        end
        set_color normal
    end
end
