# shellcheck shell=bash disable=SC2088,SC2034,SC2154,SC2016,SC1090,SC2012
# 3.0.148: the last parts of the hunt (26 to 30): settings, prompts and permissions; installing and releasing. Sourced by run_tests.sh.
sed -n -e "s|^ROOT=.*|ROOT='$ROOT'|" -e "s|^SELF=.*|SELF='$CS'|" -e '1,/^# -* main$/p' "$CS" > "$T/fl-lib148.sh"
L148() { bash -c ". '$T/fl-lib148.sh'; $1" _ "${2:-}" "${3:-}" "${4:-}"; }
echo "== 3.0.148: Flarmony's section ends where the project's own text begins"
printf '# P\n\n## Executor scheduling and the heavy-step lock (Flarmony)\n\nold\n- a list\n---\n\nmore old\n\n---\n\n| a |\n|---|\n\nOur rules\nin two lines\n---------\n\nkeep me\n' > "$T/cm148"; printf '## Executor scheduling and the heavy-step lock (Flarmony)\n\nnew\n' > "$T/sec148"
check "a heading underlined with --- ends it: the project's text stays" 0 '^P keep$' L148 'section_replace "$1" "$2" > "$1.new"; grep -q "^keep me$" "$1.new" && grep -q "^in two lines$" "$1.new" && grep -q "^Our rules$" "$1.new" && echo P keep' "$T/cm148" "$T/sec148"
ok "… and the old section is gone, rules and tables in it too"    '! grep -q "old\|a list\||---|" "$T/cm148.new"'
printf '## Executor scheduling and the heavy-step lock (Flarmony)\nold\n\nProject\n===\nkeep me\n' > "$T/cm148"
check "… with === too"                                           0 '^Project$' L148 'section_replace "$1" "$2"' "$T/cm148" "$T/sec148"
echo "== 3.0.148: a yes for once is no permission for good"
y148() { L148 'perm_yes_no "$1"' "$1"; }
for w148 in "Yes, just this once" "evet, bu seferlik" "Ver, tek seferlik" "şimdilik ver" "ok for now" "bir kerelik evet" "A, geçici olarak"; do
  check "\"$w148\" gives nothing yet"                           0 '^$' y148 "$w148"
