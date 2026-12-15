jwt-decode() {
  local token="${1:-$(pbpaste)}"
  jq -R 'split(".") |.[0:2] | map(gsub("-"; "+") | gsub("_"; "/") | @base64d) | map(fromjson)' <<< "$token"
}
