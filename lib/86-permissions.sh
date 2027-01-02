# shellcheck shell=bash
# Part of flarmony (sourced by bin/flarmony; see its header). permissions.

# ---- sandbox permissions (3.0.22, the owner 27 Nov: "let it get stuck and ask; I grant them one by one, once granted it
# does not ask again; ask me for the permissions, and make sure none is asked for wrongly").
# A sandboxed run that cannot do a step writes a request into <reports>/PERMISSIONS.md and ends blocked, never waits:
#   ## P<n> · <YYYY-MM-DD> · <task> · open
#   **Kind:** write | host | command
#   **Value:** <one folder (absolute or ~/…) | one host | one command pattern>
#   **Why:** <Turkish, for the owner>
#   **Answer:**
# perms_tend (dispatch, on the Mac) checks each open one: a request that may never be granted is refused at once
# (another project, the home folder, Flarmony's files, "*", a shell or interpreter), one already granted is closed,
# any other becomes a question to the owner (ASK_<OWNER>.md, by Flarmony, with a **Permission:** line). Their answer through
# the app or their chat (never one written by a run: ASK-ANSWERED via=app|chat) grants it into the project's settings
# for good (project set outside|net|nosandbox, and allowcmd for a command the guard's deny list names) or refuses it.
# States: open → asked (Q<n>) → granted | denied; refused; the reviewer marks a granted one "done" once it queued the
# blocked task again.

perms_file() { printf '%s/PERMISSIONS.md' "$(reports_dir "$1")"; }

perm_state() {  # perm_state <project> <P<n>> <new state> [<answer line>]: the heading's last word, and the answer. 1 when it
  # could not be written (said in the log): the caller confirms nothing and the next dispatch tries again (3.0.139)
  local f tmp; f="$(perms_file "$1")"; [ -f "$f" ] || return 1
  tmp="$(dirname "$f")/.PERMISSIONS.md.tmp.$$"
  if file_lock "$f"; then
    if awk -v id="$2" -v st="$3" -v ans="${4:-}" '
    /^## P[0-9]+ / { cur = ($2 == id) }
    cur && /^## P[0-9]+ / { sub(/[^ ]+$/, st) }
    cur && /^\*\*Answer:\*\*/ && ans != "" { $0 = "**Answer:** " ans }
    { print }' "$f" > "$tmp" && mv "$tmp" "$f"; then file_unlock "$f"; return 0; fi
    rm -f "$tmp"; file_unlock "$f"
  fi
  log_ev STATE-WRITE-FAILED "file=$(clean "$f") key=permission project=$1 pending=1 p=$(clean "$2")"
  return 1
}

