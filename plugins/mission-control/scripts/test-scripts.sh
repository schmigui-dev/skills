#!/usr/bin/env bash
# Tests for mc-init.sh, park.sh, crew.sh and fleet.sh. Plain bash 3.2.
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INIT="$HERE/mc-init.sh"
PARK="$HERE/park.sh"
CREW="$HERE/crew.sh"
FLEET="$HERE/fleet.sh"
today="$(date +%F)"
fails=0

fail() { echo "FAIL $CURRENT: $*"; return 1; }

test_init_creates_gitignore() {
  git init -q . || return 1
  local out; out="$(bash "$INIT" 2>/dev/null)"
  local want; want="$(pwd -P)/.mission-control"
  [ "$out" = "$want" ] || fail "printed '$out', want '$want'" || return 1
  [ "$(cat .mission-control/.gitignore; echo x)" = "$(printf '*\n!.gitignore\n!config.md\nx')" ] || fail "gitignore content wrong" || return 1
  cp .mission-control/.gitignore before
  bash "$INIT" >/dev/null 2>&1
  cmp -s before .mission-control/.gitignore || fail "second run changed gitignore" || return 1
}

test_init_adds_repo_gitignore_once() {
  git init -q . || return 1
  printf 'node_modules' > .gitignore   # no trailing newline
  local err; err="$(bash "$INIT" 2>&1 >/dev/null)"
  [ "$(cat .gitignore)" = "$(printf 'node_modules\n.mission-control/')" ] || fail "gitignore: $(cat .gitignore)" || return 1
  case "$err" in *"added .mission-control/"*) ;; *) fail "no note: '$err'" || return 1 ;; esac
  err="$(bash "$INIT" 2>&1 >/dev/null)"
  [ "$(grep -c mission-control .gitignore)" = 1 ] || fail "added twice" || return 1
  [ -z "$err" ] || fail "second run said '$err'" || return 1
}

test_init_respects_existing_ignore_line() {
  git init -q . || return 1
  printf '/.mission-control\n' > .gitignore
  bash "$INIT" >/dev/null 2>&1
  [ "$(cat .gitignore)" = "/.mission-control" ] || fail "changed: $(cat .gitignore)" || return 1
}

test_init_no_repo_gitignore_outside_git() {
  bash "$INIT" "$PWD" >/dev/null 2>&1 || return 1
  [ ! -e .gitignore ] || fail "wrote .gitignore outside a repo" || return 1
}

test_init_autonomy() {
  git init -q . || return 1
  local out; out="$(bash "$INIT" --autonomy push 2>/dev/null)"
  [ "$out" = "$(pwd -P)/.mission-control" ] || fail "printed '$out'" || return 1
  grep -qx 'autonomy: push' .mission-control/config.md || fail "not written" || return 1
  printf 'crew-command: x\n' >> .mission-control/config.md
  bash "$INIT" --autonomy merge >/dev/null 2>&1
  [ "$(grep -c '^autonomy:' .mission-control/config.md)" = 1 ] && grep -qx 'autonomy: merge' .mission-control/config.md || fail "not replaced: $(cat .mission-control/config.md)" || return 1
  grep -qx 'crew-command: x' .mission-control/config.md || fail "lost other keys" || return 1
  local rc=0; bash "$INIT" --autonomy yolo >/dev/null 2>&1 || rc=$?
  [ "$rc" = 1 ] || fail "bad level exit $rc" || return 1
}

test_add_human() {
  export PARKED_FILE="$PWD/p.md"
  local out; out="$(echo "idea" | bash "$PARK" add)"
  [ "$out" = "parked #1" ] || fail "got '$out'" || return 1
  grep -qxF -- "- #1 · $today · idea" p.md || fail "line missing: $(cat p.md)" || return 1
}

test_add_crew() {
  export PARKED_FILE="$PWD/p.md"
  echo "guest carts?" | bash "$PARK" add --crew engineer-1 --mission 2026-11-05-saved-carts --assumed "guests excluded" >/dev/null || return 1
  local want="· [crew:engineer-1 · mission:2026-11-05-saved-carts] guest carts? — assumed: guests excluded"
  grep -qxF -- "- #1 · $today $want" p.md || fail "bad line: $(cat p.md)" || return 1
}

