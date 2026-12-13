# Servidores de lenguaje (LSP) que usa omp: pyright, typescript-language-server y jdtls.
# Base Python 3.15 (uv); Node.js 26 LTS y Temurin 25 se copian de sus imágenes oficiales.
FROM python:3.15.2-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    JAVA_HOME=/opt/java/openjdk \
    PATH=/opt/java/openjdk/bin:$PATH

# Árbol de Node.js 26 LTS (node, npm, npx, corepack); conserva los enlaces simbólicos de npm.
COPY --from=node:26-bookworm-slim /usr/local/ /usr/local/
COPY --from=eclipse-temurin:25-jdk /opt/java/openjdk /opt/java/openjdk
COPY --from=ghcr.io/astral-sh/uv:0.13.13 /uv /usr/local/bin/uv

# Versiones fijas: pyright 1.1.414 (npm), typescript-language-server 6.1.0 y typescript 6.0.3 (npm;
# TypeScript 7 no trae tsserver.js),
# jdtls 1.65.0 snapshot 202612102129 (download.eclipse.org).
RUN apt-get update \
 && apt-get install -y --no-install-recommends curl ca-certificates libatomic1 \
 && rm -rf /var/lib/apt/lists/*

RUN npm install -g pyright@1.1.414 typescript-language-server@6.1.0 typescript@6.0.3 \
 && npm cache clean --force \
 && curl -fsSL https://download.eclipse.org/jdtls/snapshots/jdt-language-server-1.65.0-202612102129.tar.gz -o /tmp/jdtls.tar.gz \
 && mkdir -p /opt/jdtls && tar -xzf /tmp/jdtls.tar.gz -C /opt/jdtls && rm /tmp/jdtls.tar.gz

WORKDIR /app
