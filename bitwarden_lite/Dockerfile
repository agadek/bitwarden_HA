FROM ghcr.io/bitwarden/lite:2026.11.3

ARG BUILD_VERSION=dev
ARG BUILD_ARCH=

COPY run.sh /run.sh
RUN chmod 755 /run.sh

ENTRYPOINT ["/run.sh"]

LABEL \
  io.hass.version="${BUILD_VERSION}" \
  io.hass.type="app" \
  io.hass.arch="${BUILD_ARCH}"
