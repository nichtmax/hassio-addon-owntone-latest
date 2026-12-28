FROM owntone/owntone:29.4 AS shairport-build

ARG SHAIRPORT_SYNC_VERSION=5.9
ARG SHAIRPORT_SYNC_SHA256=4f64fa88742f980be8fb376938f8a5d5eab535bfb042da3184074d5ec7d0909e

RUN apk add --no-cache \
        autoconf \
        automake \
        avahi-dev \
        build-base \
        curl \
        ffmpeg-dev \
        libconfig-dev \
        libgcrypt-dev \
        libplist-dev \
        libplist-util \
        libsodium-dev \
        linux-headers \
        util-linux-dev \
        xxd \
        libtool \
        openssl-dev \
        pkgconf \
        popt-dev

ARG NQPTP_VERSION=1.2.9
ARG NQPTP_SHA256=6aa1d73b8ee760bf19378c319db0d0537a867ff961764b150e19f87d96a02210
WORKDIR /tmp/nqptp
RUN curl -fsSL "https://github.com/mikebrady/nqptp/archive/refs/tags/${NQPTP_VERSION}.tar.gz" -o source.tar.gz \
    && printf '%s  %s\n' "$NQPTP_SHA256" source.tar.gz | sha256sum -c - \
    && tar -xzf source.tar.gz --strip-components=1 \
    && autoreconf -fi && ./configure && make -j2

WORKDIR /tmp/shairport-sync
RUN curl -fsSL \
        "https://github.com/mikebrady/shairport-sync/archive/refs/tags/${SHAIRPORT_SYNC_VERSION}.tar.gz" \
        -o source.tar.gz \
    && printf '%s  %s\n' "${SHAIRPORT_SYNC_SHA256}" source.tar.gz | sha256sum -c - \
    && mkdir source \
    && tar -xzf source.tar.gz -C source --strip-components=1

WORKDIR /tmp/shairport-sync/source
RUN autoreconf -fi \
    && ./configure \
        --prefix=/usr \
        --sysconfdir=/etc \
        --with-airplay-2 \
        --with-avahi \
        --with-ffmpeg \
        --with-metadata \
        --with-metadata-pipe \
        --with-pipe \
        --with-ssl=openssl \
    && make -j2 \
    && make DESTDIR=/tmp/shairport-install install

# OwnTone 29.x official image (Alpine + OpenRC). OpenRC manages OwnTone,
# Avahi, D-Bus, the deterministic renderer, and the focused Shairport bridge.
FROM owntone/owntone:29.4

ARG BUILD_ARCH
ARG BUILD_VERSION=dev

LABEL \
    io.hass.version="${BUILD_VERSION}" \
    io.hass.type="app" \
    io.hass.arch="${BUILD_ARCH}" \
    org.opencontainers.image.title="OwnTone Home Assistant App" \
    org.opencontainers.image.description="OwnTone with a focused Shairport Sync pipe receiver" \
    org.opencontainers.image.source="https://github.com/nichtmax/hassio-addon-owntone-latest" \
    org.opencontainers.image.licenses="MIT" \
    org.opencontainers.image.version="${BUILD_VERSION}"

# Install only the runtime libraries required by the focused source build.
RUN apk add --no-cache \
        libgcrypt \
        libplist \
        libsodium \
        libuuid \
        libconfig \
        jq \
        popt \
        python3 \
        nginx

COPY --from=shairport-build /tmp/shairport-install/usr/bin/shairport-sync \
    /usr/bin/shairport-sync
COPY --from=shairport-build /tmp/nqptp/nqptp /usr/bin/nqptp
RUN shairport-sync -V | grep -Eq '^5\.9-AirPlay2-smi11-' \
    && nqptp -V | grep -F 'smi11'
COPY --chmod=755 nqptp.init /etc/init.d/nqptp
RUN ln -sf /etc/init.d/nqptp /etc/runlevels/default/nqptp

COPY --chmod=755 render-config.sh /usr/local/bin/render-owntone-config
COPY render-owntone.jq render-shairport.jq /usr/local/lib/owntone-addon/

# Config renderer: generates /etc/owntone/owntone.conf from add-on options
# before the owntone service starts. Registered as an OpenRC service with
# owntone depending on it.
COPY --chmod=755 owntone-config.init /etc/init.d/owntone-config
RUN mkdir -p /etc/runlevels/default \
    && ln -sf /etc/init.d/owntone-config /etc/runlevels/default/owntone-config

# Patch owntone's own init to depend on owntone-config (instead of
# avahi-dnsconfd, which rewrites resolv.conf — not wanted in an HA addon).
RUN sed -i 's/^depend() {$/depend() {\n    need owntone-config avahi-daemon/' \
        /etc/init.d/owntone \
    && sed -i '/need avahi-dnsconfd/d' /etc/init.d/owntone

# shairport-sync service: AirPlay receiver that pipes PCM into OwnTone.
COPY --chmod=755 shairport-healthcheck.py /usr/local/bin/shairport-healthcheck
COPY --chmod=755 shairport-sync.init /etc/init.d/shairport-sync
RUN ln -sf /etc/init.d/shairport-sync /etc/runlevels/default/shairport-sync

# Ensure dbus + avahi-daemon are in the default runlevel (owntone needs avahi
# for AirPlay discovery; the base image only has owntone+syslog there).
RUN ln -sf /etc/init.d/dbus /etc/runlevels/default/dbus \
    && ln -sf /etc/init.d/avahi-daemon /etc/runlevels/default/avahi-daemon

# A single authenticated ingress listener carries both HTTP and notify sockets.
COPY ingress.conf /etc/owntone-ingress.conf
COPY ingress-websocket.js /usr/local/share/owntone-addon/ingress-websocket.js
COPY --chmod=755 owntone-ingress.init /etc/init.d/owntone-ingress
RUN ln -sf /etc/init.d/owntone-ingress /etc/runlevels/default/owntone-ingress
