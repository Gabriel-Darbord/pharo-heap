# Checks

The answers of this tool are hard to verify by eye. So each kind of answer is
compared with another judge. The group `Checks` of the baseline has the code, and
continuous integration runs these on Linux, on each version of Pharo that the
README names.

| Answer | Judge |
| --- | --- |
| Who holds whom | The Python library networkx computes the dominators of 300 random graphs of real objects, with up to 10,000 objects each, and of the whole image. All must be the same. |
| Retained size | For objects chosen by chance, a process cuts every pointer that keeps the object, collects the garbage, and measures the memory that became free. It must be the retained size, to the byte. |
| Why it is alive | 100 leaks are planted by a program: in a global, a class variable, a block, a process, an announcement, a finalizer and caches with weak keys. Each one must be found, with the planted holder on the way. Each pointer of the way is checked on the living objects. Cut there, the object must go away. |
| `assertReleased:` | 100 actions that leak nothing must pass, ten times in a row. Some open, draw and close a window, also one with a text field. After these the theme of Pharo is cleaned, because it has [a leak of its own](tests.md#windows-with-a-text-field). |
| Sizes with ephemerons | On 60 random graphs, a slow and simple program removes each object in turn and counts what is no longer reached. No size may be larger than that. |

When the chosen object holds the key of an ephemeron, the garbage collector does
not free that key at once. An ephemeron is what a `WeakKeyDictionary` and a
finalizer use to follow an object. The virtual machine first tells the process
that finalizes, and that process waits, because the check runs at a higher
priority. So the check does this work itself: it asks the virtual machine for the
ephemerons with a dead key, and writes nil over their key and their values. It
runs no finalizer, because a finalizer makes and frees other objects. The class
`HeapSizeCheckTest` frees such keys.

## Run them

Load the group `Checks` in a new image, and save it. The leaks, the
actions and the keys of ephemerons are SUnit tests in the package `Heap-Checks`.
The others are programs:

```sh
pip install -r checks/requirements.txt
checks/tree.sh /path/to/pharo Pharo.image
checks/sizes.sh /path/to/pharo Pharo.image 200 3
```

`sizes.sh` starts one process for each object, because it destroys the image in
memory. It does not save it.

## What is not run by continuous integration

- `HeapImageCheck new run` saves the image, reads the file, and compares it with
  a snapshot of the running image. A few objects differ: those of the session and
  the processes, which Pharo stops and starts around a save.
- `HeapKnownLeaks new runOn: Stdio stdout` does again the leaks of
  [Two real leaks](real-leaks.md).
- Everything on macOS and Windows. The checks were run by hand on macOS, and
  never on Windows.
