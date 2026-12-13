#!/bin/bash
# Instala en local, sin sudo, los runtimes y los servidores LSP que usa omp, solo si faltan.
#   Node.js 26 LTS (nvm 0.42.0) · pyright 1.1.414 · typescript-language-server 6.1.0 + typescript 6.0.3
#   Temurin 25 (SDKMAN, 25.0.5.1+2-tem) · uv + Python 3.15 · jdtls (snapshot 1.65.0-202612102129)
# Los instaladores se descargan a un directorio temporal y se ejecutan desde ahí; no se usa «curl | bash».
# Uso: ./instalar_local.sh            instala lo que falte
#      ./instalar_local.sh --comprobar  solo muestra el estado (no cambia nada)
set -o pipefail  # sin -u: nvm y sdkman usan variables sin definir al cargarse

NVM_VERSION=v0.42.0
PYRIGHT=1.1.414
TSLS=6.1.0
TS=6.0.3
JAVA_ID=25.0.5.1+2-tem
JDTLS_URL=https://download.eclipse.org/jdtls/snapshots/jdt-language-server-1.65.0-202612102129.tar.gz
JDTLS_DIR=$HOME/.local/share/jdtls
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
COMPROBAR=0
[ "${1:-}" = "--comprobar" ] && COMPROBAR=1
export NVM_DIR="$HOME/.nvm"
export SDKMAN_DIR="$HOME/.sdkman"
export PATH="$HOME/.local/bin:$PATH"

# Carga nvm, SDKMAN y uv si ya están instalados (para ver sus herramientas en esta sesión)
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh" >/dev/null
[ -s "$SDKMAN_DIR/bin/sdkman-init.sh" ] && . "$SDKMAN_DIR/bin/sdkman-init.sh" >/dev/null 2>&1

