#!/bin/bash

NEXUS="https://nexus.demo.com"
OUTPUT="/mnt/grafana_jsons/repo_sizes.json"

# Get all repository names
repos=$(curl -s "$NEXUS/service/rest/v1/repositories" \
  -H "accept: application/json" | jq -r '.[].name')

json="[]"

for repo in $repos; do

  total=0
  token=""

  while :; do
    if [ -z "$token" ]; then
      response=$(curl -s \
        "$NEXUS/service/rest/v1/assets?repository=$repo" \
        -H "accept: application/json")
    else
      response=$(curl -s \
        "$NEXUS/service/rest/v1/assets?repository=$repo&continuationToken=$token" \
        -H "accept: application/json")
    fi

    size=$(echo "$response" | jq '[.items[].fileSize] | add // 0')
    total=$((total + size))

    token=$(echo "$response" | jq -r '.continuationToken')
    [ "$token" = "null" ] || [ -z "$token" ] && break
  done

  # Convert bytes to GB
  gb=$(awk "BEGIN {printf \"%.2f\", $total/1024/1024/1024}")


  json=$(echo "$json" | jq \
    --arg repo "$repo" \
    --argjson size "$gb" \
    '. + [{Repository: $repo, Size_GB: $size}]')
done

echo "$json" | jq '.' > "$OUTPUT"

echo "Done. JSON saved to $OUTPUT"
