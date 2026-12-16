#!/usr/bin/env bash
# megacook-vibecoding-swarm helper: save points, isolated copies and the shift report.
# Run from the main project's top folder:
#   bash <skill-folder>/scripts/swarm.sh <command> [args]
# Needs bash and git. Writes only inside the project: .megacook/ and refs/megacook/*.
# It never commits to a branch, creates branches, moves HEAD, pushes or runs git init.
set -euo pipefail

MC=".megacook"
REFS="refs/megacook"
WIDTH=32
# Secret-looking files stay out of save points and copies.
SECRET_EXCLUDES=(
  ':(exclude,glob)**/.env' ':(exclude,glob)**/.env.*' ':(exclude,glob)**/*.pem'
  ':(exclude,glob)**/*.key' ':(exclude,glob)**/*.p12' ':(exclude,glob)**/*.pfx'
  ':(exclude,glob)**/id_rsa*' ':(exclude,glob)**/id_ed25519*'
  ':(exclude,glob)**/credentials*.json' ':(exclude,glob)**/*.keystore'
  ':(exclude,glob).megacook/**'
)

die() { echo "swarm: $*" >&2; exit 1; }

usage() {
  cat <<'EOF'
megacook-vibecoding-swarm helper

  tier [broke|mid|loaded]   show or set the budget tier
  save                       snapshot the whole project as a save point (HEAD and branches untouched)
  tree <name>                make an isolated copy at .megacook/trees/<name> from the last save point
  keep <name>                apply a checked copy to the project as uncommitted changes, then remove it
  drop <name>                remove a copy
  drop-all                   remove every copy
  restore [save-N]           put the files back to a save point (current state is saved first)
  job <name>                 start the clock on a job
  report [options]           print and log the shift report
      --versions N --kept N --fired N --agents N
      --passed N --failed N --skipped N
      --tokens TEXT --cost TEXT   (only real figures from the tool)
  report --last              reprint the last shift report
  status                     tier, last save point, current job, copies
EOF
}

git_c() {
  if git config user.name >/dev/null 2>&1 && git config user.email >/dev/null 2>&1; then
    git "$@"
  else
    git -c user.name="megacook-swarm" -c user.email="megacook-swarm@localhost" "$@"
  fi
}

require_repo() {
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 \
    || die "this folder is not a git repository. Ask the user before running git init."
  [ "$(git rev-parse --git-dir)" = "$(git rev-parse --git-common-dir)" ] \
    || die "run this from the main project, not from inside a copy."
  [ -z "$(git rev-parse --show-prefix)" ] \
    || die "run this from the project's top folder: $(git rev-parse --show-toplevel)"
  git rev-parse -q --verify HEAD >/dev/null 2>&1 \
    || die "the repository has no commits yet. Ask the user to make a first commit."
  mkdir -p "$MC"
  local ex
  ex="$(git rev-parse --git-path info/exclude)"
  mkdir -p "$(dirname "$ex")"
  touch "$ex"
  grep -qxF ".megacook/" "$ex" || echo ".megacook/" >> "$ex"
}

valid_name() {
  case "$1" in
    ""|*[!a-z0-9-]*) die "copy names use lowercase letters, numbers and hyphens only: '$1'";;
  esac
}

# Commit object holding the full working tree (tracked and untracked, minus ignored and
# secret-looking files), parented on HEAD. Nothing points to it until the caller adds a ref.
snapshot() {
  local tmp tree
  tmp="$(mktemp "${TMPDIR:-/tmp}/megacook-index.XXXXXX")"
  cp "$(git rev-parse --git-path index)" "$tmp" 2>/dev/null || : > "$tmp"
  GIT_INDEX_FILE="$tmp" git add -A -- . "${SECRET_EXCLUDES[@]}"
  tree="$(GIT_INDEX_FILE="$tmp" git write-tree)"
  rm -f "$tmp"
  git_c commit-tree "$tree" -p HEAD -m "$1"
}

next_save() {
  local n=1
  while git rev-parse -q --verify "$REFS/save-$n" >/dev/null 2>&1; do n=$((n + 1)); done
  echo "$n"
}

last_save() {
  [ -f "$MC/last-save" ] || die "no save point yet. Run: save"
  cat "$MC/last-save"
}

warn_secrets() {
  local found
  found="$(git ls-files --others --exclude-standard 2>/dev/null \
    | grep -E '(^|/)(\.env(\..+)?|[^/]*\.(pem|key|p12|pfx|keystore)|id_rsa[^/]*|id_ed25519[^/]*|credentials[^/]*\.json)$' \
    | head -5 || true)"
  if [ -n "$found" ]; then
    echo "warning: secret-looking files are not in .gitignore. They stay out of save points and copies:"
    echo "$found" | sed 's/^/  /'
  fi
}

cmd_tier() {
  mkdir -p "$MC"
  if [ $# -eq 0 ]; then
    if [ -f "$MC/tier" ]; then cat "$MC/tier"; else echo "unset"; fi
    return
  fi
  case "$1" in
    broke|mid|loaded) echo "$1" > "$MC/tier"; echo "tier: $1";;
    *) die "tier must be broke, mid or loaded";;
  esac
}

