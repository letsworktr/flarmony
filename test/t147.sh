# shellcheck shell=bash disable=SC2088,SC2034,SC2154,SC2016,SC1090,SC2012
# 3.0.147: the app's parts of the hunt (16 to 25): what the app is told, and what it asks for. Sourced by run_tests.sh.
sed -n -e "s|^ROOT=.*|ROOT='$ROOT'|" -e "s|^SELF=.*|SELF='$CS'|" -e '1,/^# -* main$/p' "$CS" > "$T/fl-lib147.sh"
L147() { bash -c ". '$T/fl-lib147.sh'; $1" _ "${2:-}" "${3:-}" "${4:-}"; }
echo "== 3.0.147: what cannot be read is said"
reset; G147="$HOME/gm/.flarmony-reports"; S147="$FLARMONY_STATE_DIR"; mkdir -p "$G147/queue" "$S147"
if [ "$(id -u)" != 0 ]; then
  chmod 000 "$FLARMONY_CONF_DIR/projects.conf"
  check "a project list that cannot be read is not an empty one"  0 '^E\|unreadable$' cs project list
  chmod 644 "$FLARMONY_CONF_DIR/projects.conf"
  cs task start gamma L1 > /dev/null; chmod 000 "$LOGF"
  check "… nor is the log"                                        0 '^E\|unreadable$' cs events 5
  chmod 644 "$LOGF"; cs task "done" gamma L1 > /dev/null
  printf '# Ask\n\n## Q1 · 2027-01-02 · L1 · open\n**Question:** x\n' > "$G147/ASK_DENIZ.md"; chmod 600 "$G147"
  check "a reports folder that may not be entered: not \"no question\"" 0 '^E\|gamma\|unreadable$' cs asks full gamma
  chmod 700 "$G147"
  check "… and again when it may"                                 0 '^A\|gamma\|Q1\|' cs asks full gamma
  rm -f "$G147/ASK_DENIZ.md"
