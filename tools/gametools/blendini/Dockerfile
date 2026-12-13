# syntax=docker/dockerfile:1
# Blendini's workshop: Blender 5.2 and Godot 4.7.2 in one headless Linux box, with a virtual display (Xvfb and Mesa's
# software renderer) for scripts that take pictures, and Python with Pillow and numpy for 2D art scripts. No GPU is
# needed or used.
#
#   docker build -t gametools/blendini <this folder>
#   docker run --rm -v <repo>:/work gametools/blendini versions
#
# blendini.sh (or .ps1) beside this file does both. The game repo is mounted at /work and every subcommand runs there.
# One image serves every repo: what differs per game is read from the repo's gametools.toml at run time.

FROM ubuntu:24.04

ARG BLENDER_VERSION=5.2.3
ARG BLENDER_SHA256=78486c018b4443efe5e75ab54c290ed8c15abafd249b862c2c9ce2530a918eec
ARG GODOT_VERSION=4.7.2
ARG GODOT_SHA512=9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65

ENV DEBIAN_FRONTEND=noninteractive

# Libraries for Blender's and Godot's Linux builds, Mesa for drawing without a GPU, Xvfb for a virtual screen,
# git-lfs for repos that still keep art in LFS, and Pillow and numpy for sprite and picture-sheet scripts.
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

# Blender. Checksum from download.blender.org/release/Blender5.2/blender-5.2.3.sha256.
RUN curl -fsSL -o /tmp/blender.tar.xz "https://download.blender.org/release/Blender${BLENDER_VERSION%.*}/blender-${BLENDER_VERSION}-linux-x64.tar.xz" \
    && echo "${BLENDER_SHA256}  /tmp/blender.tar.xz" | sha256sum -c - \
    && mkdir -p /opt/blender \
    && tar -xJf /tmp/blender.tar.xz -C /opt/blender --strip-components=1 \
    && rm /tmp/blender.tar.xz \
    && ln -s /opt/blender/blender /usr/local/bin/blender

# Godot. Checksum from the release's SHA512-SUMS.txt.
RUN curl -fsSL -o /tmp/godot.zip "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_linux.x86_64.zip" \
    && echo "${GODOT_SHA512}  /tmp/godot.zip" | sha512sum -c - \
    && mkdir -p /opt/godot \
    && unzip -q /tmp/godot.zip -d /opt/godot \
    && mv "/opt/godot/Godot_v${GODOT_VERSION}-stable_linux.x86_64" /opt/godot/godot \
    && chmod +x /opt/godot/godot \
    && rm /tmp/godot.zip \
    && ln -s /opt/godot/godot /usr/local/bin/godot

# A plain user, so nothing in the mounted repo is written as root. Ubuntu's image ships a uid-1000 user; replace it.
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
