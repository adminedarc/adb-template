#!/bin/sh
# The "day" command: check, submit, status, update.
# Everything is inside functions so that an update can safely replace this file.

DAILY_LIMIT=2
BRANCH=main
WEEKS=weeks.txt                        # written by the course team's release command
SEEN=tools/template-version.txt        # the template version this repository has
TAB=$(printf '\t')

say()  { printf '%s\n' "$*"; }
stop() { printf '\n%s\n' "$*" >&2; exit 1; }

# Indian time, whatever the laptop's time zone is.
now()  { TZ=IST-5:30 date '+%Y-%m-%dT%H:%M:%S'; }

usage() {
  say "Commands:"
  say "  ./day check 1     run the checks for Day 1"
  say "  ./day submit 1    check Day 1, then submit it"
  say "  ./day status      show what is due and what you have submitted"
  say "  ./day update      get new Days and corrections now"
}

# Sets NN (01) and FOLDER (days/day-01).
pick_day() {
  case "$1" in
    ''|*[!0-9]*|????*) stop "Give the Day number, for example: ./day $COMMAND 1" ;;
  esac
  n=$(printf '%s' "$1" | sed 's/^0*//')
  NN=$(printf '%02d' "${n:-0}")
  FOLDER="days/day-$NN"
  [ -f "$FOLDER/check.js" ] || stop "There is no Day $NN here. Try: ./day update"
}

find_mongosh() {
  if [ -n "$DAY_MONGOSH" ]; then MONGOSH=$DAY_MONGOSH; return; fi
  MONGOSH=$(command -v mongosh) && return
  for f in "/c/Program Files/mongosh/mongosh.exe" \
           "$LOCALAPPDATA/Programs/mongosh/mongosh.exe"; do
    [ -f "$f" ] && { MONGOSH=$f; return; }
  done
  stop "mongosh is not installed. See README.md, step 1."
}

run_checks() {
  find_mongosh
  uri="mongodb://127.0.0.1:27017/?serverSelectionTimeoutMS=5000"
  [ -s mongo-uri.txt ] && uri=$(head -n 1 mongo-uri.txt | tr -d '\r')
  DAY_NN=$NN "$MONGOSH" "$uri" --quiet --norc --file tools/run-checks.js </dev/null
  code=$?
  case $code in
    0)  return 0 ;;
    10) return 10 ;;  # a wrong answer; anything else means that the checks did not run
    *)  stop "The checks could not run. Is MongoDB running on this laptop? See README.md, 'Problems'." ;;
  esac
}

# Reads every submitted.txt and applies the two-Day rule in time order.
# Prints: day <tab> attempt <tab> accepted|waiting <tab> date
# The course server applies the same rule using GitHub's clock, and it decides.
ledger() {
  cat days/day-*/submitted.txt 2>/dev/null | tr -d '\r' | sort |
  awk -v limit="$DAILY_LIMIT" '
    NF == 2 || NF == 3 {
      date = substr($1, 1, 10); d = $2 "\t" (NF == 3 ? $3 : 1)
      if (d in accepted) next
      if (used[date] < limit) { used[date]++; accepted[d] = date; delete waiting[d] }
      else waiting[d] = date
    }
    END {
      for (d in accepted) print d "\taccepted\t" accepted[d]
      for (d in waiting)  print d "\twaiting\t" waiting[d]
    }' | sort
}

# The attempt that this repository is on, for the Day in $FOLDER.
attempt() {
  a=$(cat "$FOLDER/attempt.txt" 2>/dev/null | tr -cd '0-9')
  printf '%s' "${a:-1}"
}

used_today() {
  ledger | awk -F '\t' -v t="$(now | cut -c1-10)" '$3 == "accepted" && $4 == t' | wc -l | tr -d ' '
}

need_repo() {
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 ||
    stop "This folder is not a Git repository. Clone your repository; do not download it as a ZIP file."
}

need_identity() {
  [ -n "$(git config user.name)" ] && [ -n "$(git config user.email)" ] && return
  printf 'Your student ID: '
  read -r id
  id=$(printf '%s' "$id" | tr -cd 'A-Za-z0-9_-')
  [ -n "$id" ] || stop "A student ID is needed. Nothing was changed."
  git config user.name "$id"
  git config user.email "$id@student.invalid"
}

