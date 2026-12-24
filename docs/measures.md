# Time and memory

A snapshot costs time, in which the image stops, and memory, until the garbage
collector takes the snapshot away.

These numbers were measured in December 2026 with Pharo 14 on a recent laptop
with an Apple processor. They show the order of magnitude: measure again on your
own machine.

| | New image | Large image |
| --- | --- | --- |
| Objects | 1.0 million | 13.0 million |
| Pointers | 6.0 million | 74 million |
| Memory of the objects | 74 MB | 1.1 GB |
| **`HeapSnapshot take`**, the image stops | 1.2 s | 12 s |
| Holders and retained sizes, once for a snapshot | 0.8 s | 9 s |
| `largest: 5`, after that | 0.02 s | 0.3 s |
| First `whyAlive:` | 0.1 s | 1.3 s |
| Next `whyAlive:` | less than 1 ms | 5 ms |
| `allWaysTo:`, for an object with one way | 0.3 s | 1.9 s |
| `growthSince:` with `byClass` | 1.3 s | 18 s |
| `writeTo:` | 0.9 s | 14 s |
| Size of the file | 50 MB | 466 MB |
| `readFrom:` this file | 0.7 s | 2.0 s |
| `readFrom:` the image | 1.6 s | 7.5 s |
| Memory of a snapshot | 46 MB | 558 MB |
| Memory with the holders | 62 MB | 766 MB |

The large image is a new one with four million collections, each with a string.

## What stops, and what does not

Only `take` stops the other processes, because no pointer may change while it
reads. All other questions are answered from the snapshot. The browser asks them
in a process in the background, so the windows go on.

## What takes memory

A snapshot has arrays of numbers with 32 bits: one number for each pointer, and
a few for each object. As long as you keep the snapshot, for example in a
playground, they stay. While a snapshot is taken, and while the holders are
computed, more is needed for a short time: plan with twice the memory of a
snapshot with its holders, or write the snapshot to a file and look at it in
another image.

When the snapshot does not fit, `HeapNotEnoughMemory` is signaled before its
arrays are made. The image goes on as before. Two limits count, and the lower one
decides:

- the limit of the VM, `Smalltalk vm maxOldSpaceSize`. Most images have none;
- the memory that the computer still has. We ask macOS and Linux for it.

On Windows the second limit is not known. In a container the tool reads the
memory of the whole computer, and does not see the limit of the container. In
both cases the system may stop the image before `HeapNotEnoughMemory` is
signaled. So give the VM a limit there, with `--maxOldSpaceSize`.
