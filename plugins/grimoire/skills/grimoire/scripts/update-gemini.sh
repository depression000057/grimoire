#!/bin/sh
# グリモワール: 講座の配布元から最新の版を取ってくる（Gemini / T3 Code 用）。
# 作業フォルダの .grimoire-repo に講座の配布元（git）を置き、近道 .grimoire を本体へ向ける。
# すでに Claude Code や Codex で使っているフォルダでも、同じマイナレッジと制作物をそのまま使える。
# 覚えたこと（マイナレッジ）と作った物（制作物）には触らない。
#
# 呼ぶ場所: 作業フォルダで `sh .grimoire/scripts/update-gemini.sh [配布元のURL]`
# 標準出力: 1行目に結果。updated <前の版> <新しい版>／latest <版>（もう最新）／failed: <理由>

project_dir="${GRIMOIRE_PROJECT_DIR:-$PWD}"
repo_dir="$project_dir/.grimoire-repo"
link="$project_dir/.grimoire"
owner_mark=".grimoire-copy-of"
default_url="https://github.com/depression000057/grimoire.git"
repo_url="${1:-$default_url}"

version_of() {
  if [ -f "$1/VERSION" ]; then
    head -n 1 "$1/VERSION" 2>/dev/null | tr -d ' \r'
  fi
}

if ! command -v git >/dev/null 2>&1; then
  echo "failed: git が見つかりません"
  exit 0
fi

before="$(version_of "$link")"
log="${TMPDIR:-/tmp}/grimoire-gemini-update-$$.log"

if [ -d "$repo_dir/.git" ]; then
  if ! git -C "$repo_dir" pull --ff-only >"$log" 2>&1 </dev/null; then
    echo "failed: 講座の配布元から更新を取れませんでした（インターネットにつながっているか確かめてください）"
    rm -f "$log"
    exit 0
  fi
else
  rm -rf "$repo_dir" 2>/dev/null
  if ! git clone --depth 1 "$repo_url" "$repo_dir" >"$log" 2>&1 </dev/null; then
    echo "failed: 講座の配布元を取れませんでした（インターネットにつながっているか確かめてください）"
    rm -f "$log"
    exit 0
  fi
fi
rm -f "$log"

skill_dir="$repo_dir/plugins/grimoire/skills/grimoire"
if [ ! -d "$skill_dir" ]; then
  echo "failed: 配布元の中にグリモワール本体が見つかりません"
  exit 0
fi

# 近道 .grimoire を向け直す（自分が作った近道だけ触る）
if [ -L "$link" ]; then
  current="$(readlink "$link")"
  case "$current" in
    */skills/grimoire) rm -f "$link" ;;
    *) echo "failed: 作業フォルダに別の .grimoire があるため更新できません"; exit 0 ;;
  esac
elif [ -d "$link" ] && [ -f "$link/$owner_mark" ]; then
  rm -rf "$link"
elif [ -e "$link" ]; then
  echo "failed: 作業フォルダに別の .grimoire があるため更新できません"
  exit 0
fi

if [ "${GRIMOIRE_LINK_MODE:-}" != "copy" ] && ln -sfn "$skill_dir" "$link" 2>/dev/null && [ -L "$link" ]; then
  :
else
  rm -rf "$link" 2>/dev/null
  if ! cp -R "$skill_dir" "$link" 2>/dev/null; then
    echo "failed: 近道 .grimoire を作れませんでした"
    exit 0
  fi
  printf '%s\n' "$skill_dir" >"$link/$owner_mark"
fi

after="$(version_of "$skill_dir")"
if [ -n "$after" ] && [ "$after" != "$before" ]; then
  echo "updated ${before:-?} ${after}"
else
  echo "latest ${after:-$before}"
fi
exit 0
