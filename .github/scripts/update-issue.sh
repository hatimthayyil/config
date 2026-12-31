#!/usr/bin/env bash
# Usage: update-issue.sh seen <key>
#        update-issue.sh report <key> <build-log>
#        update-issue.sh close
# Reads ISSUE_TITLE and RUN_URL from the environment.
set -euo pipefail

find_issue() {
  gh issue list --state open --limit 100 --json number,title |
    jq -r --arg title "$ISSUE_TITLE" 'first(.[] | select(.title == $title) | .number) // empty'
}

seen() {
  local number
  number=$(find_issue)
  [[ -n $number ]] || return 1
  gh issue view "$number" --json body,comments |
    jq -e --arg key "Key: \`$1\`" '[.body, .comments[].body] | any(contains($key))' >/dev/null
}

# Whether the issue's latest report is about a temporary error.
waiting() {
  gh issue view "$1" --json body,comments |
    jq -e '[.body, .comments[].body | select(startswith("Run: "))] | last // "" | contains("Temporary network error:")' >/dev/null
}

# The network errors that stopped Nix; none if a package failed to build.
# Nix's warnings and package logs don't count.
network_errors() {
  grep -q "Cannot build '/nix/store/" "$1" && return
  sed -nE '/^[[:space:]]*(error|fatal|ssh|curl):/ {
    s/^[[:space:]]*//
    /HTTP (error )?5[0-9]{2}|returned error: 5[0-9]{2}|[Tt]imed out|Timeout was reached|Connection (reset|refused)|Broken pipe|Could not resolve host/p
  }' "$1" | sort -u
}

failed_drvs() {
  awk -v q="'" '
    drv != "" { if (!/dependenc/) print drv; drv = "" }
    index($0, "Cannot build " q "/nix/store/") {
      drv = $0
      sub(".*Cannot build " q, "", drv)
      sub(q ".*", "", drv)
    }
    END { if (drv != "") print drv }
  ' "$1" |
    sed -E 's|^/nix/store/[a-z0-9]{32}-(.*)\.drv$|\1|' |
    sort -u
}

report() {
  local key=$1 log=$2 body number name temporary
  seen "$key" && return 0
  body=$(mktemp)
  [[ -f $log ]] || : >"$log"
  number=$(find_issue)
  # A temporary error is reported without the key, so the next scheduled run
  # tries again, and only once however many runs it stops.
  temporary=$(network_errors "$log")
  if [[ -n $temporary && -n $number ]] && waiting "$number"; then
    return 0
  fi
  {
    echo "Run: $RUN_URL"
    if [[ -n $temporary ]]; then
      echo
      echo "Temporary network error:"
      echo
      echo '```'
      echo "$temporary"
      echo '```'
    else
      echo "Key: \`$key\`"
      echo
      echo "Failed derivations:"
      while read -r name; do
        [[ -n $name ]] || continue
        echo "- \`$name\`"
      done < <(failed_drvs "$log")
    fi
    echo
    echo "<details><summary>Log tail</summary>"
    echo
    echo '```'
    tail -n 40 "$log"
    echo '```'
    echo "</details>"
    echo
    if [[ -n $temporary ]]; then
      echo "The next scheduled run tries again."
    else
      echo "Re-run with workflow_dispatch after fixing."
    fi
  } >"$body"

  if [[ -n $number ]]; then
    gh issue comment "$number" --body-file "$body"
  else
    gh issue create --title "$ISSUE_TITLE" --body-file "$body"
  fi
}

close() {
  local number
  number=$(find_issue)
  if [[ -n $number ]]; then
    gh issue close "$number" --comment "Fixed by $RUN_URL"
  fi
}

case $1 in
  seen) seen "$2" ;;
  report) report "$2" "$3" ;;
  close) close ;;
  *) echo "unknown command: $1" >&2; exit 1 ;;
esac