ok()    { echo "[ok]     $*"; }
falta() { echo "[falta]  $*"; }
paso()  { echo; echo "==> $*"; }
version_mayor() { "$@" 2>/dev/null | head -n1 | sed -E 's/^[^0-9]*//' | cut -d. -f1; }
mayor_ok() { local v=$1 min=$2; [ -n "$v" ] && [ "$v" -ge "$min" ] 2>/dev/null; }
supera() { [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -n1)" = "$2" ]; }

# ---------- Node.js 26 LTS con nvm ----------
node_actual() { command -v node >/dev/null && node --version | sed 's/^v//'; }
instalar_node() {
  paso "nvm $NVM_VERSION y Node.js LTS"
  curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/$NVM_VERSION/install.sh" -o "$TMP/nvm-install.sh" || return 1
  bash "$TMP/nvm-install.sh" || return 1
  . "$NVM_DIR/nvm.sh"
  nvm install --lts && nvm alias default 'lts/*' >/dev/null
}

# ---------- Temurin 25 con SDKMAN ----------
java_actual() { command -v java >/dev/null && java -version 2>&1 | head -n1 | sed -E 's/.*version "([0-9]+).*/\1/'; }
instalar_java() {
  paso "SDKMAN y Temurin $JAVA_ID"
  curl -fsSL "https://get.sdkman.io" -o "$TMP/sdkman-install.sh" || return 1
  bash "$TMP/sdkman-install.sh" || return 1
  . "$SDKMAN_DIR/bin/sdkman-init.sh"
  sdk install java "$JAVA_ID" && sdk default java "$JAVA_ID" >/dev/null
}

# ---------- uv y Python 3.15 ----------
instalar_uv() {
  paso "uv y Python 3.15"
  curl -LsSf https://astral.sh/uv/install.sh -o "$TMP/uv-install.sh" || return 1
  sh "$TMP/uv-install.sh" || return 1
  export PATH="$HOME/.local/bin:$PATH"
  uv python install 3.15
}

# ---------- npm: pyright y TypeScript ----------
instalar_npm() {
  paso "pyright $PYRIGHT y TypeScript $TS con su servidor $TSLS"
  npm install -g "pyright@$PYRIGHT" "typescript@$TS" "typescript-language-server@$TSLS"
}

# ---------- jdtls (snapshot) ----------
instalar_jdtls() {
  paso "jdtls (snapshot 1.65.0-202612102129)"
  mkdir -p "$JDTLS_DIR" "$HOME/.local/bin"
  curl -fsSL "$JDTLS_URL" -o "$TMP/jdtls.tar.gz" || return 1
  rm -rf "$JDTLS_DIR/app" && mkdir -p "$JDTLS_DIR/app"
  tar -xzf "$TMP/jdtls.tar.gz" -C "$JDTLS_DIR/app" || return 1
  cat > "$HOME/.local/bin/jdtls" <<WRAP
#!/bin/sh
# Servidor Java para omp (jdtls) sobre Temurin 25. Datos y caché en \$HOME/.cache/jdtls.
mkdir -p "\$HOME/.cache/jdtls/osgi"
exec java -Declipse.application=org.eclipse.jdt.ls.core.id1 \\
  -Dosgi.bundles.defaultStartLevel=4 \\
  -Declipse.product=org.eclipse.jdt.ls.core.product \\
  -Dosgi.configuration.area="\$HOME/.cache/jdtls/osgi" \\
  -Xmx1G --add-modules=ALL-SYSTEM \\
  --add-opens java.base/java.util=ALL-UNNAMED \\
  --add-opens java.base/java.lang=ALL-UNNAMED \\
  -jar $JDTLS_DIR/app/plugins/org.eclipse.equinox.launcher_*.jar \\
  -configuration $JDTLS_DIR/app/config_linux \\
  -data "\${JDTLS_DATA:-\$HOME/.cache/jdtls/data}" "\$@"
WRAP
  chmod +x "$HOME/.local/bin/jdtls"
}

# ---------- estado ----------
estado() {
  local n_ok=0 n_falta=0
  if command -v node >/dev/null && supera "$(node_actual)" "22.22.2"; then ok "node $(node --version) (>= 22.22.2, para typescript-language-server)"; n_ok=$((n_ok+1)); else falta "node 22.22.2 o superior"; n_falta=$((n_falta+1)); fi
  if command -v pyright-langserver >/dev/null; then ok "pyright $(pyright --version 2>/dev/null | tail -n1)"; n_ok=$((n_ok+1)); else falta "pyright $PYRIGHT"; n_falta=$((n_falta+1)); fi
  if command -v typescript-language-server >/dev/null; then ok "typescript-language-server $(typescript-language-server --version 2>/dev/null)"; n_ok=$((n_ok+1)); else falta "typescript-language-server $TSLS"; n_falta=$((n_falta+1)); fi
  if command -v tsc >/dev/null && [ -f "$(npm root -g 2>/dev/null)/typescript/lib/tsserver.js" ] && [ "$(tsc --version 2>/dev/null | awk '{print $2}')" = "$TS" ]; then ok "typescript $TS"; n_ok=$((n_ok+1)); else falta "typescript $TS (con tsserver.js)"; n_falta=$((n_falta+1)); fi
  if mayor_ok "$(java_actual)" 25; then ok "java $(java -version 2>&1 | head -n1 | cut -d'"' -f2) (>= 25, para jdtls)"; n_ok=$((n_ok+1)); else falta "Java 25 (Temurin)"; n_falta=$((n_falta+1)); fi
  if command -v jdtls >/dev/null; then ok "jdtls en $(command -v jdtls)"; n_ok=$((n_ok+1)); else falta "jdtls (snapshot 1.65.0)"; n_falta=$((n_falta+1)); fi
  if command -v uv >/dev/null && uv python find 3.15 >/dev/null 2>&1; then ok "uv $(uv --version | awk '{print $2}') y Python 3.15 gestionado"; n_ok=$((n_ok+1)); else falta "uv y Python 3.15"; n_falta=$((n_falta+1)); fi
  echo; echo "Resumen: $n_ok en orden, $n_falta por instalar"
  return $n_falta
}

# Prerrequisitos del sistema: sin ellos SDKMAN y los instaladores fallan a mitad
for c in curl unzip zip tar; do
  command -v "$c" >/dev/null || { echo "Falta '$c'. Instálalo con: sudo apt install curl unzip zip tar libatomic1" >&2; [ "$COMPROBAR" -eq 1 ] || exit 1; }
done
# El Node.js de nvm (binario oficial) necesita libatomic.so.1; en Debian y Ubuntu viene en el paquete libatomic1
if ! ldconfig -p 2>/dev/null | grep -q "libatomic.so.1"; then
  echo "Falta libatomic1 (Node.js lo necesita). Instálalo con: sudo apt install libatomic1" >&2
  [ "$COMPROBAR" -eq 1 ] || exit 1
fi

if [ "$COMPROBAR" -eq 1 ]; then
  estado; exit $?
fi

estado >/dev/null
[ -n "$(node_actual)" ] && supera "$(node_actual)" "22.22.2" || instalar_node || { echo "Fallo instalando Node.js"; exit 1; }
[ "$(java_actual)" -ge 25 ] 2>/dev/null || instalar_java || { echo "Fallo instalando Java"; exit 1; }
command -v uv >/dev/null || instalar_uv || { echo "Fallo instalando uv"; exit 1; }
{ command -v pyright-langserver >/dev/null && command -v typescript-language-server >/dev/null && [ "$(tsc --version 2>/dev/null | awk '{print $2}')" = "$TS" ]; } || instalar_npm || { echo "Fallo instalando los paquetes npm"; exit 1; }
command -v jdtls >/dev/null || instalar_jdtls || { echo "Fallo instalando jdtls"; exit 1; }

echo
estado
