# Blender 5.2.3 as a Python module, for a cloud container that cannot reach download.blender.org. Built by cloud.sh.
FROM python:3.13-slim-bookworm AS py
COPY *.whl /tmp/
RUN pip install --no-cache-dir --no-index --find-links /tmp numpy bpy

FROM ubuntu:24.04
RUN apt-get update && apt-get install -y --no-install-recommends libx11-6 libxi6 libxxf86vm1 libxfixes3 libxrender1 libxkbcommon0 libsm6 libice6 libxext6 libgl1 libegl1 libgomp1 libffi8 zlib1g libssl3t64 libsqlite3-0 libbz2-1.0 liblzma5 libexpat1 \
	&& rm -rf /var/lib/apt/lists/*
COPY --from=py /usr/local /usr/local
RUN ldconfig
WORKDIR /work