# What was asked and what the owner answered are kept together where no run can write (3.0.146: $STATE/guard is closed to
# one): a question or a request changed after they answered gave another permission than the one they saw, and the log a
# Codex run can write was their word. Q12.ask=P1|write|~/x   Q12.ans=<time>|app or chat|<their words>; gone once applied.
perm_rec_file() { printf '%s/guard/perms/%s' "$STATE" "$1"; }
perm_rec_answer() {  # perm_rec_answer <project> <Qn> <via> <text>: the owner answered it (empty: open again). Only a question of a
  # permission is kept; fails when it could not be
  local f; f="$(perm_rec_file "$1")"
  [ -f "$f" ] && [ -n "$(kv_get "$f" "$2.ask" 2> /dev/null)" ] || return 0
  kv_set "$f" "$2.ans" "${4:+$(now)|$3|$4}"
}
perm_rec_asked() {  # perm_rec_asked <project> <P1|write|~/x>: the question that asks for it and still waits
  local q
  q="$(V="$2" awk '{ i = index($0, ".ask="); if (i > 1 && substr($0, i + 5) == ENVIRON["V"]) q = substr($0, 1, i - 1) } END { print q }' "$(perm_rec_file "$1")" 2> /dev/null)"
  [ -n "$q" ] || return 1
  case "$(ask_kind "$1" "$q")" in open\|*|replied\|*) echo "$q" ;; *) return 1 ;; esac
}
perm_question_line() {  # perm_question_line <project> <Qn> <field>: that line of the question, without its name
  awk -v q="$2" -v k="**$3:**" '/^## Q[0-9]+ / { c = ($2 == q) } c && index($0, k) == 1 { s = substr($0, length(k) + 1); sub(/^[ \t]*/, "", s); sub(/[ \t\r]*$/, "", s); print s; exit }' "$(reports_dir "$1")/$ASK_FILE" 2> /dev/null
}
perm_ids_once() {  # perm_ids_once <project>: two open requests with one number: the later gets the next free one (3.0.146: one
  # answer gave both)
  local f tmp; f="$(perms_file "$1")"
  awk '/^## P[0-9]+ / { if (n[$2]++) d = 1 } END { exit !d }' "$f" 2> /dev/null || return 0
  tmp="$(dirname "$f")/.PERMISSIONS.md.tmp.$$"
  file_lock "$f" || return 0
  awk 'NR == FNR { if ($0 ~ /^## P[0-9]+ /) { i = substr($2, 2) + 0; if (i > m) m = i }; next }
    /^## P[0-9]+ / { if (seen[$2]++ && $NF ~ /^open\r?$/) { id = "P" (++m); seen[id] = 1; sub(/^## P[0-9]+/, "## " id) } }
    { print }' "$f" "$f" > "$tmp" && mv "$tmp" "$f"
  rm -f "$tmp"
  file_unlock "$f"
}
perm_yes_no() {  # perm_yes_no <the owner's words>: yes | no | nothing when they name no choice. A or B as the app writes them
  # ("A) Ver (kalıcı)…"), or their own words, each a whole word (3.0.146: "onaylamıyorum" began as "onay" and granted);
  # a condition or a question back ("ver ama …", "neden?") and anything else change nothing (3.0.140)
  local a; a="$(ask_fold "$1")"
  local neg='verme([^a-z]|yin|yecegim|m([^a-z]|$)|$)|vermiyor|vermem|vermek istemi|onaylama([^a-z]|yin|m([^a-z]|$)|$)|onaylamiyor|onay yok|hayir|olmaz|istemiyor|istemem|reddet|reddedi|iptal|kabul etmi|gerek yok|do not|don.t|deny|denied|refuse|never|cancel'
  if printf '%s' "$a" | grep -Eq '(^|[^a-z0-9])(ama|fakat|ancak|sadece|yalniz|yalnizca|sartiyla|eger|but|only|if|unless|provided)([^a-z0-9]|$)|\?'; then return 0; fi
  # … and so is a yes for once or for now: what is given here stays (3.0.148: "yes, just this once" gave it for good)
  if printf '%s' "$a" | grep -Eq '(^|[^a-z0-9])((bu|bir|tek) *(sefer|kere|kez)[a-z]*|seferlik|kerelik|simdilik|gecici[a-z]*|bugun[a-z]*|once|just|now|temporar[a-z]*|today|until|(this|one) time)([^a-z0-9]|$)'; then return 0; fi
  if printf '%s' "$a" | grep -Eq "^[[:space:]]*(b([).:,]|[[:space:]]|\$)|no([[:space:].,!]|\$)|$neg)"; then echo no
  elif printf '%s' "$a" | grep -Eq '^[[:space:]]*(a|ver|verdim|veriyorum|verildi|verilsin|verebilirsin|evet|ok|okey|okay|tamam|tamamdir|onay|onayla|onayladim|onayliyorum|onaylandi|yes|grant|granted|approve|approved|sure)([^a-z0-9]|$)' \
       && ! printf '%s' "$a" | grep -Eq "(^|[^a-z0-9])(degil|yok|not|no)([^a-z0-9]|\$)|$neg"; then echo yes; fi
}

perm_entries() {  # perm_entries <project>: id|date|task|state|kind|value, one line each
  sed $'s/\r$//' "$(perms_file "$1")" 2> /dev/null | awk '
    function flush() { if (id != "") print id "|" d "|" t "|" st "|" k "|" v; id = "" }
    /^## P[0-9]+ / { flush(); n = split($0, a, / · /); id = a[1]; sub(/^## /, "", id); d = a[2]; t = a[3]; st = a[n]; k = ""; v = "" ; next }
    /^\*\*Kind:\*\*/ { k = $0; sub(/^\*\*Kind:\*\*[ \t]*/, "", k); sub(/[ \t]+$/, "", k) }
    /^\*\*Value:\*\*/ { v = $0; sub(/^\*\*Value:\*\*[ \t]*/, "", v); sub(/[ \t]+$/, "", v); gsub(/^`|`$/, "", v) }
    END { flush() }'
}

