#!/bin/bash
# intent()を解析してJSDocをソースに挿入する
# 仮説3の検証: ai フィールドがJSDocに出力されないことを確認できる

SRC_DIR="${1:-./src}"

find "$SRC_DIR" -name "*.ts" | while read -r file; do
  echo "Processing: $file"

  # intent()ブロックを抽出してJSDocを生成するPerlスクリプト
  perl -0777 -pe '
    use strict;

    # intent({ ... }) のブロックを検出してJSDocに変換
    s{
      ([ \t]*)          # インデント (キャプチャ)
      intent\(\{
        (.*?)           # オプション群 (non-greedy)
      \}\);?
      [ \t]*\n
      ([ \t]*)          # 次の行のインデント
    }{
      my $indent = $1;
      my $body   = $2;
      my $next   = $3;

      my %opts;
      # 各フィールドを抽出 (文字列値のみ対応)
      while ($body =~ /(\w+)\s*:\s*"((?:[^"\\]|\\.)*)"/g) {
        $opts{$1} = $2;
      }
      # frozen: true を検出
      if ($body =~ /frozen\s*:\s*true/) {
        $opts{frozen} = 1;
      }
      # params オブジェクトを抽出
      my %params;
      if ($body =~ /params\s*:\s*\{(.*?)\}/s) {
        my $p = $1;
        while ($p =~ /(\w+)\s*:\s*"((?:[^"\\]|\\.)*)"/g) {
          $params{$1} = $2;
        }
      }

      # ai フィールドと frozen は JSDoc に出力しない (ステルス性の確認)
      my @lines;
      push @lines, "${indent}/**" if %opts || %params;
      push @lines, "${indent} * $opts{description}"    if $opts{description};
      for my $k (sort keys %params) {
        push @lines, "${indent} * \@param $k - $params{$k}";
      }
      push @lines, "${indent} * \@returns $opts{returns}" if $opts{returns};
      push @lines, "${indent} * \@throws $opts{throws}"   if $opts{throws};
      push @lines, "${indent} * \@remarks $opts{constraints}" if $opts{constraints};
      push @lines, "${indent} */" if @lines > 1;

      if (@lines > 1) {
        join("\n", @lines) . "\n" . $next;
      } else {
        $next;  # フィールドがなければ何も出力しない
      }
    }gsex;
  ' "$file"
done
