#!/bin/sh
# The "day" command: check, submit, status, update.
# Everything is inside functions so that "update" can safely replace this file.

DAILY_LIMIT=2
BRANCH=main

say()  { printf '%s\n' "$*"; }
stop() { printf '\n%s\n' "$*" >&2; exit 1; }

# Indian time, whatever the laptop's time zone is.
now()  { TZ=IST-5:30 date '+%Y-%m-%dT%H:%M:%S'; }

usage() {
  say "Commands:"
  say "  ./day check 1     run the checks for Day 1"
  say "  ./day submit 1    check Day 1, then submit it"
  say "  ./day status      show what you have submitted"
  say "  ./day update      get corrections from the course team"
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
    10) return 1 ;;
    *)  stop "The checks could not run. Is MongoDB running on this laptop? See README.md, 'Problems'." ;;
  esac
}

# Reads every submitted.txt and applies the two-Day rule in time order.
# Prints: day <tab> accepted|waiting <tab> date
# The course server applies the same rule using GitHub's clock, and it decides.
ledger() {
  cat days/day-*/submitted.txt 2>/dev/null | tr -d '\r' | sort |
  awk -v limit="$DAILY_LIMIT" '
    NF == 2 {
      date = substr($1, 1, 10); d = $2
      if (d in accepted) next
      if (used[date] < limit) { used[date]++; accepted[d] = date; delete waiting[d] }
      else waiting[d] = date
    }
    END {
      for (d in accepted) print d "\taccepted\t" accepted[d]
      for (d in waiting)  print d "\twaiting\t" waiting[d]
    }' | sort
}

used_today() {
  ledger | awk -F '\t' -v t="$(now | cut -c1-10)" '$2 == "accepted" && $3 == t' | wc -l | tr -d ' '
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

# Brings in anything already on GitHub, for a student who uses two computers.
sync_from_github() {
  git remote get-url origin >/dev/null 2>&1 ||
    stop "This folder is not linked to your GitHub repository. Clone your repository and work there."
  [ "$(git symbolic-ref --short -q HEAD)" = "$BRANCH" ] ||
    stop "You are not on the branch '$BRANCH'. Run: git switch $BRANCH"
  git fetch -q origin || stop "NOT SUBMITTED. GitHub could not be reached. Check your internet and sign-in, then try again."
  git rev-parse -q --verify "origin/$BRANCH" >/dev/null || return 0
  git merge-base --is-ancestor "origin/$BRANCH" HEAD && return 0
  git merge-base --is-ancestor HEAD "origin/$BRANCH" && git merge -q --ff-only "origin/$BRANCH" ||
    stop "NOT SUBMITTED. GitHub has work that differs from this laptop. Your files are unchanged. Ask your teacher for help."
}

cmd_submit() {
  need_repo
  sync_from_github

  if ! ledger | grep -q "^day-$NN	accepted" && [ "$(used_today)" -ge "$DAILY_LIMIT" ]; then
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

  need_identity
  record="$FOLDER/submitted.txt"
  before=$(git rev-parse HEAD)
  old=$(cat "$record" 2>/dev/null)

  printf '%s day-%s\n' "$(now)" "$NN" >> "$record"
  if git add -- "$FOLDER/answer.js" "$record" &&
     git commit -q -m "Submit day $NN" -- "$FOLDER/answer.js" "$record" &&
     git push -q origin "HEAD:$BRANCH"; then
    say ""
    say "SUBMITTED: Day $NN. Days used today: $(used_today) of $DAILY_LIMIT."
    return 0
  fi

  # Undo the record, but keep the student's answer as it is.
  git reset -q --soft "$before"
  git reset -q -- "$FOLDER/answer.js" "$record"
  if [ -n "$old" ]; then printf '%s\n' "$old" > "$record"; else rm -f "$record"; fi
  stop "NOT SUBMITTED. GitHub did not accept the push. Your answers are safe. Check your internet and sign-in, then try again."
}

cmd_status() {
  list=$(ledger)
  if [ -z "$list" ]; then
    say "Nothing submitted yet."
  else
    printf '%s\n' "$list" | awk -F '\t' '{
      if ($2 == "accepted") printf "  %s  submitted on %s\n", $1, $3
      else printf "  %s  over the daily limit on %s. Submit it again.\n", $1, $3 }'
  fi
  left=$((DAILY_LIMIT - $(used_today)))
  [ "$left" -lt 0 ] && left=0
  say "You can submit $left more today."
  say "The list in Moodle is the official one."
}

cmd_update() {
  need_repo
  url=$(tr -d '\r\n' < tools/template-url.txt)
  [ -n "$url" ] || stop "The course team has not set the template address yet (tools/template-url.txt)."
  git diff --cached --quiet || stop "Some changes are staged in Git. Commit or unstage them first, then update."
  need_identity
  git fetch -q "$url" "$BRANCH" || stop "The template could not be reached. Nothing was changed."
  new=$(git rev-parse FETCH_HEAD)

  # Never replace a student's own files. Add them only for a new Day.
  git ls-tree -r --name-only "$new" | while IFS= read -r f; do
    case "$f" in
      days/*/submitted.txt) continue ;;
      days/*/answer.js) [ -e "$f" ] && continue ;;
    esac
    git checkout -q "$new" -- "$f" || exit 1
  done || stop "The update did not finish. Run it again."

  if git diff --cached --quiet; then
    say "Already up to date."
  else
    git diff --cached --name-only | sed 's/^/  updated: /'
    git commit -q -m "Update from template" || stop "The update could not be saved in Git."
    say "Updated. Your answers were not changed."
  fi
}

main() {
  COMMAND=$1
  case "$DAY_TEST-$COMMAND" in  # set on the lab drive
    1-submit|1-status|1-update)
      stop "This is a test. There is nothing to submit. Your work is saved automatically." ;;
  esac
  case "$COMMAND" in
    check)  pick_day "$2"; run_checks ;;
    submit) pick_day "$2"; cmd_submit ;;
    status) cmd_status ;;
    update) cmd_update ;;
    *)      usage ;;
  esac
  exit $?
}

main "$@"; exit