perm_why_not() {  # perm_why_not <project> <kind> <value>: why it may never be granted, else nothing
  local p="$1" k="$2" v="$3" a o op c0
  case "$k" in
    write)
      # shellcheck disable=SC2088  # a literal ~/ as the request wrote it
      case "$v" in /*|"~/"*) ;; *) echo "a folder is absolute or starts with ~/"; return 0 ;; esac
      # the list of a project's folders is split at ":" (3.0.146: "Build:Cache" gave "Build")
      case "$v" in *[:\|]*) echo "a folder whose name has a : or a |: give it another name first"; return 0 ;; esac
      a="$(norm_path "$(outside_abs "$v")" /)"
      # inside the project a run writes already; what is closed there is closed on purpose, and stays so whatever is granted
      # (3.0.148: five projects asked their owner to let them write into the questions file, and the yes changed nothing)
      o="$(norm_path "$(reports_dir "$p")/$ASK_FILE" /)"; op="$(cd "$(proj_path "$p")" 2> /dev/null && pwd -P)"
      if [ "$(fold_case "$a")" = "$(fold_case "$o")" ] || { [ "$(fold_case "${a##*/}")" = "$(fold_case "$ASK_FILE")" ] && { under "$a" "$(proj_path "$p")" || under "$a" "${op:-/-}"; }; }; then
        echo "no permission is needed: $ASK_FILE is closed to shell commands on purpose; add a question with the Edit tool"; return 0
      fi
      case "$a" in /|/Users|/home|/System*|/usr|/bin|/sbin|/etc|/private/etc) echo "a system folder"; return 0 ;; esac
      [ "${a%/}" = "${HOME%/}" ] && { echo "the whole home folder"; return 0; }
      for o in "$HOME/.ssh" "$HOME/.gnupg" "$HOME/.aws" "$HOME/.config/gh" "$HOME/.claude" "$HOME/Library/Keychains"; do
        under "$a" "$o" && { echo "a folder of keys or of $OWNER_NAME's own setup ($o)"; return 0; }
      done
      for o in "$ROOT" "$STATE" "$CONF_DIR"; do
        { under "$a" "$o" || under "$o" "$a"; } && { echo "Flarmony's own files"; return 0; }
      done
      while IFS='|' read -r o op; do
        [ -n "$op" ] || continue
        { under "$a" "$op" || under "$op" "$a"; } && { echo "a folder of another project ($o)"; return 0; }
      done <<EOF_PW
$(other_dirs "$p")
EOF_PW
      ;;
    host)
      printf '%s' "$v" | grep -Eq '^(\*\.)?[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$' || { echo "one host name (or *.domain.tld)"; return 0; }
      case "$v" in "*."*.*) ;; "*."*) echo "a whole top-level domain"; return 0 ;; esac ;;
    command)
      printf '%s' "$v" | grep -Eq '^[A-Za-z0-9._/-]+( [A-Za-z0-9._:/@=~-]+)*( \*)?$' || { echo "one command, its fixed words, and at most a final \" *\""; return 0; }
      case "${v%% *}" in *[*?]*) echo "a pattern in the command's name"; return 0 ;; esac
      # a script the project's runs can change (3.0.23): it would run whatever a run wrote into it, outside the sandbox
      case "${v%% *}" in
        */*)
          a="$(norm_path "$(outside_abs "${v%% *}")" "$(proj_path "$p")")"
          for o in "$(proj_path "$p")" "$STATE" "${TMPDIR:-/tmp}" $(plat_tmp_dirs); do
            under "$a" "${o%/}" && { echo "a script this project's runs can change: it would run anything"; return 0; }
          done
          outside_ok "$p" "$a" && { echo "a script this project's runs can change: it would run anything"; return 0; } ;;
      esac
      # the lists are data (rollout/permission_rules.txt), read by the command's own name (3.0.23: /bin/bash is bash)
      c0="${v%% *}"; c0="${c0##*/}"
      case " $(sed -n 's/^runs //p' "$ROOT/rollout/permission_rules.txt" 2>/dev/null) " in
        *" $c0 "*) echo "$c0 runs anything: name the tool itself"; return 0 ;;
      esac
      # a wide command only with fixed words (3.0.23: "rm -rf *" and "launchctl bootstrap *" were let through)
      case "$v" in
        *" *")
          case " $(sed -n 's/^wide //p' "$ROOT/rollout/permission_rules.txt" 2>/dev/null) " in
            *" $c0 "*) echo "$c0 only with its sub-command and fixed arguments, no \"*\""; return 0 ;;
          esac ;;
      esac ;;
    *) echo "kind is write, host or command"; return 0 ;;
  esac
  return 0
}

