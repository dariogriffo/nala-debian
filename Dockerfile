ARG BASE_IMAGE=debian:trixie
FROM ${BASE_IMAGE}
ARG DSC

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential \
        debhelper \
        devscripts \
        equivs \
        dpkg-dev \
        ca-certificates \
        curl \
    && rm -rf /var/lib/apt/lists/*

# Rust stable from rustup, not the suite's rustc: upstream needs edition
# 2024 (Rust >= 1.85) and its Cargo.lock, which no suite's toolchain meets
# everywhere. debian/rules finds it under /opt/rust.
ENV RUSTUP_HOME=/opt/rust/rustup CARGO_HOME=/opt/rust/cargo
RUN curl -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path \
        --profile minimal --default-toolchain stable \
    && /opt/rust/cargo/bin/rustc --version

WORKDIR /build
COPY nala_* /build/
RUN dpkg-source -x "${DSC}" src

WORKDIR /build/src
RUN apt-get update \
    && mk-build-deps --install --remove --tool 'apt-get -y --no-install-recommends' debian/control \
    && rm -rf /var/lib/apt/lists/*

RUN dpkg-buildpackage -b -us -uc

RUN mkdir -p /out && cp /build/*.deb /out/
