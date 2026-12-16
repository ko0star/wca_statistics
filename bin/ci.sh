#!/bin/bash
set -euo pipefail

compute_all=false
changed_stats=()
if [[ "$GITHUB_EVENT_NAME" == schedule || "$GITHUB_EVENT_NAME" == workflow_dispatch ]]; then
  compute_all=true
else
  # Compare the entire push. A shallow checkout may lack its base commit.
  base="$GITHUB_SHA^"
  if [[ "$GITHUB_EVENT_NAME" == push && -n "${GITHUB_EVENT_PATH:-}" ]]; then
    base=$(ruby -rjson -e 'puts JSON.parse(File.read(ARGV.fetch(0))).fetch("before")' "$GITHUB_EVENT_PATH")
  fi
  if ! git rev-parse --verify --quiet "$base^{commit}" >/dev/null; then
    compute_all=true
  else
    changes=$(git diff --name-only --no-renames "$base" "$GITHUB_SHA" -- core/ statistics/)
    while IFS= read -r file; do
      case "$file" in
        core/*|statistics/abstract/*|statistics/index.rb)
          compute_all=true
          break
          ;;
        statistics/*.rb)
          if [[ ! -f "$file" ]]; then
            compute_all=true
            break
          fi
          changed_stats+=("$file")
          ;;
      esac
    done <<< "$changes"
  fi
fi

if [[ "$compute_all" == false && ${#changed_stats[@]} -eq 0 ]]; then
  echo "There is nothing to compute."
  exit 0
fi

bin/init.rb
printf 'database: "wca_statistics"\nusername: "root"\npassword: "root"\n' > database.yml
bin/update_database.rb
if [[ "$compute_all" == true ]]; then
  bin/compute_all.rb
else
  for file in "${changed_stats[@]}"; do
    bin/compute.rb "$file"
  done
fi
bin/compute_index.rb

# Add the GitHub repository link in the corner of each page.
github_repo_slug="${GITHUB_REPOSITORY:-jonatanklosko/wca_statistics}"
github_corner_template_html=$(<bin/templates/github_corner.html)
github_corner_html="${github_corner_template_html/"<<<GITHUB_REPO_SLUG>>>"/$github_repo_slug}"
for file in docs/*.md; do
  if ! grep -q "github-corner" "$file"; then
    printf '\n\n%s\n' "$github_corner_html" >> "$file"
  fi
done
