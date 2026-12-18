#!/usr/bin/env bash
# TARGETSに列挙されたファイル・フォルダへのシンボリックリンクを~/.claude以下に作成する
# 使い方: ./link-claude.sh [TARGETSがあるディレクトリ]  (省略時はカレントディレクトリ)
set -euo pipefail

# 実体があるディレクトリ(TARGETSが置かれている場所)を絶対パスにする
src_dir="$(cd "${1:-.}" && pwd)"
targets_file="$src_dir/TARGETS"
dest_dir="$HOME/.claude"

if [[ ! -f "$targets_file" ]]; then
  echo "TARGETSが見つかりません: $targets_file" >&2
  exit 1
fi

# 最終行に改行がなくても読み込めるよう || [[ -n "$line" ]] を付けている
while IFS= read -r line || [[ -n "$line" ]]; do
  rel="${line%$'\r'}"   # CRLFの場合の改行コードを除く
  rel="${rel%/}"        # 末尾のスラッシュを除く

  # 空行とコメント行は飛ばす
  [[ -z "$rel" || "$rel" == \#* ]] && continue

  src="$src_dir/$rel"
  dest="$dest_dir/$rel"

  if [[ ! -e "$src" ]]; then
    echo "SKIP(実体なし): $src" >&2
    continue
  fi

  # すでに同じ実体を指すリンクがあれば何もしない
  if [[ -L "$dest" && "$(readlink "$dest")" == "$src" ]]; then
    echo "OK(作成済み): $dest"
    continue
  fi

  # 別のファイルやリンクがある場合は上書きしない
  if [[ -e "$dest" || -L "$dest" ]]; then
    echo "SKIP(既に存在): $dest" >&2
    continue
  fi

  mkdir -p "$(dirname "$dest")"
  ln -s "$src" "$dest"
  echo "LINK: $dest -> $src"

done < "$targets_file"

# aliasの設定方法を案内する
# $src_dirは出力時に実際のパスへ展開される
echo
echo "以下の1行を~/.bashrcや~/.zshrcなどに追記してください"
echo "alias claude='claude --settings \"$src_dir/settings.json\"'"
