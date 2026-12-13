#!/usr/bin/env python3
"""Prueba los servidores LSP de omp sobre los proyectos de ejemplo, sin omp.

Habla JSON-RPC por stdio con cada servidor: initialize, didOpen, publishDiagnostics,
definition, references y hover. Uso: python lsp_probe.py [python|ts|java|todos]
Sale con código 1 si alguna comprobación falla.
"""
import glob
import json
import os
import pathlib
import select
import shutil
import subprocess
import sys
import tempfile
import time

RAIZ = pathlib.Path("/app/proyectos")
JDTLS_DIR = "/opt/jdtls"


class Cliente:
    def __init__(self, cmd, cwd):
        self.p = subprocess.Popen(cmd, cwd=cwd, stdin=subprocess.PIPE,
                                  stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        self.id = 0
        self.buf = b""
        self.diag = {}
        self.mensajes = []

    def _enviar(self, msg):
        cuerpo = json.dumps(msg).encode()
        self.p.stdin.write(b"Content-Length: %d\r\n\r\n" % len(cuerpo) + cuerpo)
        self.p.stdin.flush()

    def notificar(self, metodo, params):
        self._enviar({"jsonrpc": "2.0", "method": metodo, "params": params})

    def _leer(self, timeout):
        fin = time.time() + timeout
        while True:
            i = self.buf.find(b"\r\n\r\n")
            if i >= 0:
                cab = self.buf[:i].decode()
                largo = int([l.split(":", 1)[1] for l in cab.split("\r\n")
                             if l.lower().startswith("content-length")][0])
                if len(self.buf) >= i + 4 + largo:
                    cuerpo = self.buf[i + 4:i + 4 + largo]
                    self.buf = self.buf[i + 4 + largo:]
                    return json.loads(cuerpo)
            restante = fin - time.time()
            if restante <= 0:
                raise TimeoutError("el servidor no respondió a tiempo")
            listo, _, _ = select.select([self.p.stdout], [], [], restante)
            if listo:
                datos = os.read(self.p.stdout.fileno(), 65536)
                if not datos:
                    raise EOFError("el servidor cerró la salida")
                self.buf += datos

    def _tratar(self, msg):
        """Atiende lo que el servidor pide al cliente. Devuelve True si era una respuesta a nuestra petición."""
        if "method" in msg and "id" in msg:  # petición del servidor: contestamos para que no se bloquee
            res = None
            if msg["method"] == "workspace/configuration":
                res = [None for _ in msg.get("params", {}).get("items", [])]
            self._enviar({"jsonrpc": "2.0", "id": msg["id"], "result": res})
            return False
        if msg.get("method") == "textDocument/publishDiagnostics":
            self.diag[msg["params"]["uri"]] = msg["params"]["diagnostics"]
        elif msg.get("method") in ("window/logMessage", "window/showMessage", "language/status"):
            p = msg.get("params", {})
            self.mensajes.append(p.get("message") or f"{p.get('type', '')} {p.get('status', '')}")
        return False

    def pedir(self, metodo, params, timeout=180):
        self.id += 1
        mi = self.id
        self._enviar({"jsonrpc": "2.0", "id": mi, "method": metodo, "params": params})
        while True:
            msg = self._leer(timeout)
            if "id" in msg and "method" not in msg and msg["id"] == mi:
                if "error" in msg:
                    raise RuntimeError(f"{metodo}: {msg['error']}")
                return msg.get("result")
            self._tratar(msg)

    def esperar_diagnosticos(self, uri, timeout, severidad=None):
        """Espera a un diagnóstico (de la severidad pedida, si se indica; 1 = error)."""
        def listo():
            ds = self.diag.get(uri) or []
            return any(d.get("severity") == severidad for d in ds) if severidad else bool(ds)
        fin = time.time() + timeout
        while not listo():
            restante = fin - time.time()
            if restante <= 0:
                return False
            try:
                self._tratar(self._leer(restante))
            except TimeoutError:
                return False
        return True

    def esperar_mensaje(self, texto, timeout):
        """Lee mensajes hasta que el servidor envíe un mensaje que contenga «texto»."""
        fin = time.time() + timeout
        while not any(texto in m for m in self.mensajes):
            restante = fin - time.time()
            if restante <= 0:
                return False
            try:
                self._tratar(self._leer(restante))
            except TimeoutError:
                return False
        return True

    def cerrar(self):
        try:
            self.pedir("shutdown", None, timeout=30)
            self.notificar("exit", None)
        except Exception:
            pass
        self.p.kill()


def posicion(ruta, token, ocurrencia):
    n = 0
    for linea, texto in enumerate(ruta.read_text(encoding="utf-8").splitlines()):
        col = -1
        while True:
            col = texto.find(token, col + 1)
            if col < 0:
                break
            if n == ocurrencia:
                return linea, col
            n += 1
    raise ValueError(f"{token} (ocurrencia {ocurrencia}) no aparece en {ruta.name}")


def ubicaciones(res):
    if res is None:
        return []
    if isinstance(res, dict):
        res = [res]
    out = []
    for r in res:
        if "targetUri" in r:
            out.append((r["targetUri"], r["targetRange"]["start"]["line"]))
        else:
            out.append((r["uri"], r["range"]["start"]["line"]))
    return out


def texto_hover(res):
    return json.dumps(res, ensure_ascii=False) if res is not None else ""


def ejecutar(spec):
    # Los proyectos se montan en solo lectura; los servidores escriben en la carpeta del proyecto
    # (jdtls crea .project, .classpath y .settings), así que se trabaja sobre una copia escribible.
    base = pathlib.Path(tempfile.mkdtemp(prefix="lsp-")) / spec["dir"]
    shutil.copytree(RAIZ / spec["dir"], base)
    uri = lambda nombre: (base / nombre).as_uri()
    print(f"\n=== {spec['nombre']} ({base})")
    cliente = Cliente(spec["cmd"], cwd=str(base))
    fallos = 0

    def check(nombre, ok, detalle):
        nonlocal fallos
        print(f"[{'ok' if ok else 'FALLO'}] {nombre}: {detalle}")
        fallos += 0 if ok else 1

    try:
        t0 = time.time()
        cliente.pedir("initialize", {
            "processId": os.getpid(),
            "rootUri": base.as_uri(),
            "workspaceFolders": [{"uri": base.as_uri(), "name": spec["dir"]}],
            "initializationOptions": spec.get("init", {}),
            "capabilities": {
                "workspace": {"configuration": True, "workspaceFolders": True},
                "textDocument": {
                    "publishDiagnostics": {},
                    "definition": {"linkSupport": True},
                    "references": {},
                    "hover": {"contentFormat": ["markdown", "plaintext"]},
                },
            },
        })
        cliente.notificar("initialized", {})
        for nombre in spec["abrir"]:
            ruta = base / nombre
            cliente.notificar("textDocument/didOpen", {"textDocument": {
                "uri": uri(nombre), "languageId": spec["lang"], "version": 1,
                "text": ruta.read_text(encoding="utf-8")}})
        print(f"    arranque e inicialización: {time.time() - t0:.1f} s")

        error = spec["error"]
        t1 = time.time()
        if spec.get("esperar_listo"):
            # jdtls publica diagnósticos de un fichero abierto antes de importar el proyecto
            # solo como «no es de proyecto». Tras ServiceReady, se cierra y se reabre el fichero.
            cliente.esperar_mensaje("ServiceReady", spec.get("espera", 240))
            cliente.notificar("textDocument/didClose", {"textDocument": {"uri": uri(error)}})
            cliente.notificar("textDocument/didOpen", {"textDocument": {
                "uri": uri(error), "languageId": spec["lang"], "version": 2,
                "text": (base / error).read_text(encoding="utf-8")}})
        con_diag = cliente.esperar_diagnosticos(uri(error), spec.get("espera", 240), severidad=1)
        if con_diag:
            d = next(x for x in cliente.diag[uri(error)] if x.get("severity") == 1)
            check("diagnósticos de error", True,
                  f"{len(cliente.diag[uri(error)])} en {error}; error en línea {d['range']['start']['line'] + 1}: {d['message'].splitlines()[0]}")
        else:
            check("diagnósticos de error", False, f"ningún error en {error} tras {time.time() - t1:.0f} s")
            for d in cliente.diag.get(uri(error), []):
                print(f"    diagnóstico recibido: severidad={d.get('severity')} línea={d['range']['start']['line'] + 1} {d['message'].splitlines()[0][:160]}")
            for m in cliente.mensajes[-5:]:
                print(f"    servidor: {m.splitlines()[0][:200]}")

        for nombre_op, archivo, token, ocurrencia, esperado in spec["definicion"]:
            pos = posicion(base / archivo, token, ocurrencia)
            res = cliente.pedir("textDocument/definition", {
                "textDocument": {"uri": uri(archivo)},
                "position": {"line": pos[0], "character": pos[1]}})
            locs = ubicaciones(res)
            ok = any(u.endswith(esperado[0]) and l == esperado[1] for u, l in locs)
            det = ", ".join(f"{u.rsplit('/', 1)[-1]}:{l + 1}" for u, l in locs) or "sin resultado"
            check(f"definición de {token} en {archivo}", ok, f"{det} (esperado {esperado[0]}:{esperado[1] + 1})")

        archivo, token, ocurrencia, esperado = spec["referencias"]
        pos = posicion(base / archivo, token, ocurrencia)
        res = cliente.pedir("textDocument/references", {
            "textDocument": {"uri": uri(archivo)},
            "position": {"line": pos[0], "character": pos[1]},
            "context": {"includeDeclaration": True}})
        locs = ubicaciones(res)
        ok = any(u.endswith(esperado) for u, _ in locs)
        check(f"referencias de {token} en {archivo}", ok,
              f"{len(locs)} en {len({u for u, _ in locs})} fichero(s); incluye {esperado}: {'sí' if ok else 'no'}")

        archivo, token, ocurrencia, texto = spec["hover"]
        pos = posicion(base / archivo, token, ocurrencia)
        res = cliente.pedir("textDocument/hover", {
            "textDocument": {"uri": uri(archivo)},
            "position": {"line": pos[0], "character": pos[1]}})
        ok = texto in texto_hover(res)
        check(f"hover de {token} en {archivo}", ok, f"contiene «{texto}»: {'sí' if ok else 'no'}")
    except Exception as e:
        check("ejecución", False, f"{type(e).__name__}: {e}")
    finally:
        cliente.cerrar()
    return fallos


def especificaciones():
    jdtls_jar = glob.glob(f"{JDTLS_DIR}/plugins/org.eclipse.equinox.launcher_*.jar")[0]
    return {
        "python": {
            "nombre": "python · pyright", "dir": "python", "lang": "python",
            "cmd": ["pyright-langserver", "--stdio"],
            "abrir": ["calculo.py", "informe.py"], "error": "informe.py",
            "definicion": [("definición", "informe.py", "importe_total", 1, ("calculo.py", 0))],
            "referencias": ("calculo.py", "importe_total", 0, "informe.py"),
            "hover": ("informe.py", "importe_total", 1, "importe_total"),
        },
        "ts": {
            "nombre": "TypeScript · typescript-language-server", "dir": "ts", "lang": "typescript",
            "cmd": ["typescript-language-server", "--stdio"],
            "init": {"tsserver": {"path": "/usr/local/lib/node_modules/typescript/lib/tsserver.js"}},
            "abrir": ["src/calculo.ts", "src/informe.ts"], "error": "src/informe.ts",
            "definicion": [("definición", "src/informe.ts", "importeTotal", 1, ("src/calculo.ts", 0))],
            "referencias": ("src/calculo.ts", "importeTotal", 0, "src/informe.ts"),
            "hover": ("src/informe.ts", "importeTotal", 1, "importeTotal"),
        },
        "java": {
            "nombre": "Java · jdtls", "dir": "java", "lang": "java",
            "cmd": ["java", "-Declipse.application=org.eclipse.jdt.ls.core.id1",
                    "-Dosgi.bundles.defaultStartLevel=4",
                    "-Declipse.product=org.eclipse.jdt.ls.core.product", "-Xmx1G",
                    "--add-modules=ALL-SYSTEM",
                    "--add-opens", "java.base/java.util=ALL-UNNAMED",
                    "--add-opens", "java.base/java.lang=ALL-UNNAMED",
                    "-jar", jdtls_jar, "-configuration", f"{JDTLS_DIR}/config_linux",
                    "-data", "/tmp/jdtls-workspace"],
            "abrir": ["src/main/java/ejemplo/Calculo.java", "src/main/java/ejemplo/Informe.java"],
            "error": "src/main/java/ejemplo/Informe.java", "espera": 300, "esperar_listo": True,
            "definicion": [("definición", "src/main/java/ejemplo/Informe.java", "importeTotal", 0,
                            ("src/main/java/ejemplo/Calculo.java", 3))],
            "referencias": ("src/main/java/ejemplo/Calculo.java", "importeTotal", 0, "Informe.java"),
            "hover": ("src/main/java/ejemplo/Informe.java", "importeTotal", 0, "importeTotal"),
        },
    }


def main():
    eleccion = sys.argv[1] if len(sys.argv) > 1 else "todos"
    specs = especificaciones()
    claves = list(specs) if eleccion == "todos" else [eleccion]
    total = 0
    for k in claves:
        total += ejecutar(specs[k])
    print(f"\nResultado: {'todas las comprobaciones OK' if total == 0 else f'{total} comprobación(es) con fallo'}")
    return 0 if total == 0 else 1


if __name__ == "__main__":
    sys.exit(main())
