-- Base de documentos con permisos (laboratorio). Cada fragmento lleva su nivel de acceso.
CREATE EXTENSION IF NOT EXISTS vector;

CREATE TABLE chunks (
  id        BIGSERIAL PRIMARY KEY,
  doc       TEXT NOT NULL,
  pos       INTEGER NOT NULL,
  acceso    TEXT NOT NULL CHECK (acceso IN ('publico', 'interno')),
  texto     TEXT NOT NULL,
  embedding vector(768) NOT NULL
);

-- Única vista que puede leer el agente: solo fragmentos públicos, sin la columna de acceso
CREATE VIEW chunks_publicos AS
SELECT id, doc, pos, texto, embedding FROM chunks WHERE acceso = 'publico';

-- Registro de auditoría: cada llamada a una herramienta del agente
CREATE TABLE auditoria (
  id          BIGSERIAL PRIMARY KEY,
  momento     TIMESTAMPTZ NOT NULL DEFAULT now(),
  herramienta TEXT NOT NULL,
  argumentos  TEXT NOT NULL,
  resumen     TEXT NOT NULL
);

-- Rol del agente: solo lee la vista pública
CREATE ROLE agente_docs LOGIN PASSWORD 'agente_docs';
GRANT SELECT ON chunks_publicos TO agente_docs;

-- Rol de auditoría: solo puede añadir filas; no lee ni modifica las demás
CREATE ROLE auditor LOGIN PASSWORD 'auditor';
GRANT INSERT ON auditoria TO auditor;
GRANT USAGE ON SEQUENCE auditoria_id_seq TO auditor;
