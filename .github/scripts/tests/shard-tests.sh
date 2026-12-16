#!/usr/bin/env bash
# Prints the test files that belong to one shard, balancing the number of
# declared tests per file across all shards.
#
# Files are packed longest-processing-time-first into the least loaded shard,
# so the wall time per shard stays close even as tests are added or removed.
#
# Usage: shard-tests.sh <test-dir> <total-shards> <shard-index>
set -euo pipefail

test_dir="${1:?usage: shard-tests.sh <test-dir> <total-shards> <shard-index>}"
total="${2:?usage: shard-tests.sh <test-dir> <total-shards> <shard-index>}"
index="${3:?usage: shard-tests.sh <test-dir> <total-shards> <shard-index>}"

# Count `test(` / `testWidgets(` calls per file as the scheduling weight.
while IFS= read -r -d '' file; do
  count=$(grep -cE '(^|[^[:alnum:]_.])test(Widgets)?[[:space:]]*\(' "$file" || true)
  printf '%s %s\n' "${count:-0}" "$file"
done < <(find "$test_dir" -name '*_test.dart' -print0) |
  sort -k1,1nr -k2,2 |
  awk -v total="$total" -v wanted="$index" '
    {
      weight = $1
      $1 = ""
      file = substr($0, 2)
      best = 0
      for (shard = 1; shard < total; shard++)
        if (load[shard] < load[best]) best = shard
      load[best] += weight
      if (best == wanted) print file
    }'
