# Tests

The group `Core` adds two assertions to every `TestCase`.

## The object goes away

```smalltalk
testWindowIsReleased

	self assertReleased: [ MyWindow new open; close; yourself ]
```

The block answers the object that has to go away. The test must not keep it: do
not put it into a variable of the test, or into a temporary variable of the
method.

## No instance is left

Use this when the action does not give you the object:

```smalltalk
testNoWindowIsLeft

	self assert: [ MyApplication new openAndCloseTheWindow ] leavesNoInstanceOf: MyWindow
```

Instances that were there before the block do not count.

## When it fails

The message shows what keeps the object:

```
a Morph is still alive. What keeps it:

Smalltalk globals -> a SystemEnvironment
at: #MyCache -> an OrderedCollection
at: 12 -> a Morph
cut: an Array [12] -> a Morph
```

## The time it takes

An assertion that passes takes no snapshot: it collects the garbage and looks
whether the object is gone. A finalizer or another process may need its turn
first, so the assertion tries several times, and waits a little in between. Only
an object that stays is looked up in a snapshot. So a failure takes a second or
more, and a success much less.

An object that has no way from a root counts as released, even when the VM did
not collect it yet.

## In continuous integration

The assertions need no window. Load the group `Core` in the tests of your
project:

```smalltalk
spec
	baseline: 'Heap' with: [
		spec
			repository: 'github://Gabriel-Darbord/pharo-heap:main/src';
			loads: #( 'Core' ) ];
	package: 'MyProject-Tests' with: [ spec requires: #( 'Heap' ) ]
```
