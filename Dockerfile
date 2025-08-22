# Multi-stage build for nfs-ganesha
# Builder stage
FROM ubuntu:24.04 AS builder

ENV LANG=C.UTF-8 LC_ALL=C.UTF-8 DEBIAN_FRONTEND=noninteractive

# Base build dependencies (rough superset; trim if needed)
RUN apt-get update -y && \
    apt-get install -y --no-install-recommends \
      build-essential cmake git bison flex pkg-config \
      dbus libcap-dev libblkid-dev uuid-dev \
      libnfsidmap-dev libtirpc-dev libkrb5-dev \
      libssl-dev libacl1-dev libattr1-dev \
  libevent-dev liburcu-dev ca-certificates \
  libnsl-dev \
      which file tar findutils && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /build

# Copy source (expect submodule present; if not, init inside container)
COPY . /build

# Ensure submodules (libntirpc) are present if the context was not recursive
RUN git submodule update --init --recursive || true

# Configure & build
# Use out-of-source build directory build_dir
RUN cmake -B build_dir -S src \
      -DCMAKE_BUILD_TYPE=RelWithDebInfo \
      -DUSE_FSAL_CEPH=OFF \
      -DUSE_FSAL_GLUSTER=OFF \
      -DUSE_FSAL_RGW=OFF \
      -DUSE_FSAL_LIZARDFS=OFF \
      -DUSE_FSAL_KVSFS=OFF \
      -DUSE_FSAL_GPFS=OFF \
      -DUSE_FSAL_LUSTRE=OFF \
      -DUSE_FSAL_SAUNAFS=OFF \
      -DUSE_GTEST=OFF \
      -DUSE_CUNIT=OFF \
      -DUSE_MONITORING=OFF \
      -DCMAKE_INSTALL_PREFIX=/usr && \
    cmake --build build_dir -- -j"$(nproc)" && \
  cmake --install build_dir --prefix /usr

# Staging (install already placed into image FS of this stage under /usr)

# Runtime stage
FROM ubuntu:24.04 AS runtime

LABEL org.opencontainers.image.source="https://github.com/nfs-ganesha/nfs-ganesha" \
      org.opencontainers.image.title="nfs-ganesha" \
      org.opencontainers.image.description="User-space NFS server (Ganesha)" \
      org.opencontainers.image.licenses="LGPL-3.0-or-later"

# Runtime dependencies (keep small). Some come via base.
RUN apt-get update -y && \
    apt-get install -y --no-install-recommends \
      libcap2 libblkid1 libuuid1 dbus \
  nfs-common rpcbind libnfsidmap1 libattr1 libtirpc3 libkrb5-3 libgssapi-krb5-2 libacl1 liburcu8 libnsl2 ca-certificates && \
    rm -rf /var/lib/apt/lists/*

# Copy ganesha from builder
COPY --from=builder /usr /usr

# Create required directories
RUN mkdir -p /etc/ganesha /var/log/ganesha /var/run/ganesha && \
    touch /var/log/ganesha/ganesha.log

# Provide a minimal sample config if none is mounted
ADD src/config_samples/ganesha.conf.example /etc/ganesha/ganesha.conf.example

# Entry point script
COPY docker-entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

VOLUME ["/etc/ganesha", "/var/log/ganesha", "/var/lib/nfs", "/var/run/ganesha"]

# NFS related ports (adjust based on your config). 2049 main NFS, 111 rpcbind.
EXPOSE 2049/tcp 2049/udp 111/tcp 111/udp

ENTRYPOINT ["/entrypoint.sh"]
CMD ["server"]
