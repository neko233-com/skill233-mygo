#!/usr/bin/env bash
# 创建 MyGo 桌面应用（native UI / GPU 自绘），并建同名公开 GitHub 仓库。
# 用法: ./new-mygo-app.sh -n cafe-manager [-m module] [-i identifier] [-d dir] [-r root] [--private] [--no-repo]
set -euo pipefail

NAME=""; MODULE=""; IDENT=""; DIR=""; ROOT="."; PRIVATE=0; NOREPO=0; NOSKILL=0; NOTESTIFY=0

usage() { sed -n '2,3p' "$0"; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    -n|--name) NAME="$2"; shift 2 ;;
    -m|--module) MODULE="$2"; shift 2 ;;
    -i|--identifier) IDENT="$2"; shift 2 ;;
    -d|--dir) DIR="$2"; shift 2 ;;
    -r|--root) ROOT="$2"; shift 2 ;;
    --private) PRIVATE=1; shift ;;
    --no-repo) NOREPO=1; shift ;;
    --no-skill) NOSKILL=1; shift ;;
    --no-testify) NOTESTIFY=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "未知参数: $1" >&2; exit 1 ;;
  esac
done

[[ -n "$NAME" ]] || { usage; exit 1; }

kebab() {
  printf '%s' "$1" \
    | sed -E 's/([a-z0-9])([A-Z])/\1-\2/g; s/[[:space:]_]+/-/g; s/[^A-Za-z0-9-]/-/g; s/-+/-/g; s/^-+//; s/-+$//' \
    | tr 'A-Z' 'a-z'
}

REPO="${DIR:-$(kebab "$NAME")}"
[[ -n "$REPO" ]] || { echo "无法从 '$NAME' 推导目录名，请用 -d" >&2; exit 1; }

mkdir -p "$ROOT"
ROOT="$(cd "$ROOT" && pwd)"
TARGET="$ROOT/$REPO"

if [[ -d "$TARGET" && -n "$(ls -A "$TARGET" 2>/dev/null)" ]]; then
  echo "目录已存在且非空: $TARGET" >&2; exit 1
fi

LOGIN=""
if command -v gh >/dev/null 2>&1; then
  LOGIN="$(gh api user --jq .login 2>/dev/null || true)"
fi
if [[ -z "$LOGIN" ]]; then
  echo "gh 不可用或未登录，跳过仓库创建（可 gh auth login）" >&2
  NOREPO=1
fi

if [[ -z "$MODULE" ]]; then
  if [[ -n "$LOGIN" ]]; then MODULE="github.com/$LOGIN/$REPO"; else MODULE="$REPO"; fi
fi

echo "==> mygo init -template native $REPO  (module: $MODULE)"
( cd "$ROOT" && go run github.com/egoist/mygo/cmd/mygo@latest init -template native -name "$NAME" -module "$MODULE" "$REPO" )

[[ -f "$TARGET/main.go" ]] || { echo "未找到生成的项目: $TARGET" >&2; exit 1; }
cd "$TARGET"

if [[ -z "$IDENT" ]]; then
  OWNER="${MODULE#*/}"; OWNER="${OWNER%%/*}"
  OWNER_ID="$(printf '%s' "$OWNER" | tr 'A-Z' 'a-z' | tr -cd 'a-z0-9')"
  APP_ID="$(printf '%s' "$REPO" | tr -cd 'a-z0-9')"
  IDENT="com.${OWNER_ID:-example}.${APP_ID}"
fi

# 覆盖为已知的 native 模板结构（mygo init 刚刚生成，字段固定）
cat > mygo.json <<EOF
{
  "name": "$NAME",
  "identifier": "$IDENT",
  "version": "0.1.0",
  "out": "build",
  "ios": { "minimumSystemVersion": "17.0" },
  "android": { "minSdk": 26 }
}
EOF
echo "==> mygo.json identifier = $IDENT"

AGENTS_SRC="$(cd "$(dirname "$0")/.." && pwd)/assets/AGENTS.md"
[[ -f "$AGENTS_SRC" ]] && cp "$AGENTS_SRC" AGENTS.md && echo "==> 写入 AGENTS.md"

# 项目级 skill：随仓库提交，任何 agent 打开即用
if [[ $NOSKILL -eq 0 ]]; then
  SKILL_SRC="$(cd "$(dirname "$0")/.." && pwd)"
  mkdir -p .agents/skills
  rm -rf .agents/skills/mygo-app
  cp -R "$SKILL_SRC" .agents/skills/mygo-app
  echo "==> 项目级 skill: .agents/skills/mygo-app"
fi

# Taskfile：编排 dev / test / check / package / release
TASK_SRC="$(cd "$(dirname "$0")/.." && pwd)/assets/Taskfile.yml"
if [[ -f "$TASK_SRC" && ! -f Taskfile.yml ]]; then
  cp "$TASK_SRC" Taskfile.yml
  echo "==> 写入 Taskfile.yml"
fi

# testify + 一份 require 风格的视图测试
if [[ $NOTESTIFY -eq 0 ]]; then
  if go get github.com/stretchr/testify@latest >/dev/null 2>&1; then
    if [[ ! -f view_test.go ]]; then
      cat > view_test.go <<'EOF'
package main

import (
	"testing"

	"github.com/egoist/mygo/ui"
	"github.com/stretchr/testify/require"
)

// 用 require 写视图测试，定位控件靠可见文本/标签。
func TestViewWithRequire(t *testing.T) {
	a := &app{}
	tt := ui.NewTester(a.view, 480, 360)

	require.NoError(t, tt.Click("+"))
	require.Equal(t, 1, a.count)
	require.True(t, tt.HasText("1"), "texts=%q", tt.Texts())

	require.NoError(t, tt.Click("Name"))
	tt.Type("Ada")
	require.True(t, tt.HasText("Hello, Ada!"), "texts=%q", tt.Texts())
}
EOF
    fi
    go mod tidy >/dev/null 2>&1 || echo "go mod tidy 失败，可跑 task test:setup 修复" >&2
    echo "==> testify + view_test.go"
  else
    echo "go get testify 失败（离线？），可之后跑 task test:setup" >&2
  fi
fi

git init -b main >/dev/null
if [[ -z "$(git config --get user.name || true)" || -z "$(git config --get user.email || true)" ]]; then
  FB_NAME="${LOGIN:-mygo-dev}"
  FB_EMAIL="${LOGIN:+$LOGIN@users.noreply.github.com}"
  [[ -n "$FB_EMAIL" ]] || FB_EMAIL="dev@localhost"
  git config --local user.name "$FB_NAME"
  git config --local user.email "$FB_EMAIL"
  echo "本机 git 未配置身份，已为本仓库设置 $FB_NAME <$FB_EMAIL>" >&2
fi
git add -A
if ! git commit -m "feat: init $REPO with MyGo native UI" --quiet; then
  echo "首次提交失败（检查 git user.name/user.email），跳过建仓" >&2
  NOREPO=1
fi

if [[ $NOREPO -eq 0 ]]; then
  VIS="--public"; [[ $PRIVATE -eq 1 ]] && VIS="--private"
  echo "==> gh repo create $REPO $VIS --source . --remote origin --push"
  gh repo create "$REPO" "$VIS" --source . --remote origin --push || \
    echo "仓库创建/推送失败，本地项目已完成: $TARGET" >&2
fi

echo
echo "完成: $TARGET"
echo "  cd \"$TARGET\""
echo "  go tool mygo dev      # 热重载开发"
echo "  go test ./...         # 视图测试"
echo "  go tool mygo vet      # 生命周期检查"
echo "  go tool mygo build    # 出包"
