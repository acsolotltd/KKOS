# Installed system: after logging in on tty1, start the desktop. (The live system auto-starts it.)
if [ "$(tty 2>/dev/null)" = /dev/tty1 ] && [ -z "$DISPLAY" ] && [ -x /usr/bin/kk-session ]; then
    exec /usr/bin/kk-session
fi
