# syntax=docker/dockerfile:1
# The art workshop: Blender 5.2 and Godot 4.7.2 in one Linux box, headless, with a virtual display (Xvfb and Mesa's
# software renderer) for the scripts that take pictures, and Python with Pillow for the pixel-art scripts. No GPU is
# needed or used.
#
#   docker build -t unbroken/blendini tools/blendini
#   docker run --rm -v <repo>:/work unbroken/blendini versions
#
# tools/blendini/blendini.sh (or .ps1) does both for you. The repo is mounted at /work and every subcommand runs there.

FROM ubuntu:24.04

ARG BLENDER_VERSION=5.2.3
ARG BLENDER_SHA256=78486c018b4443efe5e75ab54c290ed8c15abafd249b862c2c9ce2530a918eec
ARG GODOT_VERSION=4.7.2
ARG GODOT_SHA512=9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65

ENV DEBIAN_FRONTEND=noninteractive

# The libraries Blender's and Godot's Linux builds need, Mesa for drawing without a GPU, Xvfb for a virtual screen,
# git-lfs because every model and sprite in the repo is an LFS file, and Pillow for the pixel-art scripts.
RUN apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates curl xz-utils unzip bash less nano \
        git git-lfs python3 python3-pil python3-numpy \
        xvfb xauth \
        mesa-vulkan-drivers libgl1-mesa-dri libegl1 libgl1 libglu1-mesa libvulkan1 \
        libx11-6 libxi6 libxxf86vm1 libxfixes3 libxrender1 libxkbcommon0 libxkbcommon-x11-0 \
        libsm6 libice6 libxext6 libxcursor1 libxinerama1 libxrandr2 \
        libgomp1 libfontconfig1 fonts-dejavu-core libasound2t64 libpulse0 libdbus-1-3 libudev1 \
    && rm -rf /var/lib/apt/lists/* \
    && git lfs install --system

# Blender, the exact build the asset scripts are written for. The checksum is from
# download.blender.org/release/Blender5.2/blender-5.2.3.sha256.
RUN curl -fsSL -o /tmp/blender.tar.xz "https://download.blender.org/release/Blender${BLENDER_VERSION%.*}/blender-${BLENDER_VERSION}-linux-x64.tar.xz" \
    && echo "${BLENDER_SHA256}  /tmp/blender.tar.xz" | sha256sum -c - \
    && mkdir -p /opt/blender \
    && tar -xJf /tmp/blender.tar.xz -C /opt/blender --strip-components=1 \
    && rm /tmp/blender.tar.xz \
    && ln -s /opt/blender/blender /usr/local/bin/blender

# Godot, the same version as the game. The checksum is from the release's SHA512-SUMS.txt. The game's swarm
# GDExtension is built for Windows only, so Godot in here loads models and sprites, never the slice.
RUN curl -fsSL -o /tmp/godot.zip "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_linux.x86_64.zip" \
    && echo "${GODOT_SHA512}  /tmp/godot.zip" | sha512sum -c - \
    && mkdir -p /opt/godot \
    && unzip -q /tmp/godot.zip -d /opt/godot \
    && mv "/opt/godot/Godot_v${GODOT_VERSION}-stable_linux.x86_64" /opt/godot/godot \
    && chmod +x /opt/godot/godot \
    && rm /tmp/godot.zip \
    && ln -s /opt/godot/godot /usr/local/bin/godot

# A plain user, so nothing in the mounted repo is ever written as root. Ubuntu's image ships a user at uid 1000 already;
# blendini takes its place.
RUN userdel -r ubuntu 2>/dev/null || true \
    && useradd -m -u 1000 -s /bin/bash blendini \
    && mkdir -p /work && chown blendini:blendini /work

COPY --chmod=755 entry.sh /usr/local/bin/blendini-entry

USER blendini
ENV HOME=/home/blendini \
    BLENDER_VERSION=${BLENDER_VERSION} \
    GODOT_VERSION=${GODOT_VERSION}
WORKDIR /work
ENTRYPOINT ["blendini-entry"]
CMD ["help"]
