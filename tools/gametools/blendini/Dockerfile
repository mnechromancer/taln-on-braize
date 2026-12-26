# syntax=docker/dockerfile:1
# Blendini's workshop: Blender 5.2 and Godot in one headless Linux box, with a virtual display (Xvfb and Mesa's
# software renderer) for scripts that take pictures, and Python with Pillow and numpy for 2D art scripts. No GPU is
# needed or used.
#
#   docker build -t gametools/blendini <this folder>
#   docker run --rm -v <repo>:/work gametools/blendini versions
#
# blendini.sh (or .ps1) beside this file does both. The game repo is mounted at /work and every subcommand runs there.
# One Dockerfile serves every repo. The repo's gametools.toml says which Godot ([godot] version, one of the lines in
# godot-versions.txt) and whether the image also has export templates; the Blender layers are shared between images.

FROM ubuntu:24.04

ARG BLENDER_VERSION=5.2.3
ARG BLENDER_SHA256=78486c018b4443efe5e75ab54c290ed8c15abafd249b862c2c9ce2530a918eec
# Where Blender is downloaded from. download.blender.org sometimes answers 403 to scripts; any official mirror works,
# because the checksum above is checked either way:  --build-arg BLENDER_BASE=https://ftp.nluug.nl/pub/graphics/blender/release
ARG BLENDER_BASE=https://download.blender.org/release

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
RUN curl -fsSL -o /tmp/blender.tar.xz "${BLENDER_BASE}/Blender${BLENDER_VERSION%.*}/blender-${BLENDER_VERSION}-linux-x64.tar.xz" \
    && echo "${BLENDER_SHA256}  /tmp/blender.tar.xz" | sha256sum -c - \
    && mkdir -p /opt/blender \
    && tar -xJf /tmp/blender.tar.xz -C /opt/blender --strip-components=1 \
    && rm /tmp/blender.tar.xz \
    && ln -s /opt/blender/blender /usr/local/bin/blender

# Godot, the version the repo pins. These two are declared here so that another Godot leaves the Blender layers alone.
ARG GODOT_VERSION=4.8
ARG GODOT_TEMPLATES=
COPY godot-versions.txt /opt/godot-versions.txt
RUN GODOT_SHA512="$(awk -v v="$GODOT_VERSION" '$1 == v { print $2 }' /opt/godot-versions.txt)" \
    && { [ -n "$GODOT_SHA512" ] || { echo "Godot ${GODOT_VERSION} is not in blendini/godot-versions.txt" >&2; exit 1; }; } \
    && curl -fsSL -o /tmp/godot.zip "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_linux.x86_64.zip" \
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

# Export templates for the blendini user, when the repo asks for them. The archive is 1.2 GB; only the named kind is kept
# ("web" keeps web_*.zip).
RUN if [ -n "$GODOT_TEMPLATES" ]; then \
        curl -fsSL -o /tmp/templates.tpz "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_export_templates.tpz" \
        && echo "$(awk -v v="$GODOT_VERSION" '$1 == v { print $3 }' /opt/godot-versions.txt)  /tmp/templates.tpz" | sha512sum -c - \
        && TEMPLATES="/home/blendini/.local/share/godot/export_templates/${GODOT_VERSION}.stable" \
        && mkdir -p "$TEMPLATES" \
        && unzip -q -j /tmp/templates.tpz "templates/${GODOT_TEMPLATES}_*" templates/version.txt -d "$TEMPLATES" \
        && rm /tmp/templates.tpz \
        && chown -R blendini:blendini /home/blendini/.local; \
    fi

COPY --chmod=755 entry.sh /usr/local/bin/blendini-entry

USER blendini
ENV HOME=/home/blendini \
    BLENDER_VERSION=${BLENDER_VERSION} \
    GODOT_VERSION=${GODOT_VERSION}
WORKDIR /work
ENTRYPOINT ["blendini-entry"]
CMD ["help"]