fi
echo "== 3.0.147: why it waits"
cs budget stop > /dev/null; printf '# Task L2 — x\nhello\n\n# end of prompt\n' > "$G147/next_prompt.md"
check "the owner's hold is theirs"                               0 '^PAUSED reason=budget-stop by=owner ' at "$DAY" tick gamma
cs budget normal > /dev/null; rm -f "$G147/next_prompt.md"
cs project gate gamma --set "exit 3" > /dev/null
rm -f "$S147/tasks/gamma.last"; printf "# Task L2\n\nStatus: done\n" > "$G147/task_L2.md"; echo L2 > "$G147/REVIEWED"
printf 'state=idle\nlast_task=L2\nlast_status=done\nlast_done_at=100\ngate_task=L2\ngate_at=100\ngate_result=fail\n' > "$S147/executors/gamma"
printf '# Task L3 — x\nhello\n\n# end of prompt\n' > "$G147/queue/10_L3.md"
check "tests that failed are not \"running\""                    0 'reason=gate result=fail' at "$DAY" tick gamma
cs project gate gamma --clear > /dev/null; rm -f "$G147/queue/10_L3.md"
printf '# Task L4 — half\n' > "$G147/next_prompt.md"; printf '# Task L5 — y\nhello\n\n# end of prompt\n' > "$G147/queue/10_L5.md"
check "next_prompt.md being written is before the queue"         0 '^W\|gamma\|L4\|writing\|1\|.*\|1$' cs work gamma
check "… a queued one is not"                                    0 '^W\|gamma\|L5\|queued\|2\|([^|]*\|){6}[^|]*$' cs work gamma
rm -f "$G147/next_prompt.md" "$G147/queue/10_L5.md"
check "a folder that is not there is not shut"                   1 '' L147 'dir_shut "$1"' "$T/none/a/b"
check "the first review leaves its handoff for last"             0 'only when step 4 is done' cat "$ROOT/rollout/reviewer_setup_prompt.md"
echo "== 3.0.147: what a card says it waits for"
printf 'state=idle\nlast_task=L2\nlast_status=done\nlast_done_at=100\n' > "$S147/executors/gamma"; printf '# Task L6 — x\nhello\n\n# end of prompt\n' > "$G147/next_prompt.md"
cs mode gamma headless > /dev/null; cs halt > /dev/null
check "everything stopped: not \"within minutes\""               0 '^st\|gamma\|queued\|1\|halt$' at "$DAY" brief
cs resume > /dev/null; cs project set gamma dryrun on > /dev/null
check "… nor in a trial"                                         0 '^st\|gamma\|queued\|1\|dryrun$' at "$DAY" brief
cs project set gamma dryrun off > /dev/null
printf '# Task L6 — x\nWhen: night\nhello\n\n# end of prompt\n' > "$G147/next_prompt.md"
check "… nor by day for one marked for the night"                0 '^st\|gamma\|queued\|1\|night$' at "$DAY" brief
cs project set gamma executor codex > /dev/null 2>&1; printf 'until=%s\nsince=1\n' "$(( DAY + 3600 ))" > "$S147/usage_hold.codex"
check "Codex's limit is used up: said too"                       0 "^att\\|orange\\|limit\\|-\\|$(( DAY + 3600 ))\\|codex\$" at "$DAY" brief
rm -f "$S147/usage_hold.codex"; cs project set gamma executor claude > /dev/null 2>&1
rm -f "$G147/next_prompt.md"; cs mode gamma interactive > /dev/null
cs project set gamma title "qrdump" > "$T/t147" 2>&1; cs project set gamma title "Bahçe" > /dev/null
mkdir -p "$HOME/bah147"
check "a name another project shows by its id is taken"          0 'zaten bu adla görünüyor: qrdump \(qrdump\)' cat "$T/t147"
cs project set gamma title "bahce147" > /dev/null
check "… and an id that is another one's shown name"             2 'zaten bu adla görünüyor: bahce147 \(gamma\)' cs project add bahce147 --path "$HOME/bah147"
cs project set gamma title - > /dev/null
echo "== 3.0.147: a folder with an earlier installation's prompts"
I147="$HOME/imp147"; mkdir -p "$I147/.flarmony-reports/queue"; printf '# Task Z1 — old\nx\n\n# end of prompt\n' | tee "$I147/.flarmony-reports/next_prompt.md" > "$I147/.flarmony-reports/queue/10_Z2.md"
cp "$FLARMONY_CONF_DIR/policy.conf" "$T/pol147i"; printf '\nAUTO_SETUP=on\n' >> "$FLARMONY_CONF_DIR/policy.conf"
FLARMONY_CLAUDE=/nonexistent cs project add imp147 --path "$I147" > /dev/null 2>&1
ok "its prompts are put aside, none starts by itself"            '[ ! -e "$I147/.flarmony-reports/next_prompt.md" ] && [ -f "$I147/.flarmony-reports/queue/imported/next_prompt.md" ] && [ -f "$I147/.flarmony-reports/queue/imported/10_Z2.md" ]'
check "… said"                                                   0 'PROJECT-SETUP project=imp147 .* imported=2 ' cat "$LOGF"
check "the first review is told of them"                         0 'R/queue/imported' cat "$ROOT/rollout/reviewer_setup_prompt.md"
printf 'state=idle\n' > "$S147/executors/imp147"; printf '# Task Z3 — x\nx\n\n# end of prompt\n' > "$I147/.flarmony-reports/next_prompt.md"
FLARMONY_CLAUDE=/nonexistent cs project setup imp147 > /dev/null 2>&1
ok "one that has worked here keeps its own"                      '[ -f "$I147/.flarmony-reports/next_prompt.md" ]'
cp "$T/pol147i" "$FLARMONY_CONF_DIR/policy.conf"; cs project rm imp147 > /dev/null 2>&1; echo x > "$HOME/file147"
check "a file is no project to add"                              2 'adında bir dosya var' cs project new file147
mkdir -p "$HOME/two147" "$HOME/Documents/in147"; ln -s "$HOME/gm/.flarmony-reports" "$HOME/two147/.flarmony-reports"
check "another project's reports folder, by a link, is refused"  2 'reports folder of the project gamma' cs project add two147 --path "$HOME/two147"
ln -s "$HOME/Documents/in147" "$HOME/link147"
check "a link to a folder macOS guards is that folder"           0 '^yes$' L147 'mac_folder_guarded "$1" && echo yes' "$HOME/link147"
check "… the home folder's own are not"                          1 '' L147 'mac_folder_guarded "$1" && echo yes' "$HOME/two147"
rm -f "$HOME/link147"; rm -rf "$HOME/two147" "$HOME/Documents/in147"
check "brief: where a new project's folder is made"              0 "^cfg\\|new_dir\\|$HOME$" cs brief
check "… NEW_PROJECT_DIR's"                                      0 '^/data/x$' env NEW_PROJECT_DIR=/data/x bash -c ". '$T/fl-lib147.sh'; NEW_PROJECT_DIR=/data/x; new_project_dir"
check "the average wait says of how many answers it is"          0 '^F\|gamma\|.*\|[0-9]+$' cs stats --records
echo "== 3.0.147: what a tool needs outside the project, in one question"
PF147="$G147/PERMISSIONS.md"; FS147=/opt/sdk147/flutter; FL147="$FS147/bin/cache"; cs project set gamma sandbox on > /dev/null
pe147() { printf '## %s · 2027-01-02 · G90 · open\n**Kind:** %s\n**Value:** %s\n**Why:** x\n**Answer:**\n' "$1" "$2" "$3"; }
q147() { sed -n "s/^## $1 .* · asked-\(Q[0-9]*\)\$/\1/p" "$PF147"; }
none147() { for o in outside net nosandbox; do cs project set gamma $o off > /dev/null; done; sed -i.bak '/^allowcmd=/d' "$S147/projset/gamma"; rm -f "$S147/projset/gamma.bak"; }
{ echo "# Permissions"; pe147 P1 write "$FL147"; pe147 P2 write '~/.dart-tool'; } > "$PF147"
L147 perms_tend; QA147="$(q147 P1)"
check "a Flutter project's first request asks for all Flutter needs" 0 '^\*\*Question:\*\* İzin \(P1\): gamma flutter kullanabilmek için `.*/flutter/bin/cache`, `~/\.dart-tool` klasörlerine yazabilsin, `pub\.dev` adresine bağlanabilsin, sandbox dışında `flutter pub get`, `/opt/sdk147/flutter/bin/flutter pub get` çalıştırabilsin\. Verilsin mi\?' cat "$G147/ASK_DENIZ.md"
check "… said in the log"                                        0 "PERMISSION-ASKED project=gamma p=P1 kind=write q=$QA147 task=G90 tool=flutter" cat "$LOGF"
check "… another of them waits for the same answer"              0 '^1$' grep -c 'PERMISSION-ASKED ' "$LOGF"
ok "… nothing is given before it"                                '! grep -q "^outside=.\|^net=.\|^nosandbox=." "$S147/projset/gamma"'
cs asks answer gamma "$QA147" "A) Hepsini ver (kalıcı)" > /dev/null; L147 perms_tend
check "one yes gives the folders"                                0 "^outside=$FL147:~/\\.dart-tool$" cat "$S147/projset/gamma"
check "… the host"                                               0 '^net=pub\.dev$' cat "$S147/projset/gamma"
check "… and the commands"                                       0 "^nosandbox=flutter pub get,$FS147/bin/flutter pub get$" cat "$S147/projset/gamma"
absent "… they are the tool's: no other project is kept from them" "flutter/bin/cache|dart-tool" L147 'for p in $(proj_names); do [ "$p" = gamma ] || other_dirs "$p"; done'
L147 perms_tend; check "… the second request is settled by it"   0 '^## P2 .* · granted$' cat "$PF147"
pe147 P3 write "$FL147/artifacts" >> "$PF147"; L147 perms_tend
check "… nothing of it is asked again"                           0 '^## P3 .* · granted$' cat "$PF147"
none147; cs project set "$(cs project list | awk -F'|' '$1 == "P" && $2 != "gamma" { print $2; exit }')" outside "$FL147" > /dev/null
pe147 P4 host pub.dev >> "$PF147"; L147 perms_tend; QB147="$(q147 P4)"
check "… where it is installed: as another project was given it"  0 "İzin \\(P4\\): gamma flutter kullanabilmek için \`$FL147\`, " cat "$G147/ASK_DENIZ.md"
sed -i.bak "s/^\(\*\*Question:\*\* İzin (P4).*\)\`~\/\.dart-tool\`/\1\`~\/x\`/" "$G147/ASK_DENIZ.md"; rm -f "$G147/ASK_DENIZ.md.bak"
cs asks answer gamma "$QB147" "A" > /dev/null; L147 perms_tend
check "only what the owner read is given"                        0 "^outside=$FL147$" cat "$S147/projset/gamma"
none147; pe147 P5 command 'flutter pub get' >> "$PF147"; L147 perms_tend; cs asks answer gamma "$(q147 P5)" "B" > /dev/null; L147 perms_tend
ok "a no gives none of them"                                     '! grep -q "^outside=.\|^net=.\|^nosandbox=." "$S147/projset/gamma"'
pe147 P6 host other.example.org >> "$PF147"; pe147 P7 command 'flutter build macos *' >> "$PF147"; L147 perms_tend
check "anything else is asked as before"                         0 'İzin \(P6\): gamma bu çalışmalarda `other\.example\.org` adresine bağlanabilsin\. Verilsin mi\?' cat "$G147/ASK_DENIZ.md"
check "… another Flutter command too"                            0 'İzin \(P7\): gamma `flutter build macos \*` komutu sandbox dışında çalışabilsin\. Verilsin mi\?' cat "$G147/ASK_DENIZ.md"
cs project set "$(cs project list | awk -F'|' '$1 == "P" && $2 != "gamma" { print $2; exit }')" outside off > /dev/null
cs project set gamma sandbox off > /dev/null; rm -rf "$PF147" "$G147/ASK_DENIZ.md"
check "a run is told which folder an Xcode build needs"          0 'An Xcode build .* ask for the whole folder `getconf DARWIN_USER_TEMP_DIR` prints' L147 'sandbox_note gamma'
check "… and how a heavy one leaves the sandbox"                 0 'flarmony acquire, the bare command, flarmony release' L147 'sandbox_note gamma'
echo "== 3.0.147: an answer starts the reviewer at once, however soon after its last run"
reset; G147="$HOME/gm/.flarmony-reports"; S147="$FLARMONY_STATE_DIR"; W147="$S147/reviewer/gamma"; mkdir -p "$G147" "$S147/reviewer" "$S147/projset"
printf 'agent=claude\nrunner=local\n' > "$S147/projset/gamma"; cs mode gamma headless > /dev/null; printf '# b\n' > "$G147/BACKLOG.md"; : > "$G147/HANDOFF_reviewer.md"
ask147() { printf '# Ask\n\n## Q1 · 2027-01-02 · - · replied\n**Question:** x\n**Options:** -\n**Risk:** medium\n**Answer:** evet\n\n## Q2 · 2027-01-02 · - · %s\n**Question:** y\n**Options:** -\n**Risk:** medium\n**Answer:** %s\n' "$1" "$2" > "$G147/ASK_DENIZ.md"; }
N147="$(date +%s)"; ask147 open ''
printf 'started=%s\nended=%s\nhad=- Q1 \n' "$((N147 - 100))" "$((N147 - 45))" > "$W147"; printf 'auto=%s\nauto_had=Q1 \n' "$((N147 - 105))" > "$W147.fire"
F147='reviewer_fire() { echo "$1" >> "'"$T"'/rf147"; }; review_tend gamma'; L147 "$F147"
ok "what the run before had does not start another"              '[ ! -e "$T/rf147" ]'
ask147 replied 'A'; printf 'fired=%s\n' "$((N147 - 5))" >> "$W147.fire"; L147 "$F147"
ok "one that is on its way already will have the answer"        '[ ! -e "$T/rf147" ]'
sed -i.b "s/^fired=.*/fired=$((N147 - 106))/" "$W147.fire"; rm -f "$W147.fire.b"; L147 "$F147"
check "an answer 45 s after a run starts the next one"           0 '^gamma$' cat "$T/rf147"
L147 "$F147"; check "… once"                                     0 '^1$' grep -c gamma "$T/rf147"
rm -f "$W147" "$W147.fire" "$T/rf147" "$G147/ASK_DENIZ.md" "$G147/HANDOFF_reviewer.md" "$G147/BACKLOG.md"; cs mode gamma interactive > /dev/null; rm -f "$S147/projset/gamma"