test_crew_requires_mission() {
  export PARKED_FILE="$PWD/p.md"
  local rc=0; echo "x" | bash "$PARK" add --crew engineer-1 2>/dev/null || rc=$?
  [ "$rc" = 1 ] || fail "exit $rc, want 1" || return 1
  [ ! -e p.md ] || ! grep -q '^- #' p.md || fail "wrote a note" || return 1
}

test_list_filters() {
  export PARKED_FILE="$PWD/p.md"
  echo "human" | bash "$PARK" add >/dev/null
  echo "a note" | bash "$PARK" add --crew c1 --mission A >/dev/null
  echo "b note" | bash "$PARK" add --crew c2 --mission B >/dev/null
  local out; out="$(bash "$PARK" list --mission A --crew-only)"
  [ "$out" = "- #2 · $today · [crew:c1 · mission:A] a note" ] || fail "got '$out'" || return 1
}

test_list_empty() {
  export PARKED_FILE="$PWD/missing.md"
  local out rc=0; out="$(bash "$PARK" list)" || rc=$?
  [ "$out" = "nothing parked" ] && [ "$rc" = 0 ] || fail "got '$out' rc=$rc" || return 1
}

test_parked_file_wins() {
  git init -q . || return 1
  export PARKED_FILE="$PWD/elsewhere/p.md"
  echo "x" | bash "$PARK" add >/dev/null || return 1
  [ -f elsewhere/p.md ] || fail "not written" || return 1
  [ ! -e .mission-control ] || fail ".mission-control created" || return 1
}

