# NOTE: dbus-launch is what startxfce4 uses to create the session bus
name=dbus version=1.14.10 deps="musl expat libX11" desc="D-Bus message bus (session bus for the desktop)"
url=https://dbus.freedesktop.org/releases/dbus/dbus-1.14.10.tar.xz
build() {
    autotools --with-x --disable-tests --disable-doxygen-docs --disable-xml-docs --disable-systemd --disable-selinux \
        --disable-apparmor --disable-libaudit --with-system-socket=/run/dbus/system_bus_socket --with-system-pid-file=/run/dbus/pid
}