perm_not_denied() {  # perm_not_denied <project> <command>: no rule of the guard's list stops it here (3.0.148: outside the sandbox, and
  # still stopped there: "already granted", and the task came back blocked)
  case "$(guard_decide "$1" Bash "${2% \*}" "$(proj_path "$1")")" in *"matches a rule in rollout/"*) return 1 ;; esac
  return 0
}
perm_has() {  # perm_has <project> <kind> <value>: already granted
  local k="$2" v="$3" d rest pat
  case "$k" in
    write) outside_ok "$1" "$(norm_path "$(outside_abs "$v")" /)" ;;
    host) rest=",$(projset_get "$1" net),"; case "$rest" in *",$v,"*) return 0 ;; esac; return 1 ;;
    command)
      rest=",$(projset_get "$1" nosandbox),"; case "$rest" in *",$v,"*) perm_not_denied "$1" "$v"; return ;; esac
      # a pattern there covers it (3.0.28: S51 asked for "git push origin bekleyen/S50" under "git push *": its call
      # had a form that keeps a command in the sandbox, which sandbox_note now tells)
      rest="$(projset_get "$1" nosandbox)"; [ -z "$rest" ] || rest="$rest,"
      while [ -n "$rest" ]; do
        pat="${rest%%,*}"; rest="${rest#*,}"; [ -n "$pat" ] || continue
        set -f
        # shellcheck disable=SC2254  # the pattern the owner granted
        case "$v" in $pat) set +f; perm_not_denied "$1" "$v"; return ;; esac
        set +f
      done
      return 1 ;;
    *) return 1 ;;
  esac
}

perm_grant() {  # perm_grant <project> <kind> <value>: into the project's settings, for good
  local p="$1" k="$2" v="$3" f c a
  f="$(projset_file "$p")"; mkdir -p "$STATE/projset"
  case "$k" in
    write) c="$(projset_get "$p" outside)"; kv_set "$f" outside "${c:+$c:}$v" ;;
    host) c="$(projset_get "$p" net)"; kv_set "$f" net "${c:+$c,}$v" ;;
    command)
      # a command the guard's own deny list names (launchctl for a project's launchd job): that pattern only, this
      # project only (allowcmd, read in guard_decide before the deny list)
      c="$(projset_get "$p" nosandbox)"; a="$(projset_get "$p" allowcmd)"
      case ",$c," in *",$v,"*) ;; *) c="${c:+$c,}$v" ;; esac
      kv_set "$f" nosandbox "$c" allowcmd "${a:+$a,}$v" ;;   # both or neither (3.0.146)
  esac
}