test_parallel_adds() {
  export PARKED_FILE="$PWD/p.md"
  local i
  for i in $(seq 1 20); do echo "note $i" | bash "$PARK" add >/dev/null & done
  wait
  for i in $(seq 1 20); do
    [ "$(grep -c -- "^- #$i · " p.md)" = 1 ] || fail "id $i count wrong" || return 1
  done
  grep -qxF '<!-- next-id: 21 -->' p.md || fail "next-id not 21" || return 1
}

test_remove() {
  export PARKED_FILE="$PWD/p.md"
  echo "x" | bash "$PARK" add >/dev/null
  local out; out="$(bash "$PARK" remove 1 9)"
  [ "$out" = "$(printf 'removed #1\n#9 not found')" ] || fail "got '$out'" || return 1
  ! grep -q -- '^- #1 · ' p.md || fail "line still in file" || return 1
}

test_remove_leading_zero() {
  export PARKED_FILE="$PWD/p.md"
  echo "a" | bash "$PARK" add >/dev/null; echo "b" | bash "$PARK" add >/dev/null; echo "c" | bash "$PARK" add >/dev/null
  local out; out="$(bash "$PARK" remove 03)"
  [ "$out" = "removed #3" ] || fail "got '$out'" || return 1
}

test_get() {
  export PARKED_FILE="$PWD/p.md"
  echo "plain" | bash "$PARK" add >/dev/null
  echo "tagged" | bash "$PARK" add --crew c1 --mission m1 >/dev/null
  [ "$(bash "$PARK" get 1)" = "plain" ] || fail "get 1" || return 1
  [ "$(bash "$PARK" get '#2')" = "[crew:c1 · mission:m1] tagged" ] || fail "get 2" || return 1
}

test_list_order() {
  export PARKED_FILE="$PWD/p.md"
  echo "a" | bash "$PARK" add >/dev/null; echo "b" | bash "$PARK" add >/dev/null
  [ "$(bash "$PARK" list | head -1)" = "- #2 · $today · b" ] || fail "newest first" || return 1
  [ "$(bash "$PARK" list --oldest | head -1)" = "- #1 · $today · a" ] || fail "--oldest" || return 1
}

test_unknown_command() {
  export PARKED_FILE="$PWD/p.md"
  local out rc=0; out="$(bash "$PARK" bogus 2>&1)" || rc=$?
  [ "$rc" = 1 ] && [ "$out" = "usage: park.sh add|list|get|remove" ] || fail "rc=$rc out='$out'" || return 1
}

test_mission_alone_rejected() {
  export PARKED_FILE="$PWD/p.md"
  local rc=0; echo "x" | bash "$PARK" add --mission m1 2>/dev/null || rc=$?
  [ "$rc" = 1 ] && [ ! -e p.md ] || fail "rc=$rc" || return 1
}

test_dot_rejected() {
  export PARKED_FILE="$PWD/p.md"
  local rc=0; echo "x" | bash "$PARK" add --crew "a · b" --mission m 2>/dev/null || rc=$?
  [ "$rc" = 1 ] && [ ! -e p.md ] || fail "rc=$rc" || return 1
}

test_crew_only_anchored() {
  export PARKED_FILE="$PWD/p.md"
  echo "human mentions [crew:x] tag" | bash "$PARK" add >/dev/null
  local out; out="$(bash "$PARK" list --crew-only)"
  [ "$out" = "nothing parked" ] || fail "got '$out'" || return 1
}

test_worktree_style() {
  mkdir other repo; ( cd repo && git init -q )
  export PARKED_FILE="$PWD/other/p.md"
  ( cd repo && echo "x" | bash "$PARK" add --crew c --mission m >/dev/null ) || return 1
  [ -f other/p.md ] || fail "not written" || return 1
  [ ! -e repo/.mission-control ] || fail ".mission-control in cwd" || return 1
}

test_linked_worktree_uses_main_repo() {
  git init -q main || return 1
  git -C main -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m base || return 1
  git -C main worktree add -q -b mc/m "$PWD/main-mc-m" || return 1
  ( cd main && echo "from main" | bash "$PARK" add >/dev/null ) || return 1
  local out; out="$(cd main-mc-m && bash "$PARK" list)"
  [ "$out" = "- #1 · $today · from main" ] || fail "list from worktree got '$out'" || return 1
  local mc; mc="$(cd main-mc-m && bash "$INIT" 2>/dev/null)"
  [ "$mc" = "$(cd main && pwd -P)/.mission-control" ] || fail "mc-init printed '$mc'" || return 1
  [ ! -e main-mc-m/.mission-control ] || fail ".mission-control created in the worktree" || return 1
  [ -z "$(git -C main-mc-m status --porcelain)" ] || fail "worktree not clean" || return 1
}

test_init_find_creates_nothing() {
  git init -q . || return 1
  local out; out="$(bash "$INIT" --find)"
  [ "$out" = "$(pwd -P)/.mission-control" ] || fail "printed '$out'" || return 1
  [ ! -e .mission-control ] || fail "--find created .mission-control" || return 1
}

test_add_strips_wrapping_quotes() {
  export PARKED_FILE="$PWD/p.md"
  echo '"quoted note"' | bash "$PARK" add >/dev/null
  echo "'single'" | bash "$PARK" add >/dev/null
  echo '"a" or "b"' | bash "$PARK" add >/dev/null
  [ "$(bash "$PARK" get 1)" = "quoted note" ] || fail "get 1: $(bash "$PARK" get 1)" || return 1
  [ "$(bash "$PARK" get 2)" = "single" ] || fail "get 2: $(bash "$PARK" get 2)" || return 1
  [ "$(bash "$PARK" get 3)" = '"a" or "b"' ] || fail "get 3: $(bash "$PARK" get 3)" || return 1
}

test_stale_lock_reclaimed() {
  export PARKED_FILE="$PWD/p.md"
  mkdir p.md.lock; touch -t 200001010000 p.md.lock
  local start=$SECONDS out; out="$(echo "x" | bash "$PARK" add)"
  [ "$out" = "parked #1" ] && [ $((SECONDS - start)) -le 3 ] || fail "out='$out'" || return 1
}

test_held_lock_dies() {
  export PARKED_FILE="$PWD/p.md"
  mkdir p.md.lock
  local rc=0; echo "x" | PARK_LOCK_TRIES=5 bash "$PARK" add 2>/dev/null || rc=$?
  [ "$rc" = 1 ] || fail "rc=$rc" || return 1
  [ -d p.md.lock ] || fail "holder's lock was removed" || return 1
}

state_fixture() {
  mkdir -p mc/missions/m1
  cat > mc/missions/m1/state.md <<'EOF'
# Mission: Saved carts

id: m1
status: flight
verdict: none

## Needs your call
- [ ] guests? · plan
- [x] shape? · crew #2 → keep
EOF
}

test_crew_set_creates_and_updates() {
  state_fixture; local f=mc/missions/m1/state.md
  bash "$CREW" set $f engineer-1 || return 1
  bash "$CREW" set $f engineer-2 mode=worktree where=/w/e2 branch=mc/m1--engineer-2 status=running || return 1
  bash "$CREW" set $f engineer-1 status=done pr=42 || return 1
  local want; want="$(printf '## Needs your call\n- [ ] guests? · plan\n- [x] shape? · crew #2 → keep\n\n## Crew\n\n| crew | mode | where | branch | pr | status |\n|---|---|---|---|---|---|\n| engineer-1 | subagent | - | - | #42 | done |\n| engineer-2 | worktree | /w/e2 | mc/m1--engineer-2 | - | running |')"
  [ "$(sed -n '/^## Needs/,$p' $f)" = "$want" ] || fail "got: $(cat $f)" || return 1
}

test_crew_section_before_another() {
  state_fixture; local f=mc/missions/m1/state.md
  bash "$CREW" set $f a; printf '\n## Notes\nhi\n' >> $f
  bash "$CREW" set $f b status=blocked || return 1
  [ "$(bash "$CREW" list $f | cut -f1,6 | tr '\t\n' ':,')" = "a:planned,b:blocked," ] || fail "list: $(bash "$CREW" list $f)" || return 1
  grep -qx 'hi' $f && [ "$(tail -1 $f)" = hi ] || fail "notes lost: $(cat $f)" || return 1
}

test_crew_rejects_bad_values() {
  state_fixture; local f=mc/missions/m1/state.md rc
  for args in "x status=bogus" "x mode=cloud" "x pr=#4x" "x where=a|b" "x foo=1"; do
    rc=0; bash "$CREW" set $f $args 2>/dev/null || rc=$?
    [ "$rc" = 1 ] || fail "'$args' exit $rc" || return 1
  done
  ! grep -q '^## Crew' $f || fail "wrote on bad input" || return 1
}

test_crew_missions_summary() {
  state_fixture; mkdir -p docs/missions .mission-control/missions
  mv mc/missions/m1 docs/missions/m1
  bash "$CREW" set docs/missions/m1/state.md e1 status=running pr=7
  local out; out="$(bash "$CREW" missions .)"
  local want; want="$(printf 'mission\tm1\tflight\tnone\t1\tnone\tSaved carts\ncrew\te1\tsubagent\t-\t-\t#7\trunning')"
  [ "$out" = "$want" ] || fail "got '$out'" || return 1
  [ "$(bash "$CREW" missions .mission-control)" = "$want" ] || fail "with the .mission-control dir" || return 1
  rm -rf docs/missions
  [ "$(bash "$CREW" missions .)" = "no missions" ] || fail "empty" || return 1
}

test_init_records_default() {
  git init -q . || return 1
  local out; out="$(bash "$INIT" --records)"
  [ "$out" = "$(pwd -P)/docs/missions" ] || fail "printed '$out'" || return 1
  [ ! -e .mission-control ] && [ ! -e docs ] || fail "--records created something" || return 1
}

test_init_records_from_config() {
  git init -q . || return 1
  mkdir .mission-control
  printf '# mission-control config\n\nautonomy: push\nrecords-dir: ./notes/missions/  \r\n' > .mission-control/config.md
  local out; out="$(bash "$INIT" --records)"
  [ "$out" = "$(pwd -P)/notes/missions" ] || fail "printed '$out'" || return 1
}

test_init_records_from_worktree() {
  git init -q main || return 1
  git -C main -c user.name=t -c user.email=t@example.com commit -q --allow-empty -m base || return 1
  git -C main worktree add -q -b mc/m "$PWD/main-mc-m" || return 1
  local out; out="$(cd main-mc-m && bash "$INIT" --records)"
  [ "$out" = "$(cd main && pwd -P)/docs/missions" ] || fail "printed '$out'" || return 1
}

test_init_missions_records_and_legacy() {
  git init -q . || return 1
  mkdir -p docs/missions/b docs/missions/no-state .mission-control/missions/a .mission-control/missions/b
  for d in docs/missions/b .mission-control/missions/a .mission-control/missions/b; do echo "id: x" > "$d/state.md"; done
  local root; root="$(pwd -P)"
  local out; out="$(bash "$INIT" --missions)"
  [ "$out" = "$(printf '%s\n%s' "$root/.mission-control/missions/a" "$root/docs/missions/b")" ] || fail "got '$out'" || return 1
  rm -rf docs .mission-control
  [ -z "$(bash "$INIT" --missions)" ] || fail "not empty" || return 1
  [ ! -e .mission-control ] || fail "--missions created .mission-control" || return 1
}

fleet_repo() {
  git init -q -b main . && git config user.email t@t && git config user.name t \
    && git commit -q --allow-empty -m base || return 1
}

test_fleet_worktrees() {
  fleet_repo || return 1
  local root; root="$(pwd -P)"
  git worktree add -q -b done "$root/wt-done" main || return 1
  git worktree add -q -b busy "$root/wt-busy" main || return 1
  git -C wt-busy commit -q --allow-empty -m mine && touch wt-busy/new.txt
  git worktree add -q --detach "$root/wt-det" main || return 1
  git config branch.done.remote origin && git config branch.done.merge refs/heads/done
  local out; out="$(bash "$FLEET" worktrees "$root" main)" || fail "exit $?" || return 1
  [ "$(echo "$out" | wc -l | tr -d ' ')" = 4 ] || fail "lines: $out" || return 1
  echo "$out" | grep -qx "$(printf 'worktree\t%s\tmain\t3\t0\tnone\t0\tmain\t1' "$root")" || fail "main row: $out" || return 1
  echo "$out" | grep -qx "$(printf 'worktree\t%s\tdone\t0\t0\tgone\t0\t-\t1' "$root/wt-done")" || fail "done row: $out" || return 1
  echo "$out" | grep -qx "$(printf 'worktree\t%s\tbusy\t1\t1\tnone\t0\t-\t2' "$root/wt-busy")" || fail "busy row: $out" || return 1
  git update-ref refs/remotes/origin/main main
  out="$(bash "$FLEET" worktrees "$root" main)"
  echo "$out" | grep -q "$(printf '%s/wt-busy\tbusy\t1\t1\tnone\t0\t-\t1' "$root")" || fail "unpushed after remote ref: $out" || return 1
  echo "$out" | grep -qx "$(printf 'worktree\t%s\t(detached)\t0\t0\tnone\t0\t-\t0' "$root/wt-det")" || fail "detached row: $out" || return 1
}

test_fleet_base() {
  fleet_repo || return 1
  [ "$(bash "$FLEET" base "$PWD")" = main ] || fail "base: $(bash "$FLEET" base "$PWD")" || return 1
  local rc=0; bash "$FLEET" worktrees /nonexistent >/dev/null 2>&1 || rc=$?
  [ "$rc" = 1 ] || fail "bad root exit $rc" || return 1
}

test_fleet_new() {
  mkdir repo && cd repo && fleet_repo || return 1
  local parent; parent="$(cd .. && pwd -P)"
  local out; out="$(bash "$FLEET" new "$PWD" feat/x 2>/dev/null)" || fail "exit $?" || return 1
  [ "$out" = "$parent/repo-feat-x" ] || fail "path '$out'" || return 1
  [ "$(git -C "$out" rev-parse --abbrev-ref HEAD)" = feat/x ] || fail "branch" || return 1
  [ "$(git rev-parse --abbrev-ref HEAD)" = main ] || fail "checkout switched" || return 1
  local rc=0; bash "$FLEET" new "$PWD" feat/x >/dev/null 2>&1 || rc=$?
  [ "$rc" = 1 ] || fail "existing branch exit $rc" || return 1
  git update-ref refs/remotes/origin/taken HEAD
  rc=0; bash "$FLEET" new "$PWD" taken >/dev/null 2>&1 || rc=$?
  [ "$rc" = 1 ] && ! git rev-parse -q --verify refs/heads/taken >/dev/null || fail "remote branch not refused" || return 1
  rc=0; bash "$FLEET" new "$PWD" 'bad..name' >/dev/null 2>&1 || rc=$?
  [ "$rc" = 1 ] || fail "bad name exit $rc" || return 1
}

for CURRENT in $(declare -F | awk '{print $3}' | grep '^test_'); do
  tmp="$(mktemp -d)"
  if ( cd "$tmp" && unset PARKED_FILE && "$CURRENT" ); then echo "ok $CURRENT"; else
    echo "FAIL $CURRENT"; fails=$((fails + 1)); fi
  rm -rf "$tmp"
done
[ "$fails" = 0 ]