# ------------------------------------------------------------------ the update
#
# 1. Fetch the student's repository and the template.
# 2. Bring in work that the student did on another computer.
# 3. Build the new version without touching any file, and push it.
# 4. Only then change the files here. So a lost connection cannot leave half an update.

g() { git -c core.fileMode=false -c core.quotePath=false "$@"; }

# Runs a command for at most $1 seconds.
limit() {
  if timeout 1 true 2>/dev/null; then timeout "$@"
  elif command -v perl >/dev/null 2>&1; then perl -e 'alarm shift; exec @ARGV' "$@"
  else shift; "$@"; fi
}

# Git over the network. In a quiet update it must not ask questions or wait for long.
net() {
  seconds=$1; shift
  if [ -n "$QUIET" ] || [ "$1" = ls-remote ]; then   # ls-remote only asks whether there is internet
    GIT_TERMINAL_PROMPT=0 GCM_INTERACTIVE=never \
      limit "$seconds" git -c http.lowSpeedLimit=100 -c http.lowSpeedTime=10 "$@" </dev/null 2>/dev/null
  else
    git "$@"
  fi
}

# Saves the student's own copy of a file before GitHub's copy replaces it.
keep_mine() {
  for n in '' 2 3 4 5 6 7 8 9; do
    mine="${1%/*}/answer.other$n.js"
    [ -e "$mine" ] && ! cmp -s "$1" "$mine" && continue
    cp "$1" "$mine" || return 1
    say "  $1 was newer on GitHub. This computer's answer is now in $mine."
    return 0
  done
  return 1
}

