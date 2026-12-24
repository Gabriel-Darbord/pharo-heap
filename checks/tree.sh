#!/bin/sh
# Compare the holders that Heap finds with the dominators of networkx, for 300
# random graphs with up to 10,000 objects, and for all objects of the image.
#
#   checks/tree.sh VM IMAGE [DIRECTORY]
#
# The image must have the group 'Checks' loaded, and stays as it is. PYTHON
# names a Python that has networkx, see requirements.txt. The files go to
# DIRECTORY, or to a directory that is removed at the end.
set -eu

vm=$1
image=$2
if [ "${3:-}" ]; then
	mkdir -p "$3"
	directory=$(cd "$3" && pwd)
else
	directory=$(mktemp -d)
	trap 'rm -rf "$directory"' EXIT
fi

"$vm" --headless "$image" eval "(HeapTreeCheck on: '$directory' asFileReference) writeRandomGraphs: 300 atMost: 10000 seed: 42; writeImage"
"${PYTHON:-python3}" "$(dirname "$0")/dominators.py" "$directory"
