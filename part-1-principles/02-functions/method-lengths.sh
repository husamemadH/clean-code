#!/usr/bin/env bash
# Report the body length of every method in a Java source tree, longest first.
# Usage: ./method-lengths.sh ~/Projects/ratemyuj/backend/src/main/java
# Assumes 4-space-indent Java: signature at 4 spaces, closing "    }" at 4 spaces.
root="${1:-.}"
find "$root" -name '*.java' | while read -r f; do
  awk -v F="$f" '
    /^    (public|private|protected|static|final|[A-Za-z]).*\(.*\{[ ]*$/ {
      name=$0; start=NR; open=1; next
    }
    open && /^    \}[ ]*$/ {
      sub(/^[ ]+/, "", name)
      printf "%4d  %s:%d  %s\n", NR-start-1, F, start, name
      open=0
    }
  ' "$f"
done | sort -rn
