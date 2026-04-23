#!/bin/bash
# intent()呼び出しをビルド用ソースから完全除去する
# 本番ビルドへの影響ゼロを確認するためのスクリプト

SRC_DIR="./src"
OUT_DIR="./dist-src"

mkdir -p "$OUT_DIR"

find "$SRC_DIR" -name "*.ts" | while read -r file; do
  out="${file/$SRC_DIR/$OUT_DIR}"
  mkdir -p "$(dirname "$out")"

  # intent({ ... }); を除去（複数行対応）
  perl -0777 -pe 's/[ \t]*intent\(\{.*?\}\);?[ \t]*\n?//gs' "$file" > "$out"

  echo "Stripped: $file -> $out"
done
