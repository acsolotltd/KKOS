name=shared-mime-info version=2.4 deps="musl glib libxml2" desc="MIME type database"
url=https://gitlab.freedesktop.org/xdg/shared-mime-info/-/archive/2.4/shared-mime-info-2.4.tar.gz
build() {
    meson_pkg -Dupdate-mimedb=false -Dbuild-translations=false
    # the mime cache is compiled by image.sh with the host's update-mime-database
}
