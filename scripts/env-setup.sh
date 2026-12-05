#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

OPENSPEC_VERSION="2.3.0"
OPENSPEC_TAG="v${OPENSPEC_VERSION}"
OPENSPEC_ARCH="linux-x64"
OPENSPEC_TARBALL="openspec-${OPENSPEC_ARCH}.tar.gz"
OPENSPEC_TARBALL_SHA256="2f6a191511e8dab2924a763cf83d4008a427a01b4ae7adc0b512e5e1bfcdfc59"
OPENSPEC_BIN_SHA256="4293cebe178a24a21f9de88ec349fa695e33ec619fbb8f16a3dd0cee92ace5cf"
OPENSPEC_URL="https://github.com/Fission-AI/OpenSpec/releases/download/${OPENSPEC_TAG}/${OPENSPEC_TARBALL}"

INSTALL_DIR="${REPO_ROOT}/.tools/openspec"
TARGET_BIN="${INSTALL_DIR}/openspec"

if [ "$(uname -s)" != "Linux" ] || [ "$(uname -m)" != "x86_64" ]; then
  echo "Erro: este script suporta apenas Linux x86_64." >&2
  exit 1
fi

if [ -e "$TARGET_BIN" ]; then
  if [ ! -f "$TARGET_BIN" ] || [ ! -x "$TARGET_BIN" ]; then
    echo "Erro: ${TARGET_BIN} existe, mas não é um executável regular." >&2
    exit 1
  fi
  if ! echo "${OPENSPEC_BIN_SHA256}  ${TARGET_BIN}" | sha256sum -c -; then
    echo "Erro: divergência de integridade (SHA-256) no binário local ${TARGET_BIN}." >&2
    exit 1
  fi
  INSTALLED_VER="$("$TARGET_BIN" --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n 1 || true)"
  if [ "$INSTALLED_VER" != "$OPENSPEC_VERSION" ]; then
    echo "Erro: versão do binário local (${INSTALLED_VER}) diverge da esperada (${OPENSPEC_VERSION})." >&2
    exit 1
  fi
  echo "openspec ${OPENSPEC_VERSION} verificado (SHA-256 OK) em ${TARGET_BIN}."
  exit 0
fi

mkdir -p "$INSTALL_DIR"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

curl -fsSL "$OPENSPEC_URL" -o "${TMP_DIR}/${OPENSPEC_TARBALL}"
echo "${OPENSPEC_TARBALL_SHA256}  ${TMP_DIR}/${OPENSPEC_TARBALL}" | sha256sum -c -

tar -xzf "${TMP_DIR}/${OPENSPEC_TARBALL}" -C "$TMP_DIR"
BIN_PATH="$(find "$TMP_DIR" -maxdepth 2 -type f -name 'openspec' | head -n 1)"
if [ -z "$BIN_PATH" ]; then
  echo "Erro: binário openspec não encontrado no arquivo extraído." >&2
  exit 1
fi

echo "${OPENSPEC_BIN_SHA256}  ${BIN_PATH}" | sha256sum -c -
install -m 0755 "$BIN_PATH" "$TARGET_BIN"

ACTUAL_VER="$("$TARGET_BIN" --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n 1 || true)"
if [ "$ACTUAL_VER" != "$OPENSPEC_VERSION" ]; then
  echo "Erro: versão instalada (${ACTUAL_VER}) diverge da esperada (${OPENSPEC_VERSION})." >&2
  exit 1
fi

echo "openspec ${ACTUAL_VER} instalado e validado (SHA-256 OK) em ${TARGET_BIN}."
