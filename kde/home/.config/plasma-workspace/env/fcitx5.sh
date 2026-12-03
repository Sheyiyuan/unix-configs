# Input method environment for X11/Xwayland and Qt/GTK apps.
# KDE Wayland native apps use the input-method protocol via KWin.
export XMODIFIERS=@im=fcitx
export GTK_IM_MODULE=fcitx
export QT_IM_MODULE=fcitx
export SDL_IM_MODULE=fcitx