# Makes commit $1 the current one here. $2 is "ours" for an update that was built here.
take() {
  g diff --no-ext-diff --no-renames --name-status HEAD "$1" > "$T/change" || return 1
  # An answer can need replacing here although GitHub's copy is the same, because a draft is not on GitHub.
  [ "$2" = ours ] && awk -F '\t' '/^1/ && $2 ~ /\/answer\.js$/ && $2 !~ /\/old\// { print "M\t" $2 }' \
    "$T/index" >> "$T/change"
  : > "$T/get"
  : > "$T/drop"
  while IFS="$TAB" read -r status path; do
    if [ -f "$path" ]; then
      here=$(git hash-object "$path")
      case "$path" in
        days/*/old/*|days/*/submitted.txt) ;;
        days/*/answer.js)
          if [ "$2" = ours ]; then
            base=$(awk -v p="$path" '$2 == p { print $1 }' "$T/work")
          else
            base=$(git rev-parse -q --verify "HEAD:$path")
            grep -q "^$here " "$T/blank" && base=$here
          fi
          if [ "$here" != "$base" ] && [ "$here" != "$(git rev-parse -q --verify "$1:$path")" ]; then
            keep_mine "$path" || return 1
          fi ;;
        *)
          if ! grep -qxF "$path" "$T/course" && [ "$here" != "$(git rev-parse -q --verify "HEAD:$path")" ] &&
             [ "$here" != "$(git rev-parse -q --verify "$1:$path")" ]; then
            WHY="$path was changed here and on GitHub. Your files are unchanged. Ask your teacher for help."
            return 1
          fi ;;
      esac
    fi
    if [ "$status" = D ]; then printf '%s\n' "$path" >> "$T/drop"; else printf '%s\n' "$path" >> "$T/get"; fi
  done < "$T/change"
  git update-ref "refs/heads/$BRANCH" "$1" || return 1
  put_files
}

# Writes the files listed in "get" and removes those in "drop".
put_files() {
  [ -s "$T/get" ] && { g checkout -q HEAD --pathspec-from-file="$T/get" || return 1; }
  [ -s "$T/drop" ] || return 0
  g rm -q -r --cached --ignore-unmatch --pathspec-from-file="$T/drop" || return 1
  while IFS= read -r path; do
    rm -f "$path"
    rmdir -p "${path%/*}" 2>/dev/null
  done < "$T/drop"
  return 0
}

# Writes the changes for the new version to $T/index, and news for the student to $T/news.
plan() {
  g ls-tree -r HEAD > "$T/head"
  g ls-tree -r "$NEW" > "$T/new"
  old=$(git show "HEAD:$SEEN" 2>/dev/null)
  : > "$T/old"
  [ -n "$old" ] && git cat-file -e "$old^{commit}" 2>/dev/null && g ls-tree -r "$old" > "$T/old"
  git show "HEAD:$WEEKS" > "$T/weeks-old" 2>/dev/null
  git show "$NEW:$WEEKS" > "$T/weeks-new" 2>/dev/null
  git show "refs/remotes/origin/staff:student.txt" > "$T/student" 2>/dev/null
  : > "$T/attempts"
  awk '$4 ~ /^days\/[^\/]+\/attempt\.txt$/ { print $4 }' "$T/head" | while IFS= read -r f; do
    printf '%s %s\n' "$f" "$(git show "HEAD:$f" | tr -cd '0-9')"
  done >> "$T/attempts"
  cat days/day-*/submitted.txt 2>/dev/null | tr -d '\r' > "$T/submitted"

  awk -v news="$T/news" '
    function day_of(path,   a) { split(path, a, "/"); return a[1] "/" a[2] }
    function own(path) { return path ~ /^days\/[^\/]+\/(answer\.js|answer\..*\.js|submitted\.txt|attempt\.txt|old\/.*)$/ }
    function nice(d) { sub(/^days\/day-0*/, "", d); return d }
    function date(t) { return substr(t, 9, 2) "-" substr(t, 6, 2) "-" substr(t, 1, 4) }
    function put(mode, id, path) { print mode " " id "\t" path }
    function cut(path) { print "0 0000000000000000000000000000000000000000\t" path }
    FNR == 1 { file = FILENAME; sub(/.*\//, "", file) }
    { gsub(/\r/, "") }
    file == "blank"       { blank[$1] = 1; next }
    file == "course"      { course[$0] = 1; next }
    file == "work"        { work[$2] = $1; next }
    file == "attempts"    { on[day_of($1)] = $2 + 0; next }
    file == "submitted"   { if (NF > 1) sent["days/" $2, (NF > 2 ? $3 : 1) + 0] = 1; next }
    file == "old"         { old[$4] = $3; next }
    file == "weeks-old"   { if ($1 == "set") had[$2] = $3; if ($1 == "week") hadweek[$2] = 1; next }
    file == "weeks-new"   {
      if ($1 == "set")  { name[++ns] = $2; version[$2] = $3; text = $0; sub(/^set [^ ]+ [^ ]+ ?/, "", text); why[$2] = text }
      if ($1 == "week") { week[++nw] = $2; for (i = 4; i <= NF; i++) weekof[sprintf("days/day-%02d", $i)] = $2 }
      if ($1 == "date") due[$2, $3] = $5
      next }
    file == "student"     {
      if ($1 == "batch") batch = $2
      if ($1 == "repeat" && $3 + 0 > want[$2]) { want[$2] = $3 + 0; until[$2] = $4 }
      next }
    file == "head"        { mode[$4] = $1; head[$4] = $3; next }
    file == "new"         { newmode[$4] = $1; new[$4] = $3; if ($4 ~ /^days\//) alive[day_of($4)] = 1; next }
    END {
      for (p in new) if (!own(p) && (head[p] != new[p] || mode[p] != newmode[p])) put(newmode[p], new[p], p)

      # Files that the course team removed. A withdrawn Day stays if the student has begun it.
      for (p in head) if (p ~ /^days\//) {
        d = day_of(p); a = d "/answer.js"
        if (!alive[d] && ((d, 1) in sent || on[d] > 1 || ((a in work) && !(work[a] in blank)))) keep[d] = 1
      }
      for (p in head) if (!(p in new) && (p in course) && !keep[day_of(p)]) {
        if (!own(p)) cut(p)
        else if (!alive[day_of(p)]) cut(p)
      }

      for (a in new) if (a ~ /^days\/[^\/]+\/answer\.js$/) {
        d = day_of(a); w = weekof[d]; have = on[d] ? on[d] : 1; now = want[w] ? want[w] : 1
        mine = (a in work) && !(work[a] in blank)
        if (now > have) {
          if (mine) put("100644", work[a], d "/old/" have "/answer.js")
          put("100644", new[a], a)
          if (!told[w]++) print "Repeat week " w " by " date(until[w]) ". Your old answers are in the folders named old." > news
          print now > (news "-" substr(d, 6)); again[d] = now
        } else if (now < have && !mine && !((d, have) in sent) && ((d "/old/" now "/answer.js") in head)) {
          put("100644", head[d "/old/" now "/answer.js"], a)
          cut(d "/old/" now "/answer.js"); cut(d "/attempt.txt")
          if (!told[w]++) print "You do not have to repeat week " w ". Your old answers are back." > news
          if (now > 1) { print now > (news "-" substr(d, 6)) }
        } else if (!mine) {
          if (head[a] != new[a]) put("100644", new[a], a)
        } else if ((a in old) && old[a] != new[a]) {
          put("100644", new[a], d "/answer.new.js")
          print "Day " nice(d) " has a new answer file. Yours is unchanged. See " d "/answer.new.js." > news
        }
      }

      for (i = 1; i <= nw; i++) if (!(week[i] in hadweek))
        print "Week " week[i] " added" (((batch, week[i]) in due) ? ", due " date(due[batch, week[i]]) : "") "." > news
      for (i = 1; i <= ns; i++) if ((name[i] in had) && had[name[i]] + 0 < version[name[i]] + 0)
        print "Changed: " why[name[i]] "." > news
    }' "$T/blank" "$T/course" "$T/work" "$T/attempts" "$T/submitted" "$T/old" "$T/weeks-old" "$T/weeks-new" \
       "$T/student" "$T/head" "$T/new" > "$T/index" || return 1

  for f in "$T"/news-day-*; do
    [ -f "$f" ] || continue
    printf '100644 %s\tdays/%s/attempt.txt\n' "$(git hash-object -w "$f")" "${f##*/news-}" >> "$T/index"
  done
  printf '%s\n' "$NEW" > "$T/seen"
  printf '100644 %s\t%s\n' "$(git hash-object -w "$T/seen")" "$SEEN" >> "$T/index"
}

# ------------------------------------------------------------------ sending
#
# A submission is a commit. It stays on this computer until GitHub has it, so "submit" works without
# internet. GitHub's clock counts, so at most two new Days are sent on one date. The rest wait.

waiting() {
  git rev-parse -q --verify "refs/remotes/origin/$BRANCH" >/dev/null 2>&1 || return 1
  [ "$(git rev-list --count "origin/$BRANCH..HEAD" 2>/dev/null || echo 0)" -gt 0 ]
}

# The Days that commit $1 submits for the first time, as "day-01 2" (Day and attempt).
new_days() {
  git diff-tree --no-commit-id --name-only -r "$1" -- days | grep '/submitted\.txt$' | while IFS= read -r f; do
    last=$(git show "$1:$f" 2>/dev/null | tr -d '\r' | awk 'NF > 1 { l = $2 " " (NF > 2 ? $3 : 1) } END { print l }')
    git show "$1^:$f" 2>/dev/null | tr -d '\r' | awk -v l="$last" '
      NF > 1 && $2 " " (NF > 2 ? $3 : 1) == l { found = 1 } END { exit !found }' || printf '%s\n' "$last"
  done
}

# Sends what may be sent today. Returns 0 if nothing is left, 2 if some must wait for tomorrow, 1 on failure.
send_waiting() {
  waiting || return 0
  log="$(git rev-parse --absolute-git-dir)/day-sent"
  today=$(now | cut -c1-10)
  used=$(grep -c "^$today " "$log" 2>/dev/null)
  used=${used:-0}
  upto=
  : > "$log.new"
  for c in $(git rev-list --reverse "origin/$BRANCH..HEAD"); do
    days=$(new_days "$c")
    if [ -n "$days" ]; then
      n=$(printf '%s\n' "$days" | wc -l)
      [ $((used + n)) -gt "$DAILY_LIMIT" ] && break
      used=$((used + n))
      printf '%s\n' "$days" | sed "s/^/$today /" >> "$log.new"
    fi
    upto=$c
  done
  if [ -n "$upto" ]; then
    net 60 push -q origin "$upto:refs/heads/$BRANCH" 2>/dev/null || { rm -f "$log.new"; return 1; }
    cat "$log.new" >> "$log"
  fi
  rm -f "$log.new"
  waiting && return 2
  return 0
}

# The whole update. On failure it returns 1 with the reason in WHY, and nothing is half done.
run_update() {
  WHY=
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 && git remote get-url origin >/dev/null 2>&1 ||
    { WHY="This folder is not linked to your GitHub repository. Clone your repository and work there."; return 1; }
  [ "$(git symbolic-ref --short -q HEAD)" = "$BRANCH" ] ||
    { WHY="You are not on the branch '$BRANCH'. Run: git switch $BRANCH"; return 1; }
  GITDIR=$(git rev-parse --absolute-git-dir)
  T="$GITDIR/day-update"
  find "$T" -maxdepth 0 -mmin +5 -exec rm -rf {} + 2>/dev/null   # left by a computer that lost power
  mkdir "$T" 2>/dev/null || { WHY="Another update is running. Try again in a minute."; return 1; }
  trap 'rm -rf "$T"' EXIT
  trap 'exit 1' HUP INT TERM
  : > "$GITDIR/day-tried"
  update_steps
  result=$?
  rm -rf "$T"
  [ $result = 0 ] && : > "$GITDIR/day-updated"
  return $result
}

offline="GitHub could not be reached. Check your internet and sign-in."

update_steps() {
  url=$(tr -d '\r\n' < tools/template-url.txt 2>/dev/null)
  [ -n "$url" ] || { WHY="tools/template-url.txt is missing."; return 1; }
  tip=$(net 10 ls-remote "$url" "refs/heads/$BRANCH" | cut -f1)
  [ -n "$tip" ] || { WHY=$offline; return 1; }
  net 60 fetch -q --prune origin || { WHY=$offline; return 1; }
  git cat-file -e "$tip^{commit}" 2>/dev/null ||
    net 60 fetch -q --no-tags "$url" "+refs/heads/$BRANCH:refs/day/template" || { WHY=$offline; return 1; }
  git update-ref refs/day/template "$tip" || { WHY="The template could not be read."; return 1; }
  NEW=$tip

  # Every version of every file that the course team has released.
  g log --raw --no-abbrev --no-renames --format= "$NEW" |
    awk -F '\t' -v blank="$T/blank" -v course="$T/course" '
      BEGIN { printf "" > blank; print "e69de29bb2d1d6434b8b29ae775ad8c2e48c5391 empty" > blank }
      { split($1, a, " ")
        if ($2 ~ /^days\/[^\/]+\/answer\.js$/ && a[4] !~ /^0+$/) print a[4] " " $2 > blank
        if (!($2 in seen)) { seen[$2] = 1; print $2 > course } }'
  [ -s "$T/course" ] || { WHY="The template could not be read."; return 1; }

  if git rev-parse -q --verify "refs/remotes/origin/$BRANCH" >/dev/null &&
     ! git merge-base --is-ancestor "origin/$BRANCH" HEAD; then
    git merge-base --is-ancestor HEAD "origin/$BRANCH" || {
      WHY="GitHub has work that differs from this computer. Your files are unchanged. Ask your teacher for help."
      return 1; }
    take "origin/$BRANCH" theirs || { WHY=${WHY:-"The files could not be updated."}; return 1; }
  fi
  send_waiting
  case $? in
    1) WHY=$offline; return 1 ;;
    2) return 0 ;;  # new course files come after the waiting work has been sent
  esac

  # Course files that are missing or changed here are put back. The student edits only answer.js.
  { g diff --no-ext-diff --no-renames --name-only HEAD; g diff --cached --no-ext-diff --no-renames --name-only HEAD; } | sort -u |
    awk -v list="$T/course" '
      BEGIN { while ((getline p < list) > 0) course[p] = 1 }
      ($0 in course) && !/^days\/[^\/]+\/(answer\.js|submitted\.txt)$/' > "$T/get"
  git ls-tree -r --name-only HEAD days | grep -E '^days/[^/]+/(answer\.js|attempt\.txt)$' | while IFS= read -r f; do
    [ -e "$f" ] || printf '%s\n' "$f"
  done >> "$T/get"
  : > "$T/drop"
  put_files || { WHY="The files could not be updated."; return 1; }

  : > "$T/names"
  for f in days/day-*/answer.js; do [ -f "$f" ] && printf '%s\n' "$f" >> "$T/names"; done
  git hash-object -w --stdin-paths < "$T/names" | paste -d ' ' - "$T/names" > "$T/work"
  : > "$T/news"
  plan || { WHY="The update could not be prepared."; return 1; }

  tree=$(
    GIT_INDEX_FILE="$T/tree"; export GIT_INDEX_FILE
    git read-tree HEAD && git update-index --add --index-info < "$T/index" && git write-tree
  ) || { WHY="The update could not be prepared."; return 1; }
  [ "$tree" = "$(git rev-parse 'HEAD^{tree}')" ] && return 0

  commit=$(GIT_AUTHOR_NAME="Course update" GIT_AUTHOR_EMAIL="update@course.invalid" \
           GIT_COMMITTER_NAME="Course update" GIT_COMMITTER_EMAIL="update@course.invalid" \
           git commit-tree "$tree" -p HEAD -m "Update from the course team") ||
    { WHY="The update could not be prepared."; return 1; }
  net 60 push -q origin "$commit:refs/heads/$BRANCH" || { WHY=$offline; return 1; }
  take "$commit" ours || { WHY=${WHY:-"The files could not be updated. Run: ./day update"}; return 1; }
  sed 's/^/  /' "$T/news"
  return 0
}

# Runs when VS Code opens the folder. It never stops the student from working.
cmd_sign_in() {
  QUIET=1
  before=$(git rev-list --count "origin/$BRANCH..HEAD" 2>/dev/null || echo 0)
  if run_update; then
    if waiting; then say "Two Days were sent today. The rest will be sent tomorrow."
    else
      [ "$before" -gt 0 ] && say "Your waiting work has been sent."
      say "Your course files are up to date."
    fi
  else say "No update now: $WHY You can continue with the files you have."; fi
  return 0
}

# Before other commands, if there was no update in the last hour (or no try in the last 10 minutes).
update_if_old() {
  dir=$(git rev-parse --absolute-git-dir 2>/dev/null) || return 0
  git remote get-url origin >/dev/null 2>&1 || return 0
  waiting || { [ -n "$(find "$dir/day-updated" -mmin -60 2>/dev/null)" ] && return 0; }
  [ -n "$(find "$dir/day-tried" -mmin -10 2>/dev/null)" ] && return 0
  cmd_sign_in
}

cmd_update() {
  need_repo
  QUIET=
  run_update || stop "NOT UPDATED. $WHY"
  say "Your course files are up to date."
}

# ------------------------------------------------------------------ submitting

# The course team's files of the Day, to see whether an update changed them.
day_files() {
  git ls-tree -r HEAD "$FOLDER/" | grep -v '/submitted\.txt$'
}

cmd_submit() {
  need_repo
  need_identity
  was=$(day_files)
  QUIET=
  run_update || [ "$WHY" = "$offline" ] || stop "NOT SUBMITTED. $WHY"
  [ "$(day_files)" = "$was" ] ||
    stop "NOT SUBMITTED. Day $NN has just been updated. Read task.md again, run ./day check $NN, then submit."
  try=$(attempt)

  if ! ledger | grep -q "^day-$NN$TAB$try${TAB}accepted" && [ "$(used_today)" -ge "$DAILY_LIMIT" ]; then
    stop "NOT SUBMITTED. You have already submitted $DAILY_LIMIT Days today. Submit Day $NN tomorrow."
  fi

  run_checks || stop "NOT SUBMITTED. Correct the questions marked FAIL, then submit again."

  say ""
  say "A submitted Day can be set in your lab test."
  printf 'Can you write these programs without help? (y/n) '
  read -r reply
  reply=$(printf '%s' "$reply" | tr -cd 'A-Za-z')
  case "$reply" in
    y|Y|yes|Yes|YES) ;;
    *) stop "NOT SUBMITTED. Practise once more, then submit." ;;
  esac

  record="$FOLDER/submitted.txt"
  before=$(git rev-parse HEAD)
  old=$(cat "$record" 2>/dev/null)

  printf '%s day-%s %s\n' "$(now)" "$NN" "$try" >> "$record"
  if git add -- "$FOLDER/answer.js" "$record" &&
     git commit -q -m "Submit day $NN" -- "$FOLDER/answer.js" "$record"; then
    say ""
    send_waiting
    case $? in
      0) say "SUBMITTED: Day $NN. Days used today: $(used_today) of $DAILY_LIMIT." ;;
      2) say "SAVED: Day $NN. Two Days were already sent today, so it will be sent tomorrow." ;;
      *) say "SAVED: Day $NN. There is no connection to GitHub now. It will be sent when there is."
         say "The date that counts is the date when it is sent." ;;
    esac
    return 0
  fi

  # Undo the record, but keep the student's answer as it is.
  git reset -q --soft "$before"
  git reset -q -- "$FOLDER/answer.js" "$record"
  if [ -n "$old" ]; then printf '%s\n' "$old" > "$record"; else rm -f "$record"; fi
  stop "NOT SUBMITTED. It could not be saved in Git. Your answers are safe. Ask your teacher for help."
}

