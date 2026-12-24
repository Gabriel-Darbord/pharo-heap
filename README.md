# Heap

[![Pharo](https://img.shields.io/badge/Pharo-13--15-%23aac9ff.svg)](https://github.com/pharo-project/pharo)
[![CI](https://github.com/Gabriel-Darbord/pharo-heap/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/Gabriel-Darbord/pharo-heap/actions/workflows/ci.yml?query=branch%3Amain+event%3Apush)

Heap finds memory leaks in a Pharo image. It answers two questions about any
object:

- **Why is it still in memory?** The way from a root of the image to the
  object, with the names of the variables, keys and indexes on it.
- **How much memory does it hold?** The memory that becomes free when the
  object goes away.

It takes a snapshot of all objects and answers from the snapshot. It is written
in Pharo and needs no change of the VM.

![The heap browser shows 300 windows, and that a global with the name MyCache keeps the selected one](docs/browser.png)

## Install

```smalltalk
Metacello new
	baseline: 'Heap';
	repository: 'github://Gabriel-Darbord/pharo-heap:main/src';
	load.
```

This loads the snapshot, the assertions for tests, and the browser. An image
without windows needs only the group `Core`: send `load: 'Core'` in place of
`load`.

## Use

Make a leak, and find it:

```smalltalk
Smalltalk globals at: #MyCache put: OrderedCollection new.
(Smalltalk globals at: #MyCache) add: Morph new.

heap := HeapSnapshot take.
heap whyAlive: (Smalltalk globals at: #MyCache) first.
```

The answer prints as:

```
Smalltalk globals -> a SystemEnvironment
at: #MyCache -> an OrderedCollection
at: 1 -> a Morph
```

More questions:

```smalltalk
heap largest: 20. "the objects that hold most"
(heap instancesOf: Morph) first retainedSize. "in bytes"
heap allWaysTo: aMorph. "all ways, and where to cut each one"

before := HeapSnapshot take.
MyWindow new open; close.
(HeapSnapshot take growthSince: before) byHolder. "what is new, and what holds it"
```

In a test, the message of the failure shows what keeps the object:

```smalltalk
testWindowIsReleased

	self assertReleased: [ MyWindow new open; close; yourself ]
```

With windows, choose **Debug > Profiling > Heap browser** in the menu of Pharo,
or the page **Memory** in the inspector of any object.

## What it does not do

- It does not say where or when an object was made. See
  [Other tools](docs/other-tools.md).
- It does not see memory outside the objects of the image: machine code of the
  VM, surfaces of windows, memory behind an `ExternalAddress`.
- It reads image files of 64 bits that are one file. It does not read images of
  32 bits, nor images that are a directory with several files.
- The image stops while a snapshot is taken: about a second for a new image,
  longer for a large one. See [Time and memory](docs/measures.md).
- It was tested on macOS and Linux. Nobody has run it on Windows yet.

## Documentation

- [Find a leak](docs/find-a-leak.md): the questions, one after the other.
- [Two real leaks](docs/real-leaks.md): leaks of Pharo itself, found step by
  step.
- [Tests](docs/tests.md): the assertions.
- [Browser and inspector](docs/browser.md): the windows.
- [Files](docs/files.md): keep a snapshot, and read an image that no longer
  opens.
- [What counts, and what does not](docs/what-counts.md): roots, weak pointers,
  ephemerons, classes and frames.
- [Time and memory](docs/measures.md): what a snapshot costs.
- [Checks](docs/checks.md): how we know that the answers are right.
- [Other tools](docs/other-tools.md): when another tool is the better choice.
- [Changelog](CHANGELOG.md)

## Related work

[Eclipse Memory Analyzer](https://eclipse.dev/mat/) does this for Java, and is
the model of this project.

[Squeak Object Space Tally](https://github.com/hpi-swa-lab/squeak-object-space-tally)
is the nearest in Smalltalk. It walks over the objects of a Squeak image from
its roots, and shows them as an explorer and a treemap. Heap differs in this:

- It runs in Pharo.
- The size that an object holds counts only what nothing else keeps. In a tree
  made by a walk, a shared object counts for the parent that was visited first.
- It shows all ways to an object, and where to cut each one.
- It has assertions for tests.

## License

[MIT](LICENSE)