# ---- what a tool needs, asked once (3.0.147): rollout/tool_permissions.txt
perm_same() {  # perm_same <tool> <kind> <the tool's value> <the asked value>: the same thing, or a folder in or around it
  local a v="$3"
  a="$4"; [ "$2" != write ] || a="$(norm_path "$(outside_abs "$4")" /)"
  case "$v" in
    "<sdk>"*) v="/$1${v#"<sdk>"}"
      if [ "$2" = write ]; then case "$a/" in *"$v/"*) return 0 ;; esac; else case "$a" in *"$v") return 0 ;; esac; fi
      return 1 ;;
  esac
  [ "$2" = write ] || { [ "$v" = "$a" ]; return; }
  v="$(outside_abs "$v")"; under "$a" "$v" || under "$v" "$a"
}
perm_tool_shared() {  # perm_tool_shared <an allowed outside folder>: a tool's own, shared by every project, not a project's data
  local t k v
  while read -r t k v; do
    [ "$k" = write ] || continue
    case "$v" in
      "<sdk>"*) case "$1" in *"/$t${v#"<sdk>"}") return 0 ;; esac ;;
      *) [ "$(outside_abs "$1")" = "$(outside_abs "$v")" ] && return 0 ;;
    esac
  done 2> /dev/null < "$ROOT/rollout/tool_permissions.txt"
  return 1
}
perm_tool_sdk() {  # perm_tool_sdk <tool> <the asked value>: where the tool is, by what was asked or what a project was given; else nothing
  local d p
  {
    printf '%s\n' "$2"
    for p in $(proj_names); do projset_get "$p" outside; echo; projset_get "$p" nosandbox; echo; done | tr ':,' '[\n*]'
  } | while IFS= read -r d; do
    d="$(outside_abs "$d")"
    case "$d" in /*"/$1/bin/"*) printf '%s/%s' "${d%%"/$1/bin/"*}" "$1"; break ;; esac
  done
}
perm_tool_rest() {  # perm_tool_rest <project> <kind> <value>: what else the tool needs that this is for, "tool|kind|value" a line
  local f="$ROOT/rollout/tool_permissions.txt" t k v tool="" sdk
  [ -r "$f" ] || return 0
  while read -r t k v; do
    case "$t" in ""|"#"*) continue ;; esac
    if [ "$k" = "$2" ] && perm_same "$t" "$k" "$v" "$3"; then tool="$t"; break; fi
  done < "$f"
  [ -n "$tool" ] || return 0
  sdk="$(perm_tool_sdk "$tool" "$3")"
  while read -r t k v; do
    [ "$t" = "$tool" ] || continue
    case "$v" in "<sdk>"*) [ -n "$sdk" ] || continue; v="$sdk${v#"<sdk>"}" ;; esac
    case "$v" in *";"*) continue ;; esac
    if [ "$k" = "$2" ]; then   # the one asked for
      [ "$v" = "$3" ] && continue
      [ "$k" = write ] && under "$(outside_abs "$v")" "$(norm_path "$(outside_abs "$3")" /)" && continue
    fi
    perm_has "$1" "$k" "$v" && continue
    [ -z "$(perm_why_not "$1" "$k" "$v")" ] && printf '%s|%s|%s\n' "$tool" "$k" "$v"
  done < "$f"
  return 0
}
perm_tool_waits() {  # perm_tool_waits <project> <kind> <value>: a question that still waits names it among a tool's
  local l q it rest
  while IFS= read -r l; do
    [ -n "$l" ] || continue
    q="${l%%.rest=*}"; rest="${l#*.rest=};"
    case "$(ask_kind "$1" "$q")" in open\|*|replied\|*) ;; *) continue ;; esac
    while [ -n "$rest" ]; do
      it="${rest%%;*}"; rest="${rest#*;}"
      [ "${it%%|*}" = "$2" ] || continue
      if [ "$2" = write ]; then under "$(norm_path "$(outside_abs "$3")" /)" "$(outside_abs "${it#*|}")" && return 0
      elif [ "${it#*|}" = "$3" ]; then return 0; fi
    done
  done <<EOF_TW
$(grep '^Q[0-9]*\.rest=.' "$(perm_rec_file "$1")" 2> /dev/null)
EOF_TW
  return 1
}
perm_tool_text() {  # perm_tool_text <tool> <kind> <value> <"kind|value" lines>: what the one question asks for
  local w="" h="" c="" k v
  while IFS='|' read -r k v; do
    case "$k" in write) w="$w${w:+, }\`$v\`" ;; host) h="$h${h:+, }\`$v\`" ;; command) c="$c${c:+, }\`$v\`" ;; esac
  done <<EOF_TT
$2|$3
$4
EOF_TT
  printf '%s' "$(tl "$1 kullanabilmek için" "for $1:")"
  case "$w" in "") ;; *"\`, \`"*) printf ' %s' "$(tl "$w klasörlerine yazabilsin" "may write in the folders $w")" ;; *) printf ' %s' "$(tl "$w klasörüne yazabilsin" "may write in the folder $w")" ;; esac
  case "$h" in "") ;; *"\`, \`"*) printf '%s %s' "${w:+,}" "$(tl "$h adreslerine bağlanabilsin" "may connect to $h")" ;; *) printf '%s %s' "${w:+,}" "$(tl "$h adresine bağlanabilsin" "may connect to $h")" ;; esac
  [ -z "$c" ] || printf '%s %s' "${w:+,}" "$(tl "sandbox dışında $c çalıştırabilsin" "may run $c outside the sandbox")"
}
perm_tool_grant() {  # perm_tool_grant <project> <Qn>: the rest of what that question named, now the owner said yes; 1 when one could not be kept
  local rest it k v said
  rest="$(kv_get "$(perm_rec_file "$1")" "$2.rest" 2> /dev/null)"; [ -n "$rest" ] || return 0
  said="$(perm_question_line "$1" "$2" Question)"; rest="$rest;"
  while [ -n "$rest" ]; do
    it="${rest%%;*}"; rest="${rest#*;}"; k="${it%%|*}"; v="${it#*|}"
    case "$said" in *"\`$v\`"*) ;; *) continue ;; esac   # only what they read
    perm_has "$1" "$k" "$v" && continue
    [ -z "$(perm_why_not "$1" "$k" "$v")" ] || continue
    perm_grant "$1" "$k" "$v" || return 1
  done
}

perms_tend() {  # perms_tend: new requests checked and asked, the owner's answers applied (dispatch, on the Mac)
  local p id d t st k v why q a via ans rf r more tool
  [ -z "${FLARMONY_MOUNT_ROOT:-}" ] || return 0
  for p in $(proj_names); do
    [ -f "$(perms_file "$p")" ] || continue
    perm_ids_once "$p"; rf="$(perm_rec_file "$p")"
    while IFS='|' read -r id d t st k v; do
      [ -n "$id" ] || continue
      case "$st" in
        open)
          # the commands that are never granted are a list of Flarmony's: without it none is asked (3.0.146)
          if [ "$k" = command ] && [ ! -r "$ROOT/rollout/permission_rules.txt" ]; then
            [ -f "$rf.norules" ] && [ "$(age "$rf.norules")" -lt 3600 ] || { mkdir -p "$STATE/guard/perms"; : > "$rf.norules"
              log_ev STATE-WRITE-FAILED "file=rollout/permission_rules.txt key=permission project=$p pending=1 reason=unreadable p=$id"; }
            continue
          fi
          why="$(perm_why_not "$p" "$k" "$v")"
          if [ -n "$why" ]; then
            perm_state "$p" "$id" refused "Flarmony: never granted ($why)" || continue
            log_ev PERMISSION-REFUSED "project=$p p=$id kind=$(clean "$k") why=$(clean "$why")"
          elif perm_has "$p" "$k" "$v"; then
            perm_state "$p" "$id" granted "Flarmony: already granted" || continue
            log_ev PERMISSION-GRANTED "project=$p p=$id kind=$k via=before"
          elif perm_tool_waits "$p" "$k" "$v"; then continue   # in a question the owner has before them (3.0.147)
          else
            case "$k" in
              write) a="$(tl "bu çalışmalarda \`$v\` klasörüne yazabilsin" "may write in the folder \`$v\` in these runs")" ;;
              host) a="$(tl "bu çalışmalarda \`$v\` adresine bağlanabilsin" "may connect to \`$v\` in these runs")" ;;
              command) a="$(tl "\`$v\` komutu sandbox dışında çalışabilsin" "may run the command \`$v\` outside the sandbox")" ;;
            esac
            more="$(perm_tool_rest "$p" "$k" "$v")"; tool=""
            if [ -n "$more" ]; then tool="${more%%|*}"; more="$(printf '%s\n' "$more" | cut -d'|' -f2-)"; a="$(perm_tool_text "$tool" "$k" "$v" "$more")"; fi
            [ -w "$(perms_file "$p")" ] || continue   # a question whose number cannot be noted would be asked again and again
            # asked, and only its number could not be noted then (3.0.146)
            if q="$(perm_rec_asked "$p" "$id|$k|$v")"; then
              perm_state "$p" "$id" "asked-$q" && log_ev PERMISSION-ASKED "project=$p p=$id kind=$k q=$q task=$(clean "$t")"
              continue
            fi
            asks_add "$p" "$t" "$(tl "İzin ($id): $p $a. Verilsin mi?" "Permission ($id): $p $a. Grant it?")" \
              "$(awk -v id="$id" '/^## P[0-9]+ /{c=($2==id)} c && /^\*\*Why:\*\*/{sub(/^\*\*Why:\*\*[ \t]*/,""); print; exit}' "$(perms_file "$p")") $(tl "Verirsen kalıcı olur, aynı izin bir daha sorulmaz; executor bu izni ancak senin cevabınla alır." "If you grant it, it stays: the same permission is not asked again; the executor gets it only with your answer.")" \
              "$(if [ -n "$tool" ]; then tl "A) Hepsini ver (kalıcı). B) Verme." "A) Grant them all (it stays). B) Do not grant."; else tl "A) Ver (kalıcı). B) Verme." "A) Grant (it stays). B) Do not grant."; fi)" "$(tl "A, eğer bu görev için gerçekten gerekiyorsa; değilse B." "A if this task really needs it; otherwise B.")" medium \
              "**Permission:** $id $k $v"
            [ -n "$ASKS_LAST" ] || continue
            mkdir -p "$STATE/guard/perms"; kv_set "$rf" "$ASKS_LAST.ask" "$id|$k|$v" "$ASKS_LAST.ans" "" "$ASKS_LAST.rest" "$(printf '%s' "$more" | tr '\n' ';')"
            perm_state "$p" "$id" "asked-$ASKS_LAST" || continue
            log_ev PERMISSION-ASKED "project=$p p=$id kind=$k q=$ASKS_LAST task=$(clean "$t")${tool:+ tool=$tool}"
          fi ;;
        asked-Q*)
          q="${st#asked-}"
          r="$(kv_get "$rf" "$q.ask" 2> /dev/null)"
          if [ -z "$r" ]; then   # asked before 3.0.146: kept from now on while it waits; one settled long ago is left alone
            # (answered before the first look after the update: what they saw was not kept, so it is asked again, 3.0.148)
            case "$(ask_kind "$p" "$q")" in open\|*) ;; replied\|*) perm_state "$p" "$id" open || :; continue ;; *) continue ;; esac
            [ "$(perm_question_line "$p" "$q" Permission)" = "$id $k $v" ] || continue
            mkdir -p "$STATE/guard/perms"; kv_set "$rf" "$q.ask" "$id|$k|$v"; continue
          fi
          # another folder, host or command than the one asked for: that one is asked too
          [ "$r" = "$id|$k|$v" ] || { perm_state "$p" "$id" open && kv_set "$rf" "$q.ask" "" "$q.ans" "" "$q.rest" ""; continue; }
          # only the owner's answer: one recorded by Flarmony through the app or their chat, since it was last opened
          ans="$(kv_get "$rf" "$q.ans" 2> /dev/null)"; [ -n "$ans" ] || continue
          ans="${ans#*|}"; via="${ans%%|*}"; ans="${ans#*|}"
          case "$via" in app|chat) ;; *) continue ;; esac
          ans="$(perm_yes_no "$ans")"
          # what they read named it (a question's text is in a file a run can write)
          if [ "$ans" = yes ]; then case "$(perm_question_line "$p" "$q" Question)" in *"\`$v\`"*) ;; *) ans="" ;; esac; fi
          case "$ans" in
            no)
              perm_state "$p" "$id" denied "$OWNER_NAME: $(tl verilmedi "not granted") ($q)" || continue
              kv_set "$rf" "$q.ask" "" "$q.ans" "" "$q.rest" ""
              log_ev PERMISSION-DENIED "project=$p p=$id kind=$k q=$q" ;;
            yes)
              # checked again: the rules may have changed since it was asked
              why="$(perm_why_not "$p" "$k" "$v")"
              if [ -n "$why" ]; then perm_state "$p" "$id" refused "Flarmony: never granted ($why)" || continue; log_ev PERMISSION-REFUSED "project=$p p=$id kind=$k why=$(clean "$why")"; continue; fi
              perm_has "$p" "$k" "$v" || perm_grant "$p" "$k" "$v" || continue   # not in the settings: not granted yet
              perm_tool_grant "$p" "$q" || continue
              perm_state "$p" "$id" granted "$OWNER_NAME: $(tl verildi granted) ($q)" || continue
              kv_set "$rf" "$q.ask" "" "$q.ans" "" "$q.rest" ""
              log_ev PERMISSION-GRANTED "project=$p p=$id kind=$k via=$via q=$q" ;;
            *) ask_unclear "$p" "$q" "A / B" && kv_set "$rf" "$q.ans" "" ;;
          esac ;;
      esac
    done <<EOF_PT