done
for w148 in "A) Ver (kalıcı)" "A) Hepsini ver (kalıcı)" "A) Grant them all (it stays)" "Evet, amaç bu" "yes"; do check "\"$w148\" is a yes" 0 '^yes$' y148 "$w148"; done
echo "== 3.0.148: permissions"
reset; G148="$HOME/gm/.flarmony-reports"; S148="$FLARMONY_STATE_DIR"; C148="$FLARMONY_CONF_DIR"; PF148="$G148/PERMISSIONS.md"; mkdir -p "$G148" "$S148/projset"; cs project set gamma sandbox on > /dev/null
pe148() { printf '## %s · 2027-01-02 · G91 · open\n**Kind:** %s\n**Value:** %s\n**Why:** x\n**Answer:**\n' "$1" "$2" "$3"; }
q148() { sed -n "s/^## $1 .* · asked-\(Q[0-9]*\)\$/\1/p" "$PF148"; }
{ echo "# Permissions"; pe148 P1 host a.example.org; } > "$PF148"; L148 perms_tend; Q148="$(q148 P1)"; rm -f "$S148/guard/perms/gamma"
cs asks answer gamma "$Q148" "A) Ver (kalıcı)" > /dev/null; L148 perms_tend; L148 perms_tend
ok "an answer that could not be kept is asked for again, never left waiting" '[ -n "$(q148 P1)" ] && [ "$(q148 P1)" != "$Q148" ]'
cs asks answer gamma "$(q148 P1)" "A" > /dev/null; L148 perms_tend
check "… and then it counts"                                     0 '^net=a\.example\.org$' cat "$S148/projset/gamma"
cs project set gamma nosandbox "launchctl print *" > /dev/null; pe148 P2 command "launchctl print gui/501" >> "$PF148"; L148 perms_tend
ok "outside the sandbox but stopped by the guard: not \"already granted\"" '[ -n "$(q148 P2)" ]'
cs asks answer gamma "$(q148 P2)" "A" > /dev/null; L148 perms_tend
check "… given, the guard lets it through"                       0 '^$' L148 'guard_decide gamma Bash "launchctl print gui/501" "$1"' "$HOME/gm"
pe148 P3 command "launchctl print gui/501" >> "$PF148"; L148 perms_tend; check "… and then it is"  0 '^## P3 .* · granted$' cat "$PF148"
for o148 in net nosandbox; do cs project set gamma $o148 off > /dev/null; done; cs project set gamma sandbox off > /dev/null; sed -i.bak '/^allowcmd=/d' "$S148/projset/gamma"; rm -f "$S148/projset/gamma.bak" "$PF148" "$G148/ASK_DENIZ.md"
echo "== 3.0.148: the guard's list"
g148() { L148 'guard_decide gamma Bash "$1" "$2"' "$1" "$HOME/gm"; }
check "looking for a forbidden command's words is no such command" 0 '^$' g148 "grep -n 'gh workflow run' README.md | head -5"
for c148 in "gh workflow run x.yml" "grep -rl x . | xargs gh workflow run" "grep x y; gh workflow run x" 'grep "$(gh workflow run x)" y' "grep -n x y && gh workflow run x"; do check "… \"$c148\" is" 0 'matches a rule in rollout/guard_deny' g148 "$c148"; done
mkdir -p "$C148/rollout/gamma"; printf '# ours\r\nsnarfle[[:space:]]+now\r\n' > "$C148/rollout/gamma/guard_deny.txt"
check "a project's rules written on Windows are rules"           0 'matches a rule in rollout/gamma/guard_deny' g148 "snarfle now"
rm -f "$C148/rollout/gamma/guard_deny.txt"; cp -R "$ROOT/lib" "$ROOT/bin" "$ROOT/rollout" "$T/" 2> /dev/null; mkdir -p "$T/r148"; mv "$T/lib" "$T/bin" "$T/rollout" "$T/r148/"; rm -f "$T/r148/rollout/guard_deny.txt"
sed -n -e "s|^ROOT=.*|ROOT='$T/r148'|" -e "s|^SELF=.*|SELF='$T/r148/bin/flarmony'|" -e '1,/^# -* main$/p' "$T/r148/bin/flarmony" > "$T/r148.sh"
check "without its list nothing is run unchecked"                0 'cannot be read .*guard_deny\.txt' bash -c ". '$T/r148.sh'; guard_decide gamma Bash 'echo hi' '$HOME/gm'"
rm -rf "$T/r148" "$T/r148.sh"
echo "== 3.0.148: what is left running is closed only as the run could"
check "a stop command the guard stops is not taken"              2 'resident: --stop "launchctl bootout x" is not taken: ' cs resident add gamma db --until 1m --stop "launchctl bootout x"
at "$DAY" resident add gamma web --until 1m --stop "true" > /dev/null; sed -i.bak "s/^stop=.*/stop=launchctl bootout x/" "$S148"/residents/gamma__web; rm -f "$S148"/residents/*.bak
at $(( DAY + 900 )) dispatch > /dev/null
check "… one written into its record is not run"                 0 'RESIDENT-STOP project=gamma what=web rc=blocked$' cat "$LOGF"
ok "… and it stays, for the owner"                               'grep -q "^stop=$" "$S148/residents/gamma__web"'
cs resident rm gamma web > /dev/null
check "a command that ends with 75 itself was run"               1 '^RAN: the command ran' cs run gamma G1 x --wait 1 -- sh -c 'exit 75'
echo "== 3.0.148: settings"
P148="$C148/policy.conf"; cp "$P148" "$T/policy148"; set148() { cp "$T/policy148" "$P148"; printf '%s\n' "$@" >> "$P148"; }
set148 'TZ_OFFSET_SEC=-018000'; check "-018000 seconds are -18000"  0 '^-18000$' L148 'echo "$TZ_OFFSET_SEC"'
set148 'REVIEWER_HOURS="8, 12, 18"'; check "hours with spaces are hours" 0 '^yes$' L148 'in_reviewer_hours 12 && in_reviewer_hours 18 && echo yes'
set148 'ASK_WINDOWS="9,18"'; check "question hours with a comma too"  0 '^9 18$' L148 'echo "$ASK_WINDOWS"'
set148 'REVIEWER_HOURS="8;12"' 'ASK_WINDOWS="nine"'
check "what are no hours is said"                                0 'REVIEWER_HOURS must be hours' L148 config_errors
check "… the question hours too"                                 0 'ASK_WINDOWS must be hours' L148 config_errors
set148 'REVIEWER_HOURS="0,2,4,6,8-23"' 'ASK_WINDOWS="9 18"'; absent "… the usual ones are fine" "must be hours" L148 config_errors
cp "$T/policy148" "$P148"
check "Codex is asked at least as often as the pilot needs"      0 '^1500$' L148 'CODEX_LIMIT_SEC=3600; FLARMONY_MOUNT_ROOT=; codex_here() { echo main; }; codex_bin() { :; }; codex_limit() { echo "$1"; }; codex_limit_tend'
if [ "$(id -u)" != 0 ]; then
  chmod 000 "$P148"; check "settings that cannot be read push nothing" 0 '^held$' L148 'CI_PUSH=on; halted() { echo went-on; exit 0; }; ci_push_start gamma; echo held'; chmod 644 "$P148"
fi
echo "== 3.0.148: the texts a run is given"
mkdir -p "$S148/ci"; L148 'ci_conf() { echo "o/r main build.yml"; }; ci_setup_text gamma' > "$T/ci148"
check "the CI task makes the file its record names"              0 '^Protected: \.github/workflows/build\.yml$' cat "$T/ci148"
absent "… and no other"                                          'workflows/ci\.yml' cat "$T/ci148"
check "… without a record, ci.yml"                               0 '^Protected: \.github/workflows/ci\.yml$' L148 'ci_conf() { :; }; ci_setup_text gamma'
: > "$C148/rollout/gamma/headless_prompt.txt"; L148 'project_files gamma' > /dev/null
check "an empty prompt is written again"                         0 '^You are the executor of the project "gamma"' cat "$C148/rollout/gamma/headless_prompt.txt"
rm -f "$T/ci148" "$T"/cm148* "$T/sec148"; cs project files gamma > /dev/null 2>&1
echo "== 3.0.148: a project named with digits, and what a review gives"
R148="$G148"; rm -f "$R148"/task_*.md "$R148/REVIEWED" "$R148"/prompt_*.md "$R148/next_prompt.md" "$S148/executors/gamma" "$S148/reviewer/gamma" "$S148/reviewer/gamma.fire"; rm -rf "$R148/queue"; mkdir -p "$S148/executors" "$S148/reviewer"
printf '# Task 20487 — x\n\nStatus: done\n' > "$R148/task_20487.md"
check "the last id of a project named 2048"                      0 '^20487$' L148 'last_id_of gamma'
rm -f "$R148/task_20487.md"; printf '# b\n- [ ] x\n' > "$R148/BACKLOG.md"; : > "$R148/HANDOFF_reviewer.md"; cs mode gamma headless > /dev/null
ts148() { printf '# Task %s — x\n\nStatus: done\n' "$1" > "$R148/task_$1.md"; touch -t "$2" "$R148/task_$1.md"; }
printf 'G0\n' > "$R148/REVIEWED"; touch -t 202701010900 "$R148/REVIEWED"; cs reviewer start gamma > /dev/null; E148="$(date +%s)"
ts148 G1 "$(date -r "$E148" +%Y%m%d%H%M.%S 2> /dev/null || date -d "@$E148" +%Y%m%d%H%M.%S)"; cp -p "$R148/task_G1.md" "$R148/task_G2.md"
check "two that ended while the reviewer runs are given both"    0 '^verdict\|REVIEW tasks=G1,G2$' cs review gamma
echo G2 > "$R148/REVIEWED"
ok "… and neither again once the later one is written"           '! cs review gamma | grep -q "^verdict|REVIEW"'
cp -p "$R148/task_G1.md" "$R148/task_G3.md"; check "… one it was not given is" 0 '^verdict\|REVIEW tasks=G3$' cs review gamma
rm -f "$R148/task_G3.md"; cs reviewer end gamma --accepted - --rejected - x > /dev/null
echo "== 3.0.148: a report waits for its tests"
printf 'runner=local\n' >> "$S148/projset/gamma"; cs project gate gamma --set "true" > /dev/null; ts148 G4 "$(date -r "$((E148 + 2))" +%Y%m%d%H%M.%S 2> /dev/null || date -d "@$((E148 + 2))" +%Y%m%d%H%M.%S)"; sleep 2
printf 'state=idle\nlast_task=G4\nlast_status=done\nlast_done_at=%s\n' "$E148" > "$S148/executors/gamma"
ok "not for the reviewer while they are to run"                  '! cs review gamma | grep -q "^verdict|REVIEW"'
printf 'gate_task=G4\ngate_at=%s\ngate_result=running\n' "$E148" >> "$S148/executors/gamma"
rm -f "$T/rf148"; F148='reviewer_fire() { echo "$1" >> "'"$T"'/rf148"; }; review_tend gamma'; L148 "$F148"
ok "… nor does it start the reviewer"                            '[ ! -e "$T/rf148" ]'
sed -i.bak 's/^gate_result=.*/gate_result=pass/' "$S148/executors/gamma"; rm -f "$S148/executors/gamma.bak"; printf 'gate_done_at=%s\n' "$(( $(date +%s) + 5 ))" >> "$S148/executors/gamma"
check "passed: it is"                                            0 '^verdict\|REVIEW tasks=G4$' cs review gamma
L148 "$F148"; ok "… and their end starts it"                     '[ -e "$T/rf148" ]'
printf 'state=idle\nlast_task=G5\nlast_status=blocked\nlast_done_at=%s\ngate_task=G4\ngate_at=%s\ngate_result=fail\ngate_done_at=%s\n' "$E148" "$((E148 - 90))" "$((E148 - 60))" > "$S148/executors/gamma"
echo G5 > "$R148/REVIEWED"; absent "failed tests are not given again after their fix was looked at" "GATE-FAILED" cs review gamma
cs project gate gamma --clear > /dev/null 2>&1
echo "== 3.0.148: a project with nothing else to do does not wait for its review"
g148r() { rm -f "$T/rf148" "$R148"/task_*.md "$R148/REVIEWED"; printf 'started=%s\nended=%s\nhad=- \n' "$((E148 - 200))" "$((E148 - 100))" > "$S148/reviewer/gamma"; printf 'auto=%s\nfired=%s\n' "$(( $(date +%s) - 120 ))" "$((E148 - 205))" > "$S148/reviewer/gamma.fire"
  printf 'state=idle\nlast_task=G6\n' > "$S148/executors/gamma"; printf '# Task G6 — x\n\nStatus: %s\n' "$1" > "$R148/task_G6.md"; L148 "$F148"; }