cmd_status() {
  git show "refs/remotes/origin/staff:student.txt" 2>/dev/null | cat - "$WEEKS" 2>/dev/null | tr -d '\r' > "$TMPFILE"
  ledger | awk -F '\t' -v today="$(now)" -v info="$TMPFILE" '
    function date(t) { return substr(t, 9, 2) "-" substr(t, 6, 2) "-" substr(t, 1, 4) }
    { state[$1, $2] = $3; if ($2 + 0 > best[$1]) best[$1] = $2 + 0
      if ($3 == "accepted") line[++n] = "  " $1 ($2 > 1 ? " (repeat)" : "") "  submitted on " $4
      else                  line[++n] = "  " $1 ($2 > 1 ? " (repeat)" : "") "  over the daily limit on " $4 ". Submit it again." }
    function left(w, a,   i, k, d, t) {
      k = split(days[w], d, " "); t = ""
      for (i = 1; i <= k; i++) if (state[sprintf("day-%02d", d[i]), a] != "accepted" &&
        !(a == 1 && best[sprintf("day-%02d", d[i])] > 1)) t = t " " d[i]
      return t }
    END {
      while ((getline row < info) > 0) {
        k = split(row, f, " ")
        if (f[1] == "batch") batch = f[2]
        if (f[1] == "repeat" && f[3] + 0 > want[f[2]]) { want[f[2]] = f[3] + 0; until[f[2]] = f[4] }
        if (f[1] == "week") { days[f[2]] = ""; for (i = 4; i <= k; i++) days[f[2]] = days[f[2]] " " f[i]; if (f[2] + 0 > last) last = f[2] + 0 }
        if (f[1] == "date" && f[2] == batch) due[f[3]] = f[5]
      }
      for (w = 1; w <= last; w++) if (want[w] && left(w, want[w]) != "")
        print "REPEAT week " w ": Day" left(w, want[w]) ", due " date(until[w]) (until[w] < today ? " (late)" : "")
      for (w = 1; w <= last; w++) if ((w in due) && due[w] >= today) {
        if (!want[w]) print "Week " w ", due " date(due[w]) ": " (left(w, 1) == "" ? "all submitted" : "Day" left(w, 1) " to submit")
        break
      }
      if (!n) print "Nothing submitted yet."
      for (i = 1; i <= n; i++) print line[i]
    }'
  rm -f "$TMPFILE"
  if waiting; then
    say "Waiting to be sent:$(git diff --name-only "origin/$BRANCH" HEAD -- days | sed -n 's#^days/\(day-[0-9]*\)/submitted\.txt$# \1#p' | tr -d '\n')"
  fi
  left=$((DAILY_LIMIT - $(used_today)))
  [ "$left" -lt 0 ] && left=0
  say "You can submit $left more today."
  say "The list in Moodle is the official one."
}

main() {
  COMMAND=$1
  case "$DAY_TEST-$COMMAND" in  # set on the lab drive
    1-sign-in) exit 0 ;;
    1-submit|1-status|1-update)
      stop "This is a test. There is nothing to submit. Your work is saved automatically." ;;
  esac
  case "$COMMAND" in
    check)  [ "$DAY_TEST" = 1 ] || update_if_old; pick_day "$2"; run_checks ;;
    submit) pick_day "$2"; cmd_submit ;;
    status) need_repo; update_if_old; TMPFILE="$(git rev-parse --absolute-git-dir)/day-status"; cmd_status ;;
    sign-in) cmd_sign_in ;;
    update) cmd_update ;;
    *)      usage ;;
  esac
  exit $?
}

main "$@"; exit
