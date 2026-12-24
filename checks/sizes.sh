#!/bin/sh
# Compare retained sizes with the memory that really becomes free.
#
#   checks/sizes.sh VM IMAGE [NUMBER OF OBJECTS] [PROCESSES AT ONE TIME] [BYTES]
#
# The image must have the group 'Checks' loaded. Each object is measured in a
# process of its own, because the object may be one that Pharo needs. No process
# saves, so the image stays as it is. With BYTES, only objects that hold as much
# are chosen. An object that Pharo needs to go on gives no answer: the process
# ends, or it is stopped after two minutes. The last lines count the results. The
# status is 1 when a size differs, or when no object gave an answer.
set -u

vm=$1
image=$2
count=${3:-200}
parallel=${4:-3}
least=${5:-0}
lines=$(mktemp)
trap 'rm -f "$lines"' EXIT

measure() {
	line=$(perl -e 'alarm 120; exec @ARGV' "$1" --headless "$2" eval "HeapSizeCheck new run: $3 atLeast: $4" 2>/dev/null | grep "^$3 " | head -n 1)
	echo "${line:-$3 no answer}"
}

if [ "${HEAP_SEED:-}" ]; then
	measure "$vm" "$image" "$HEAP_SEED" "$least"
	exit
fi

seq "$count" | xargs -P "$parallel" -I '{}' env HEAP_SEED='{}' sh "$0" "$vm" "$image" "$count" "$parallel" "$least" | tee "$lines"

awk '
	/no answer/ { silent++; next }
	{ for (i = 1; i < NF; i++) { if ($i == "said") said = $(i + 1); if ($i == "freed") freed = $(i + 1) } }
	said == freed { same++; next }
	{ different++; print "different: " $0 }
	END { print same + 0, "equal,", different + 0, "different,", silent + 0, "without an answer"; exit (different > 0 || same == 0) }
' "$lines"