g148r "done"; ok "a task that ended well is reviewed at once"      '[ -e "$T/rf148" ]'
g148r "blocked: x"; ok "… one that came back blocked after the pause" '[ ! -e "$T/rf148" ]'
mkdir -p "$R148/queue"; printf '# Task G7 — x\nx\n\n# end of prompt\n' > "$R148/queue/10_G7.md"; g148r "done"
ok "… and while others are queued, after it too"                 '[ ! -e "$T/rf148" ]'
rm -rf "$R148/queue"; rm -f "$S148/reviewer/gamma" "$S148/reviewer/gamma.fire"; rm -f "$R148"/task_*.md "$R148/REVIEWED" "$S148/executors/gamma" "$T/rf148"
echo "== 3.0.148: an answer that is gone from the file comes back"
ask148() { printf '# Ask\n\n## Q1 · 2027-01-02 · - · open\n**Question:** which sign?\n**Options:** -\n**Risk:** medium\n**Answer:**\n' > "$R148/ASK_DENIZ.md"; }
ask148; cp "$R148/ASK_DENIZ.md" "$T/ask148"; cs asks answer gamma Q1 "$(printf 'the | sign\nsecond line')" > /dev/null; cp "$T/ask148" "$R148/ASK_DENIZ.md"
L148 asks_kept_tend; check "put back, all of it"                 0 '^## Q1 .* · replied$' cat "$R148/ASK_DENIZ.md"
check "… its words"                                              0 'the \| sign' cat "$R148/ASK_DENIZ.md"
check "… said"                                                   0 'ASK-ANSWER-RESTORED project=gamma q=Q1$' cat "$LOGF"
sed 's/which sign/another thing/' "$T/ask148" > "$R148/ASK_DENIZ.md"; L148 asks_kept_tend
check "… not into another question of that number"               0 '^## Q1 .* · open$' cat "$R148/ASK_DENIZ.md"
ask148; cs asks answer gamma Q1 "x" > /dev/null; L148 'asks_reopen gamma Q1 "(x)"' > /dev/null; L148 asks_kept_tend
check "… nor into one the owner opened again"                    0 '^## Q1 .* · open$' cat "$R148/ASK_DENIZ.md"
check "an answer of signs alone is found in a message"           0 '^yes$' L148 'told_in "|" "|" "" && ! told_in "a b" "|" "" && echo yes'
printf 'Q1=5\nQ1.reopened=6\nQ9.reopened=6\n' > "$S148/asks_seen/gamma"
check "a question opened again long ago still says so while it waits" 0 '^Q1$' L148 'asks_reopened gamma'
rm -f "$R148/ASK_DENIZ.md" "$S148/asks_seen/gamma" "$T/ask148" "$R148/BACKLOG.md" "$R148/HANDOFF_reviewer.md"; cs mode gamma interactive > /dev/null
echo "== 3.0.148: a question of a project's first day"
qlog8="$T/log148q"; lg8() { printf '%s t=%s %s\n' 2027-01-02T10:00:00Z "$1" "$2"; }
{ lg8 "$((E148 - 7200))" "PROJECT-ADD project=newq prio=2"; lg8 "$((E148 - 60))" "TASK-DONE project=newq task=N1 status=done took=5"
  lg8 "$((E148 - 90000))" "PROJECT-ADD project=oldq prio=2"; lg8 "$((E148 - 60))" "TASK-DONE project=oldq task=N1 status=done took=5"
  lg8 "$((E148 - 90000))" "PROJECT-ADD project=slowq prio=2"; lg8 "$((E148 - 60))" "TASK-DONE project=slowq task=N1 status=blocked took=5"; } > "$qlog8"
