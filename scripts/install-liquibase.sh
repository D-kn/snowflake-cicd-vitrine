#!/usr/bin/env bash
# Installe Liquibase et le driver Snowflake dans ~/.liquibase (PC et pipeline).
# Les empreintes garantissent que les fichiers téléchargés sont les bons.
# Usage : bash scripts/install-liquibase.sh
set -euo pipefail

LB_VERSION="5.0.5"
LB_SHA256="215cb40d13d7da1c03241efdb7fbb931d04eddbeeb4c02c538175cfe19607a60"
JDBC_VERSION="4.4.2"
JDBC_SHA256="8dcc192a7d5452f29c49a21d2f4e347ec3591fb138345ce9a00f15cafb67d2f8"

DEST="$HOME/.liquibase/$LB_VERSION"
JAR="snowflake-jdbc-$JDBC_VERSION.jar"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

command -v java >/dev/null || { echo "Java est introuvable : installe Java 21, puis rouvre le terminal."; exit 1; }

if [ ! -f "$DEST/internal/lib/liquibase-core.jar" ]; then
  echo "Téléchargement de Liquibase $LB_VERSION"
  curl -sSfL --retry 3 -o "$TMP/lb.tar.gz" \
    "https://github.com/liquibase/liquibase/releases/download/v$LB_VERSION/liquibase-$LB_VERSION.tar.gz"
  echo "$LB_SHA256  $TMP/lb.tar.gz" | sha256sum --check --quiet -
  mkdir -p "$DEST" && tar -xzf "$TMP/lb.tar.gz" -C "$DEST"
fi

if [ ! -f "$DEST/lib/$JAR" ]; then
  echo "Téléchargement du driver Snowflake $JDBC_VERSION (environ 100 Mo)"
  curl -sSfL --retry 3 -o "$TMP/$JAR" \
    "https://repo1.maven.org/maven2/net/snowflake/snowflake-jdbc/$JDBC_VERSION/$JAR"
  echo "$JDBC_SHA256  $TMP/$JAR" | sha256sum --check --quiet -
  rm -f "$DEST"/lib/snowflake-jdbc-*.jar
  mv "$TMP/$JAR" "$DEST/lib/"
fi

echo "OK : Liquibase $LB_VERSION et driver Snowflake $JDBC_VERSION dans $DEST"
