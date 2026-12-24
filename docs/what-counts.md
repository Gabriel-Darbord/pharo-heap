# What counts, and what does not

A snapshot is a graph: objects, and pointers from one object to another. This page says how each kind of pointer is read. Every answer of the tool depends on these choices.

## The moment of the snapshot

`HeapSnapshot take` does this, in a process with the highest priority:

1. It collects the garbage.
2. It makes the VM write all stack frames as contexts. A frame that is only on the stack of the VM is not an object.
3. It asks the VM for all objects, and reads their classes and their slots.

No other process runs in between, so no pointer changes. The image stops for this time: see [Time and memory](measures.md).

The tool reads with primitives of the VM. It sends no message to the objects, and it writes nothing into them. A proxy does not notice that it is read.

## The roots

An object is alive when a way leads to it from one of these, in this order:

| Root | What it is |
| --- | --- |
| Smalltalk globals | The system dictionary, with all classes and globals. |
| active process | The process that asked for the snapshot. Its stack ends at the method that sent `take`. |
| runnable process | Each process that waits only for its turn. |
| special objects of the VM | The array of objects that the VM itself needs. |

The order matters when two ways have the same length: the first root is shown.

A process that waits for a semaphore, a delay or a lock is not a root. Something must keep what it waits for: if nothing does, nobody can wake the process, and the VM collects it. So a waiting process is reached through its semaphore, and the way shows it.

A root is not held by any object. The holder of an object that several roots lead to is "the roots".

## The pointers

| Pointer | Does it keep its target? |
| --- | --- |
| Named variable, indexed variable | Yes. |
| Indexed variable of a weak class, such as `WeakArray` | No. |
| Named variable of a weak class | Yes. |
| From an object to its class | Yes. |
| Literal of a method or of a block | Yes. |
| Slot of a frame: receiver, arguments, temporary variables, values on the stack | Yes. |
| From an ephemeron to its key | No. |
| From an ephemeron to its values | Yes, while the key is alive. See below. |
| To `nil`, a small integer, a character or a small float | These are no objects of the graph. |

### Ephemerons

An ephemeron, such as the `WeakKeyAssociation` of a `WeakKeyDictionary` or the entry of a `FinalizationRegistry`, keeps its value only while something else keeps its key. So the value needs two objects: it goes away when the key goes away, and also when the ephemeron does.

**The ways.** You see both. The first one goes through the key, the second one through the ephemeron:

```
value that a WeakKeyAssociation a Morph keeps with it -> an OrderedCollection
```

```
at: a Morph -> an OrderedCollection
cut: a WeakKeyAssociation a Morph value -> an OrderedCollection (while the key is alive)
```

It is enough to cut one of them.

**The sizes.** The size of the value is in the retained size of the key, and also in the one of the ephemeron and of what holds the ephemeron, such as the dictionary. So the sizes of a key and of a dictionary can have the same memory in them. `holder` answers the key.

The size at the ephemeron can be too small, and is never too large. It leaves a value out when something else than its keys points to it. It also leaves out what values of different keys share.

**A dictionary with weak keys.** Each `WeakKeyAssociation` points to its `WeakKeyDictionary`, so the dictionary is a value too. But the ephemeron is inside the dictionary, and goes away with it. So a living key does not keep the dictionary. Only the owner of the dictionary does, and the size of the dictionary counts there. For a `FinalizationRegistry` the tool does not see this: its keys count as holders of the registry, so the size at the owner of the registry can be too small.

**A class as the key.** A class that is a global stays in the image, so it is never the reason why a value is there. Then the ephemeron is an ordinary object: it alone keeps the value. The same is true for an ephemeron without a key, or with a small integer as its key.

### Classes and methods

A class is an object like any other. It is kept by the system dictionary, by its superclass, by each of its instances, and by the methods that name it. A method is kept by the method dictionary of its class, and by each frame that runs it.

The variables of a class have names of their own in a path: `class variables at: #Cache`.

## The sizes

The size of an object is what it takes in memory: a header of 8 bytes, a second header when it has 255 slots or more, and its slots, filled up to 8 bytes. An object without slots takes 16 bytes. A context has room for 16 or 56 values on its stack, and the whole room counts.

The retained size of an object is the size of all objects that every way reaches only through it, and its own. This memory becomes free when the object goes away.

## What is not in a snapshot

- **The tool itself.** No snapshot is in a snapshot, and neither is the process that takes it. What belongs only to a snapshot, such as its arrays, has no way from a root, and is not counted.
- **What you leave out.** `HeapSnapshot takeWithoutPointersOf: aCollection` reads these objects as if they pointed to nothing. A tool gives its own windows, so that they are never the reason why an object is alive.
- **Memory outside the heap**: machine code of the VM, windows and surfaces of the operating system, memory that `ExternalAddress` points to. The object that has the address counts, but not what is behind it.
- **Free space** inside the heap. The VM may keep memory after the objects are gone.
- **Objects that only the VM keeps**, such as the handles of a plugin. We found none in a new image.

## What a snapshot keeps

A snapshot knows the objects of the image through a `WeakArray`. So it holds none of them, and an object that dies later is `nil` in the snapshot: its size and its pointers are still known.

A snapshot needs memory of its own. When it does not fit, it signals `HeapNotEnoughMemory` before the arrays are made. See [Time and memory](measures.md).
