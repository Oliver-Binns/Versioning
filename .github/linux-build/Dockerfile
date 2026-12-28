# Builds fully static Linux binaries (x86_64 and aarch64) using the
# Swift Static Linux SDK. The Swift version is set by the FROM tag below,
# which Dependabot keeps up to date; the matching SDK is downloaded and
# verified against swift.org's PGP signature at build time.
#
# Usage (from the repository root):
#   docker build -f .github/linux-build/Dockerfile --output type=local,dest=out .

FROM swift:6.4.3 AS build

# The SDK bundle's own version, part of its file name. It has changed between
# Swift releases before; if a Swift bump fails to download the SDK, check
# https://www.swift.org/install/linux/ for the new file name.
ARG STATIC_SDK_SUFFIX=0.1.0

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl gnupg \
 && rm -rf /var/lib/apt/lists/*

# SWIFT_SIGNING_KEY is set by the official swift image to the key that signs
# that release, so it moves with the FROM tag when Dependabot bumps it.
RUN set -eu; \
    TOOLCHAIN_VERSION="$(swift --version 2>&1 | sed -nE 's/.*Swift version ([0-9]+\.[0-9]+(\.[0-9]+)?).*/\1/p' | head -n1)"; \
    test -n "$TOOLCHAIN_VERSION"; \
    test -n "$SWIFT_SIGNING_KEY"; \
    BUNDLE="swift-${TOOLCHAIN_VERSION}-RELEASE_static-linux-${STATIC_SDK_SUFFIX}.artifactbundle.tar.gz"; \
    URL="https://download.swift.org/swift-${TOOLCHAIN_VERSION}-release/static-sdk/swift-${TOOLCHAIN_VERSION}-RELEASE/${BUNDLE}"; \
    cd /tmp; \
    curl -fsSLO "$URL"; \
    curl -fsSLO "$URL.sig"; \
    export GNUPGHOME="$(mktemp -d)"; \
    gpg --batch --quiet --keyserver keyserver.ubuntu.com --recv-keys "$SWIFT_SIGNING_KEY"; \
    gpg --batch --verify "$BUNDLE.sig" "$BUNDLE"; \
    swift sdk install "/tmp/$BUNDLE"; \
    rm -rf "$GNUPGHOME" "/tmp/$BUNDLE" "/tmp/$BUNDLE.sig"

WORKDIR /src
COPY . .

# `-Xlinker -s` strips symbols and debug info, which otherwise make up much of
# the size of these static binaries. Every Linux run of the action downloads one.
RUN set -eu; \
    mkdir -p /out; \
    for ARCH in x86_64 aarch64; do \
      swift build -c release --swift-sdk "${ARCH}-swift-linux-musl" -Xlinker -s; \
      BIN_PATH="$(swift build -c release --swift-sdk "${ARCH}-swift-linux-musl" -Xlinker -s --show-bin-path)"; \
      cp "${BIN_PATH}/Run" "/out/Run-linux-${ARCH}"; \
    done

FROM scratch
COPY --from=build /out/ /
