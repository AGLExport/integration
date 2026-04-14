# SPDX-License-Identifier: Apache-2.0
#
# Copyright 2026 JASPAR
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# syntax=docker/dockerfile:1.7
FROM ubuntu:24.04

# Tool/Dpeendency versions
ARG RUST_TOOLCHAIN_VERSION=1.88.0
ARG FLUTTER_VERSION=3.24.2
ARG PROTOBUF_VERSION=v21.9
ARG DLT_VERSION=v3.0.0
ARG S6_OVERLAY_VERSION=v3.1.5.0

# Install dependencies
RUN --mount=type=cache,id=apt-cache,target=/var/cache/apt \
    --mount=type=cache,id=apt-lib,target=/var/lib/apt \
    apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    git \
    bash \
    python3 \
    locales \
    sudo \
    curl \
    file \
    xz-utils \
    libgtest-dev \
    autoconf \
    automake \
    libtool \
    pkg-config \
    cmake \
    protobuf-compiler-grpc \
    libgrpc-dev \
    libgrpc++-dev \
    libgrpc++1.51 \
    python3-pip \
    python3-venv \
    python3-dev \
    googletest \
    unzip \
    wget \
    less \
    vim \
    htop \
    tree \
    doxygen \
    gdb \
    gdbserver \
    clang \
    clang-tidy \
    execline \
    ccache \
    bash \
    curl \
    git \
    unzip \
    xz-utils \
    zip \
    ca-certificates \
    clang \
    cmake \
    ninja-build \
    pkg-config \
    libgtk-3-dev libgtk-3-0 libcanberra-gtk3-module \
    liblzma-dev \
    libglu1-mesa libegl1 libgl1-mesa-dev libgl1 \
    at-spi2-core \
    x11-apps mesa-utils wayland-utils \
    libgdk-pixbuf2.0-dev libpango1.0-dev \
    ruby \
    nlohmann-json3-dev libasio-dev libtclap-dev librttr-dev \
    s6 iptables \
    pipx \
    && rm -rf /var/lib/apt/lists/*

RUN locale-gen en_US.UTF-8
ENV LANG=en_US.UTF-8 \
    LANGUAGE=en_US.UTF-8 \
    LC_ALL=en_US.UTF-8

# Setup OSS toolings
RUN gem install cucumber -v 7.1.0

RUN curl https://sh.rustup.rs -sSf \
    | sh -s -- -y --default-toolchain ${RUST_TOOLCHAIN_VERSION} --no-modify-path
ENV PATH="/root/.cargo/bin:${PATH}"

RUN curl -fsSL "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" \
    | tar -xJ -C /opt && \
    /opt/flutter/bin/flutter --version && \
    /opt/flutter/bin/flutter precache --linux && \
    chown -R ubuntu:ubuntu /opt/flutter && \
    git config --global --add safe.directory /opt/flutter
ENV PATH="/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:${PATH}"

# Build OSS dependencies
WORKDIR /opt
RUN --mount=type=bind,source=scripts,target=/run/build-scripts \
    --mount=type=cache,id=ccache,target=/root/.ccache \
    --mount=type=cache,id=build-cache-protobuf,target=/build_protobuf \
    PROTOBUF_VERSION=${PROTOBUF_VERSION} \
    bash /run/build-scripts/build_protobuf.sh

RUN --mount=type=bind,source=scripts,target=/run/build-scripts \
    --mount=type=cache,id=ccache,target=/root/.ccache \
    --mount=type=cache,id=build-cache-dlt,target=/build_dlt-daemon \
    DLT_VERSION=${DLT_VERSION} \
    bash /run/build-scripts/build_dlt-daemon.sh
COPY dlt.conf /etc/dlt.conf

# Install S6 Overlay
RUN curl -fsSL "https://github.com/just-containers/s6-overlay/releases/download/${S6_OVERLAY_VERSION}/s6-overlay-noarch.tar.xz"  -o /tmp/s6-noarch.tar.xz && \
    curl -fsSL "https://github.com/just-containers/s6-overlay/releases/download/${S6_OVERLAY_VERSION}/s6-overlay-x86_64.tar.xz" -o /tmp/s6-x86_64.tar.xz && \
    echo "fd80c231e8ae1a0667b7ae2078b9ad0e1269c4d117bf447a4506815a700dbff3  /tmp/s6-noarch.tar.xz" | sha256sum -c && \
    echo "65d0d0f353d2ff9d0af202b268b4bf53a9948a5007650854855c729289085739  /tmp/s6-x86_64.tar.xz" | sha256sum -c && \
    tar -C / -xf /tmp/s6-noarch.tar.xz && \
    tar -C / -xf /tmp/s6-x86_64.tar.xz && \
    rm /tmp/s6-noarch.tar.xz /tmp/s6-x86_64.tar.xz

COPY ./services         /etc/s6-overlay/s6-rc.d/
COPY ./contents.d       /etc/s6-overlay/s6-rc.d/user/contents.d/

# Image version
# To trigger below build steps, VERSION is set here.
ARG VERSION
ENV VERSION=${VERSION:-latest}
LABEL org.opencontainers.image.version=${VERSION:-latest}
RUN echo "VERSIN=${VERSION:-latest}" > /etc/devcontainer-release

# Build Yoriito Artifacts
ARG REPO_HOST=github.com
ARG REPO_ORG=yoriito
ARG REPO_SUFFIX=
ENV REPO_HOST=${REPO_HOST} \
    REPO_ORG=${REPO_ORG} \
    REPO_SUFFIX=${REPO_SUFFIX}
WORKDIR /opt
RUN --mount=type=bind,source=scripts,target=/run/build-scripts \
    --mount=type=secret,id=github_pat,required=false \
    bash /run/build-scripts/build_vss.sh

RUN --mount=type=bind,source=scripts,target=/run/build-scripts \
    --mount=type=secret,id=github_pat,required=false \
    --mount=type=cache,id=ccache,target=/root/.ccache \
    --mount=type=cache,id=build-cache-vehicle-api,target=/build_vehicle-api \
    bash /run/build-scripts/build_vehicle-api.sh --lib

RUN --mount=type=bind,source=scripts,target=/run/build-scripts \
    --mount=type=secret,id=github_pat,required=false \
    --mount=type=cache,id=ccache,target=/root/.ccache \
    --mount=type=cache,id=build-cache-kura-client,target=/build_kura \
    --mount=type=cache,id=cargo-registry,target=/root/.cargo/registry \
    --mount=type=cache,id=cargo-git,target=/root/.cargo/git \
    bash /run/build-scripts/build_kura.sh

# This build step is too heavy, so if enabling ccache and build cache mounts,
# the memory usage will be too high, so the machine will be crashed.
# So, we disable ccache and build cache mounts for this step.
RUN --mount=type=bind,source=scripts,target=/run/build-scripts \
    --mount=type=secret,id=github_pat,required=false \
    bash /run/build-scripts/build_vehicle-api.sh --test

RUN --mount=type=bind,source=scripts,target=/run/build-scripts \
    --mount=type=secret,id=github_pat,required=false \
    --mount=type=cache,id=ccache,target=/root/.ccache \
    --mount=type=cache,id=build-cache-tutorial,target=/build_tutorial \
    bash /run/build-scripts/build_tutorial.sh

WORKDIR /work
CMD ["/bin/bash"]
ENTRYPOINT ["/init"]
