# Find a leak

A leak is an object that nobody needs any more, and that something still points
to. This page shows the questions that lead to this pointer.

## 1. What grows?

Do the action that you suspect, several times:

```smalltalk
growth := HeapGrowth of: [ MyWindow new open; close ] times: 10.
growth repeated
```

`repeated` answers the objects that hold at least 10 new objects of one class
after the action: one or more for each time. The rest of the image changes too,
for example its caches and its processes, but rarely so often. A line looks like
this:

```
an OrderedCollection holds 10 new MyWindow (12,480 bytes)
```

In a linked list, each new link holds the next one. Then the line also counts
those behind. For a `LinkedList` that got ten links at its end:

```
a LinkedList holds 2 new Link with 8 more behind (160 bytes)
```

The first new link hangs on an old one. The line does not name the old link, but
the object that holds the whole list. It is the same for the nodes of a tree.

The action is done once before the first snapshot, so what it makes only the
first time does not count. Before each snapshot, `of:times:` waits one and a half
seconds, so that closed windows can go away.

When you cannot repeat the action in code, take two snapshots:

```smalltalk
before := HeapSnapshot take.
"use the image"
growth := HeapSnapshot take growthSince: before.
```

A growth answers:

| Message | Answer |
| --- | --- |
| `byHolder` | The old objects that hold new objects, the largest first. A leak shows here. |
| `byClass` | For each class, how many instances and bytes more or less. |
| `repeated` | The part of `byHolder` with at least one new object for each time. Only for `of:times:`. |
| `newObjects`, `goneObjects`, `largerObjects` | The objects. |
| `bytes` | The difference in bytes. |

## 2. Who holds the memory?

If you have no action to repeat, look at the whole image:

```smalltalk
heap := HeapSnapshot take.
heap largest: 20
```

The number after "holds" is the *retained size*: the memory that becomes free
when this object goes away. It counts the object, and all objects that can be
reached only through it.

Then go down from an object:

```smalltalk
object := (heap largest: 20) first.
object heldObjects. "the objects that only it keeps, the largest first"
object holder. "the way back: the object that keeps this one alone"
```

An object that is shared by two others is held by neither of them. Its holder is
the nearest object that all ways go through.

## 3. Why is it alive?

```smalltalk
heap whyAlive: aWindow. "for an object that you have"
(heap instancesOf: MyWindow) first whyAlive. "for one that you do not have"
```

This is the shortest way from a root. Each line is a variable, a key or an index,
and the object that it points to. Weak pointers are never on a way.

If you ask with an object that a variable of your playground has, the playground
can be the answer. Then use `instancesOf:`, which needs no variable, and close
the inspectors that show the object.

## 4. What do I have to cut?

One way is often not enough: when you cut it, another one keeps the object.

```smalltalk
heap allWaysTo: aWindow
```

This answers the shortest way, then the shortest one that is left when the first
one is cut, and so on. The last line of each way is the pointer to cut:

```
cut: a DarkBlueTheme focusIndicator -> an Association a CheckboxMorph
```

It is the first pointer behind the objects that are always in the image, with a
target that nothing else keeps. Your program may be easier to change at another
line of the way. When all these pointers are cut, the object goes away.

## 5. Is it repaired?

Write a test, so that the leak does not come back: see [Tests](tests.md).

## Names

An object in an answer prints its class, and a name where it has one. It is a
`HeapObject`, and not the object itself: the snapshot keeps nothing alive.
`object` answers the object itself, or `nil` when it is gone.

The names of temporary variables come from the source of the method. When there
is no source, a line shows the number of the slot: `[3]`.
