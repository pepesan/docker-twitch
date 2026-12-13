# Servidores de lenguaje (LSP) que usa omp (pyright, typescript-language-server, jdtls) y el propio omp 19.6.0,
# en la misma imagen. Base Python 3.15 (uv); Node.js 26 LTS, Temurin 25 y Bun 1.4.5 se copian de sus imágenes oficiales.
FROM python:3.15.2-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    JAVA_HOME=/opt/java/openjdk \
    BUN_INSTALL=/opt/bun \
    PATH=/opt/bun/bin:/opt/java/openjdk/bin:$PATH

# Árbol de Node.js 26 LTS (node, npm, npx, corepack); conserva los enlaces simbólicos de npm.
COPY --from=node:26-bookworm-slim /usr/local/ /usr/local/
COPY --from=eclipse-temurin:25-jdk /opt/java/openjdk /opt/java/openjdk
COPY --from=ghcr.io/astral-sh/uv:0.13.13 /uv /usr/local/bin/uv
# omp 19.6.0 es un paquete de npm que necesita Bun (>= 1.4.4) como runtime.
COPY --from=oven/bun:1.4.5 /usr/local/bin/bun /usr/local/bin/bun

RUN apt-get update \
 && apt-get install -y --no-install-recommends curl ca-certificates libatomic1 git ripgrep \
 && rm -rf /var/lib/apt/lists/*

# Versiones fijas: pyright 1.1.414 (npm), typescript-language-server 6.1.0 y typescript 6.0.3 (npm;
# TypeScript 7 no trae tsserver.js), jdtls 1.65.0 snapshot 202612102129 (download.eclipse.org),
# omp 19.6.0 (npm, @oh-my-pi/pi-coding-agent).
RUN npm install -g pyright@1.1.414 typescript-language-server@6.1.0 typescript@6.0.3 \
 && npm cache clean --force \
 && curl -fsSL https://download.eclipse.org/jdtls/snapshots/jdt-language-server-1.65.0-202612102129.tar.gz -o /tmp/jdtls.tar.gz \
 && mkdir -p /opt/jdtls && tar -xzf /tmp/jdtls.tar.gz -C /opt/jdtls && rm /tmp/jdtls.tar.gz \
 && chmod -R a+rX /opt/jdtls \
 && bun install -g @oh-my-pi/pi-coding-agent@19.6.0 \
 && bun pm cache rm >/dev/null 2>&1 || true

# Wrapper que omp busca en el PATH como «jdtls».
COPY bin/jdtls /usr/local/bin/jdtls

# Usuario sin privilegios para el laboratorio: omp escribe sus sesiones en su HOME y en el workspace.
RUN useradd -m -u 1000 lab \
 && mkdir -p /home/lab/omp-agent && chown -R lab:lab /home/lab \
 # jdtls escribe su log y su caché OSGi en el directorio de configuración
 && chown -R lab:lab /opt/jdtls/config_linux
USER lab
ENV HOME=/home/lab
WORKDIR /app