cmd_save() {
  require_repo
  local n sha
  n="$(next_save)"
  sha="$(snapshot "megacook save point $n")"
  git update-ref "$REFS/save-$n" "$sha"
  echo "save-$n" > "$MC/last-save"
  echo "save point: save-$n ($(git rev-parse --short "$sha"))"
  warn_secrets
}

cmd_tree() {
  [ $# -eq 1 ] || die "usage: tree <name>"
  valid_name "$1"
  require_repo
  local save base path
  save="$(last_save)"
  base="$(git rev-parse "$REFS/$save")"
  path="$MC/trees/$1"
  [ ! -e "$path" ] || die "copy '$1' already exists. Drop it first or pick another name."
  mkdir -p "$MC/trees" "$MC/bases"
  git worktree add -q --detach "$path" "$base"
  echo "$base" > "$MC/bases/$1"
  echo "copy ready: $path (from $save)"
}

cmd_drop() {
  [ $# -eq 1 ] || die "usage: drop <name>"
  valid_name "$1"
  local path="$MC/trees/$1"
  if [ -e "$path" ]; then git worktree remove --force "$path"; fi
  git worktree prune
  rm -f "$MC/bases/$1" "$MC/$1.patch"
  echo "dropped: $1"
}

cmd_drop_all() {
  local d any=0
  if [ -d "$MC/trees" ]; then
    for d in "$MC/trees"/*/; do
      [ -d "$d" ] || continue
      any=1
      cmd_drop "$(basename "$d")"
    done
  fi
  git worktree prune
  [ "$any" = 1 ] || echo "no copies to drop"
}

cmd_keep() {
  [ $# -eq 1 ] || die "usage: keep <name>"
  valid_name "$1"
  require_repo
  local path="$MC/trees/$1" base patch
  [ -d "$path" ] || die "no copy called '$1'"
  [ -f "$MC/bases/$1" ] || die "copy '$1' has no recorded save point. Drop it and make it again."
  base="$(cat "$MC/bases/$1")"
  patch="$MC/$1.patch"
  git -C "$path" add -A -- . "${SECRET_EXCLUDES[@]}"
  git -C "$path" diff --cached --binary "$base" > "$patch"
  if [ ! -s "$patch" ]; then
    rm -f "$patch"
    die "'$1' changed nothing. Drop it or give it more work."
  fi
  if ! git apply --check --binary "$patch" 2>/dev/null; then
    rm -f "$patch"
    die "'$1' clashes with the main project and was NOT applied. Nothing changed. Fix the clash in the copy, or drop it."
  fi
  git apply --binary "$patch"
  cmd_drop "$1" >/dev/null
  echo "kept: $1 is applied to the main project as uncommitted changes"
}

cmd_restore() {
  require_repo
  local save target pre_n pre f
  save="${1:-$(last_save)}"
  save="save-${save#save-}"
  target="$REFS/$save"
  git rev-parse -q --verify "$target" >/dev/null 2>&1 || die "no save point called '$save'"
  pre_n="$(next_save)"
  pre="$(snapshot "megacook: state before restoring $save")"
  git update-ref "$REFS/save-$pre_n" "$pre"
  # Files that exist now but not in the save point go away; the snapshot above keeps them.
  git diff --name-only --no-renames --diff-filter=A -z "$target" "$pre" \
    | while IFS= read -r -d '' f; do rm -f -- "$f"; done
  git read-tree -u --reset "$target"
  git reset -q
  if [ "$(git rev-parse "$target^")" != "$(git rev-parse HEAD)" ]; then
    echo "note: HEAD has moved since $save; the restored files show as changes against the current HEAD"
  fi
  echo "restored to $save"
  echo "the thrown-away work is kept in save point save-$pre_n"
}

cmd_job() {
  [ $# -ge 1 ] || die "usage: job <name>"
  mkdir -p "$MC"
  local name
  name="$(printf '%s' "$*" | tr -d '"\\|' | tr '\n' ' ')"
  printf '%s|%s\n' "$(date +%s)" "$name" > "$MC/current-job"
  echo "job started: $name"
}

row() { printf "%-$((WIDTH - 10))s%10s\n" "$1" "$2"; }
rule() { printf '%*s\n' "$WIDTH" '' | tr ' ' "${1:--}"; }
centre() { local t="$1" pad; pad=$(( (WIDTH - ${#t}) / 2 )); [ "$pad" -lt 0 ] && pad=0; printf '%*s%s\n' "$pad" '' "$t"; }

cmd_report() {
  mkdir -p "$MC"
  if [ "${1:-}" = "--last" ]; then
    [ -f "$MC/last-report.txt" ] || die "no shift report yet"
    cat "$MC/last-report.txt"
    return
  fi
  local versions="" kept="" fired="" agents="" passed=0 failed=0 skipped=0 tokens="" cost=""
  while [ $# -gt 0 ]; do
    [ $# -ge 2 ] || die "missing value for report option $1"
    case "$1" in
      --versions) versions="$2";; --kept) kept="$2";; --fired) fired="$2";;
      --agents) agents="$2";; --passed) passed="$2";; --failed) failed="$2";;
      --skipped) skipped="$2";; --tokens) tokens="$2";; --cost) cost="$2";;
      *) die "unknown report option: $1";;
    esac
    shift 2
  done
  local v
  for v in "$versions" "$kept" "$fired" "$agents" "$passed" "$failed" "$skipped"; do
    case "$v" in *[!0-9]*) die "report counts must be whole numbers";; esac
  done

  local name="(no job name)" clock="" files=""
  if [ -f "$MC/current-job" ]; then
    local start secs
    start="$(cut -d'|' -f1 "$MC/current-job")"
    name="$(cut -d'|' -f2- "$MC/current-job")"
    secs=$(( $(date +%s) - start ))
    if [ "$secs" -ge 3600 ]; then clock="$((secs / 3600))h $(((secs % 3600) / 60))m"
    else clock="$((secs / 60))m $((secs % 60))s"; fi
  fi
  if [ -f "$MC/last-save" ] && git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    local now
    now="$(snapshot "megacook: report")"
    files="$(git diff --name-only "$REFS/$(cat "$MC/last-save")" "$now" | wc -l | tr -d ' ')"
  fi

  local verdict
  if [ "$failed" -gt 0 ]; then verdict="CHECKS FAILED"
  elif [ "$passed" -gt 0 ]; then verdict="READY"
  else verdict="NOTHING WAS CHECKED"; fi

  local short="$name"
  [ "${#short}" -le $((WIDTH - 7)) ] || short="${short:0:$((WIDTH - 10))}..."

  {
    rule "="
    centre "SHIFT REPORT"
    rule "="
    printf 'JOB    %s\n' "$short"
    printf 'DATE   %s\n' "$(date '+%Y-%m-%d %H:%M')"
    rule
    if [ -n "$versions" ]; then
      row "VERSIONS COOKED" "$versions"
      [ -z "$kept" ] || row "  KEPT" "$kept"
      [ -z "$fired" ] || row "  FIRED" "$fired"
    fi
    [ -z "$agents" ] || row "AGENTS ON SHIFT" "$agents"
    rule
    row "CHECKS PASSED" "$passed"
    row "CHECKS FAILED" "$failed"
    row "CHECKS SKIPPED" "$skipped"
    [ -z "$files" ] || row "FILES CHANGED" "$files"
    [ -z "$clock" ] || row "TIME ON THE CLOCK" "$clock"
    [ -z "$tokens" ] || row "TOKENS" "$tokens"
    [ -z "$cost" ] || row "COST" "$cost"
    rule
    centre "$verdict"
    rule
    centre "back to work."
    rule "="
  } > "$MC/last-report.txt"

  printf '{"ts":"%s","job":"%s","versions":"%s","kept":"%s","fired":"%s","agents":"%s","passed":%s,"failed":%s,"skipped":%s,"files":"%s","clock":"%s","verdict":"%s"}\n' \
    "$(date '+%Y-%m-%dT%H:%M:%S')" "$name" "$versions" "$kept" "$fired" "$agents" \
    "$passed" "$failed" "$skipped" "$files" "$clock" "$verdict" >> "$MC/log.jsonl"
  rm -f "$MC/current-job"
  # A checked job becomes the new save point, so a later "fired" returns to it.
  if [ "$verdict" = "READY" ] && [ -f "$MC/last-save" ]; then cmd_save >/dev/null 2>&1 || true; fi
  cat "$MC/last-report.txt"
}

cmd_status() {
  echo "tier: $(cmd_tier)"
  if [ -f "$MC/last-save" ]; then echo "last save point: $(cat "$MC/last-save")"; else echo "last save point: none"; fi
  if [ -f "$MC/current-job" ]; then echo "current job: $(cut -d'|' -f2- "$MC/current-job")"; else echo "current job: none"; fi
  local any=0 d name
  if [ -d "$MC/trees" ]; then
    for d in "$MC/trees"/*/; do
      [ -d "$d" ] || continue
      any=1
      name="$(basename "$d")"
      echo "copy: $name ($(git -C "$d" status --porcelain | wc -l | tr -d ' ') changed files)"
    done
  fi
  [ "$any" = 1 ] || echo "copies: none"
}

cmd="${1:-}"
[ $# -gt 0 ] && shift
case "$cmd" in
  tier) cmd_tier "$@";;
  save) cmd_save "$@";;
  tree) cmd_tree "$@";;
  keep) cmd_keep "$@";;
  drop) cmd_drop "$@";;
  drop-all) cmd_drop_all "$@";;
  restore) cmd_restore "$@";;
  job) cmd_job "$@";;
  report) cmd_report "$@";;
  status) cmd_status "$@";;
  ""|help|-h|--help) usage;;
  *) usage; die "unknown command: $cmd";;
esac
