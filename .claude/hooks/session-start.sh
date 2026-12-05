#!/bin/bash
# Na starcie sesji w chmurze: dociąga origin/main i scala go z bieżącą gałęzią,
# żeby agent zawsze pracował na kodzie zgodnym z najnowszym main.
# Nigdy nie blokuje startu sesji: przy problemie tylko wypisuje ostrzeżenie (trafia do kontekstu agenta).
set -uo pipefail

if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
  exit 0
fi

cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
git rev-parse --verify --quiet HEAD >/dev/null || exit 0

warn() { echo "UWAGA (sync z main): $*"; }

if ! timeout 60 git fetch --quiet origin main 2>/dev/null; then
  warn "nie udało się pobrać origin/main. Przed pracą uruchom: git fetch origin main && git merge origin/main"
  exit 0
fi

branch="$(git rev-parse --abbrev-ref HEAD)"
behind="$(git rev-list --count HEAD..origin/main)"
if [ "$behind" = "0" ]; then
  echo "Sync z main: gałąź '$branch' zawiera najnowszy origin/main."
  exit 0
fi

if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  warn "gałąź '$branch' jest $behind commitów za origin/main, ale ma niezacommitowane zmiany. Zacommituj je i scal: git merge origin/main"
  exit 0
fi

if git merge --ff --no-edit --quiet origin/main >/dev/null 2>&1; then
  echo "Sync z main: scalono $behind nowych commitów z origin/main do '$branch'."
else
  git merge --abort >/dev/null 2>&1 || true
  warn "gałąź '$branch' jest $behind commitów za origin/main i scalenie dało konflikty. Scal ręcznie przed pracą: git merge origin/main"
fi
exit 0
