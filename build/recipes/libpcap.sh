name=libpcap version=1.10.5 deps="musl" desc="packet capture library"
url=https://www.tcpdump.org/release/libpcap-1.10.5.tar.gz
build() { autotools --with-pcap=linux --disable-dbus --disable-bluetooth --disable-rdma --without-libnl; }
