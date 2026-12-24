"
I save the running image, read the file, and compare it with a snapshot of the image at the same moment.

	HeapImageCheck new run

writes one line to the standard output, and one for each object that differs, 20 at most:

	1011330 objects, 1011290 in both, 12 with other pointers

An object is compared by its class, its size, and by where each of its pointers goes. A few objects differ, because the image runs on between the file and the snapshot: Pharo stops and starts its session around a save.
"
Class {
	#name : 'HeapImageCheck',
	#superclass : 'Object',
	#instVars : [
		'living',
		'saved',
		'matches'
	],
	#category : 'Heap-Checks',
	#package : 'Heap-Checks'
}

{ #category : 'comparing' }
HeapImageCheck >> hasSamePointers: node [

	| old first oldFirst |
	old := matches at: node.
	first := living graph firstPointerOf: node.
	oldFirst := saved graph firstPointerOf: old.
	(living graph lastPointerOf: node) - first = ((saved graph lastPointerOf: old) - oldFirst) ifFalse: [ ^ false ].
	0 to: (living graph lastPointerOf: node) - first do: [ :index |
			| target oldTarget |
			target := living graph targetAt: first + index.
			oldTarget := saved graph targetAt: oldFirst + index.
			target > 0 ifTrue: [ target := matches at: target ].
			target = oldTarget ifFalse: [ ^ false ].
			(living graph isWeakAt: first + index) = (saved graph isWeakAt: oldFirst + index) ifFalse: [ ^ false ] ].
	^ true
]

{ #category : 'running' }
HeapImageCheck >> run [
	"The first snapshot gives each object an identity hash, so that it is found again in the file."

	| different matcher |
	HeapSnapshot take.
	Smalltalk snapshot: true andQuit: false.
	living := HeapSnapshot take.
	saved := HeapSnapshot readFrom: Smalltalk imageFile.
	matcher := HeapMatcher new
		           before: saved after: living;
		           match;
		           yourself.
	matches := matcher matches.
	different := (1 to: living graph size) select: [ :node | (matches at: node) > 0 and: [ (self hasSamePointers: node) not ] ].
	self show: living graph size printString , ' objects, ' , (matches count: [ :each | each > 0 ]) printString , ' in both, '
		, different size printString , ' with other pointers'.
	(different first: (20 min: different size)) do: [ :node | self show: (living objectAt: node) printString ]
]

{ #category : 'running' }
HeapImageCheck >> show: aString [

	Stdio stdout
		nextPutAll: aString;
		lf;
		flush
]