pf8() { L148 "LOG='$qlog8'; project_first $1"; }
ok "its first task done two hours after it was added: still at once" 'pf8 newq'
ok "… the day after, at the question hours"                 '! pf8 oldq'
ok "… at once while none has ended well"                    'pf8 slowq'
rm -f "$qlog8"
echo "== 3.0.148: installing and releasing"
B148="$T/bin148"; mkdir -p "$B148" "$T/inst148"; git -C "$T/inst148" init -q repo; git -C "$T/inst148/repo" -c user.name=t -c user.email=t@t -c commit.gpgsign=false commit -q --allow-empty -m x; git -C "$T/inst148/repo" remote add origin https://example.org/a.git
check "install.sh --from another source over an installation is refused" 1 'is a clone of https://example.org/a.git, not of https://example.org/b.git' env FLARMONY_PLATFORM=linux bash "$ROOT/install.sh" --from https://example.org/b.git --to "$T/inst148/repo"
check "a view without the state folder says so"                  2 'the folder ~/\.flarmony-state is not connected' env FLARMONY_MNT="$T/inst148" bash "$ROOT/bin/flarmony-mnt" lock
rm -rf "$B148" "$T/inst148"
S148T="$S148/selftest"; mkdir -p "$S148T"; printf 'pid=999999\nid=X148\ntarget=.next\npst=never\n' > "$S148T/current"; L148 selftest_tend
check "a self-test the machine went down with has a result"      0 '^RESULT\|interrupted\|1\|-$' cat "$S148T/X148.result"
check "… with what it tested, as the last one"                   0 '^target=\.next$' cat "$S148T/$(head -n 1 "$S148T/last").result"
rm -rf "$S148T"
check "init says a step that did not go in, and ends with it"    1 'INIT NOT DONE in [0-9]+s: see ERROR above' env FLARMONY_PLATFORM=linux bash -c ". '$T/fl-lib148.sh'; plat_app_build() { echo no; return 1; }; cmd_init --no-scheduler --no-agents --app"
echo "== 3.0.148: the questions file needs no permission"
reset; RP148="$HOME/gm/.flarmony-reports"; mkdir -p "$RP148" "$S148"; rm -f "$RP148/ASK_DENIZ.md"
pr148() { printf '## P%s · 2027-01-02 · G9 · open\n**Kind:** %s\n**Value:** %s\n**Why:** x\n**Answer:**\n\n' "$1" "$2" "$3" >> "$RP148/PERMISSIONS.md"; }
printf '# Permissions\n\n' > "$RP148/PERMISSIONS.md"; pr148 1 write "~/gm/.flarmony-reports/ASK_DENIZ.md"; pr148 2 write "$HOME/gm/.flarmony-reports/ASK_DENIZ.md"
cs dispatch > /dev/null 2>&1
check "asked to write into it: refused, with what to do instead"  0 '^\*\*Answer:\*\* Flarmony: never granted \(no permission is needed: ASK_DENIZ\.md is closed to shell commands on purpose; add a question with the Edit tool\)' cat "$RP148/PERMISSIONS.md"
check "… both ways of writing its name"                           0 '^2$' grep -c ' · refused$' "$RP148/PERMISSIONS.md"
ok "… and the owner is asked nothing"                             '[ ! -e "$RP148/ASK_DENIZ.md" ] || ! grep -q "^## Q" "$RP148/ASK_DENIZ.md"'
check "a sandboxed run is told beforehand"                        0 '^ASK_DENIZ\.md is closed to shell commands on purpose .* Edit tool\. That needs no permission' L148 'sandbox_note gamma'
echo "== 3.0.148: GitHub's addresses in one question"
rm -f "$RP148/ASK_DENIZ.md" "$S148/guard/perms/gamma"; printf '# Permissions\n\n' > "$RP148/PERMISSIONS.md"; pr148 1 host api.github.com; pr148 2 host codeload.github.com
cs dispatch > /dev/null 2>&1; cs dispatch > /dev/null 2>&1
check "one question for the two, and the others a download needs"  0 '^1$' grep -c '^## Q' "$RP148/ASK_DENIZ.md"
check "… it names them"                                           0 '`api\.github\.com`.*`github\.com`.*`codeload\.github\.com`.*`release-assets\.githubusercontent\.com`' cat "$RP148/ASK_DENIZ.md"
cs asks answer gamma Q1 "A) Hepsini ver (kalıcı)" > /dev/null 2>&1; cs dispatch > /dev/null 2>&1; cs dispatch > /dev/null 2>&1
check "… one yes gives them"                                      0 'github\.com' L148 'projset_get gamma net'
check "… and settles both requests"                               0 '^2$' grep -c ' · granted$' "$RP148/PERMISSIONS.md"
L148 'kv_set "$STATE/projset/gamma" net ""'; rm -f "$RP148/ASK_DENIZ.md" "$RP148/PERMISSIONS.md" "$S148/guard/perms/gamma"
reset