$(perm_entries "$p")
EOF_PT
  done
  return 0
}

perms_granted_open() {  # perms_granted_open <project>: granted ones the reviewer has not marked done (P3:S51,…)
  perm_entries "$1" | awk -F'|' '$4 == "granted" { printf "%s%s:%s", (n++ ? "," : ""), $1, $3 }'
}

cmd_perms() {  # perms [<project>]: the permission requests, P|project|id|date|task|state|kind|value
  local p
  for p in ${1:-$(proj_names)}; do
    need_proj "$p"
    perm_entries "$p" | sed "s/^/P|$p|/"
  done
  return 0
}

sandbox_cmds_text() {  # sandbox_cmds_text <project>: its nosandbox patterns, quoted, for the run (3.0.28)
  local l; l="$(projset_get "$1" nosandbox)"
  [ -n "$l" ] || { echo "none"; return 0; }
  printf '%s' "$l" | awk -F',' '{ for (i = 1; i <= NF; i++) printf "%s\"%s\"", (i > 1 ? ", " : ""), $i }'
}
sandbox_note() {  # sandbox_note <project>: what a sandboxed run is told (appended to its prompt)
  cat <<EOF_NOTE

Sandbox (set by Flarmony, $OWNER_NAME's decision): this run's Bash commands run in an OS sandbox. They write only in the project folder, the temp folder and this project's allowed folders, reach only its allowed hosts, and some commands run outside it. If a step fails because of it ("Operation not permitted", "Read-only file system", a refused connection or a proxy error for a host, a tool that cannot write its cache or settings), never work around it and never wait: add one permission request per missing thing to $(rep_name "$1")/PERMISSIONS.md in exactly this form (English field names, the Why in $ASK_LANG for $OWNER_NAME, the next free number), do what you can without it, and end the task with "Status: blocked (permission P<n>)":
## P<n> · <YYYY-MM-DD> · <task id> · open
**Kind:** write | host | command
**Value:** <one folder (absolute, or ~/…) | one host name | one command pattern, its fixed words and at most a final " *">
**Why:** $(tl "<Türkçe: hangi adım, hangi hata (kelimesi kelimesine), neden gerekli>" "<in $ASK_LANG: which step, which error (word for word), why it is needed>")
**Answer:**
$ASK_FILE is closed to shell commands on purpose (echo, cat >>, python: "Operation not permitted"): add a question to it with the Edit tool. That needs no permission, none is given for it, and the task is not blocked by it.
Ask only for what the failing step needs: the narrowest folder, the exact host, the exact command. For Flutter the first missing thing is enough: Flarmony asks for all Flutter needs (rollout/tool_permissions.txt) in one question. An Xcode build (flutter build macos or ios, xcodebuild) needs macOS's temporary folder of this user, which is not \$TMPDIR here: ask for the whole folder \`getconf DARWIN_USER_TEMP_DIR\` prints, not for one in it. Never a home folder, another project's folder, Flarmony's files, "*", a shell or interpreter (bash, sh, python, node), a script in the project, or a final " *" on rm, mv, cp, git, docker, make, npm and the other wide commands of rollout/permission_rules.txt (give their fixed arguments): those are refused. $OWNER_NAME grants or refuses each one; a granted one stays.
Commands of this project that run outside the sandbox: $(sandbox_cmds_text "$1"). One leaves the sandbox only when the Bash call is that command alone: no cd before it, no git -C, no pipe (| tail), no redirect (> log, 2>&1), no \$(...), no && or ; chain. A call with any of these stays in the sandbox and fails the same way (git push: "could not read Username … Device not configured"). So run it bare and read its output; if a command on this list failed, look at the call's form before you ask for anything. A heavy step that is one of them is not wrapped either (after "flarmony run … --" it stays in the sandbox): flarmony acquire, the bare command, flarmony release, each a call of its own.
EOF_NOTE
}
