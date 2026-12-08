#!/bin/sh
# Keeps themes and example content out of the template repository (#241): its site files and npm packages must be exactly those in plain-files.txt.
#   check-plain.sh [commit]         check a commit (default HEAD), as CI does
#   check-plain.sh --update         rewrite plain-files.txt from what git tracks, after changing the plain template on purpose
#   check-plain.sh --install-hook   check every push from this clone
set -eu
cd "$(git rev-parse --show-toplevel)"

LIST=bin/template/plain-files.txt
# Where a theme, a component or its content would go.
set_paths='app api/src/Entity api/src/Form api/src/Validator api/src/DataFixtures api/config/serializer api/config/packages api/config/routes api/migrations api/templates cwa.lock.json'

# The names package.json (stdin) lists as dependencies.
packages() { sed -n '/ependencies"/,/}/s/^    "\([^"]*\)": .*/npm package: \1/p'; }

check() {
  commit=$1
  tmp=$(mktemp -d)
  if ! git show "$commit:$LIST" > "$tmp/plain" 2>/dev/null; then
    echo "$commit has no $LIST, so it's from before the template was plain. Rebase it on main." >&2
    return 1
  fi
  # shellcheck disable=SC2086
  { git ls-tree -r --name-only "$commit" -- $set_paths; git show "$commit:app/package.json" | packages; } | LC_ALL=C sort > "$tmp/tracked"
  LC_ALL=C sort "$tmp/plain" > "$tmp/expected"
  if ! diff "$tmp/expected" "$tmp/tracked" > "$tmp/diff"; then
    echo "This isn't the plain template ($(git rev-parse --short "$commit")):" >&2
    sed -n 's/^> /  not part of it: /p; s/^< /  missing: /p' "$tmp/diff" >&2
    echo "Themes belong in the themes repository. If this change is meant for every new project, run: sh bin/template/check-plain.sh --update" >&2
    return 1
  fi
}

case ${1:-HEAD} in
  --update)
    # shellcheck disable=SC2086
    { git ls-files -- $set_paths; packages < app/package.json; } | LC_ALL=C sort > "$LIST"
    echo "Updated $LIST. Check its diff, then commit it."
    ;;
  --install-hook)
    hook=$(git rev-parse --git-path hooks)/pre-push
    if [ -e "$hook" ]; then
      grep -q check-plain.sh "$hook" || { echo "$hook already exists: add a call to bin/template/check-plain.sh --pre-push to it." >&2; exit 1; }
    else
      mkdir -p "$(dirname "$hook")"
      cat > "$hook" <<'HOOK'
#!/bin/sh
# Refuses to push anything but the plain template (#241).
check="$(git rev-parse --show-toplevel)/bin/template/check-plain.sh"
[ ! -f "$check" ] || exec sh "$check" --pre-push "$@"
HOOK
      chmod +x "$hook"
    fi
    echo "Pushes from this clone are checked ($hook)."
    ;;
  --pre-push)
    # Only the template's own remotes: a project made from it pushes what it likes.
    case ${3%/} in *[/:]components-web-app|*[/:]components-web-app.git) ;; *) exit 0 ;; esac
    failed=0
    while read -r _ sha remote_ref _; do
      case $sha in *[!0]*) check "$sha" || { echo "Not pushed: $remote_ref" >&2; failed=1; } ;; esac
    done
    exit "$failed"
    ;;
  *) check "${1:-HEAD}" && echo "${1:-HEAD} is the plain template." ;;
esac
