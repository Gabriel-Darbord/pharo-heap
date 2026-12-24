"
I cut a pointer of a snapshot in the living objects, by writing nil in its place. Only the checks use me: the tool itself never writes into an object.

	(HeapSnapshot take allWaysTo: aLeak) do: [ :way | HeapScissors new cut: way cut ]
"
Class {
	#name : 'HeapScissors',
	#superclass : 'Object',
	#category : 'Heap-Checks',
	#package : 'Heap-Checks'
}

{ #category : 'primitives' }
HeapScissors class >> slotOf: anObject at: anInteger put: aValue [

	<primitive: 174>
	^ self primitiveFailed
]

{ #category : 'cutting' }
HeapScissors >> canCut: aHeapPointer [
	"The class of an object and the roots cannot be taken away."

	^ (aHeapPointer isFromRoot or: [ aHeapPointer index = 0 ]) not
]

{ #category : 'cutting' }
HeapScissors >> cut: aHeapPointer [
	"The arrays among the literals of a method are read-only."

	| holder |
	aHeapPointer isFromKey ifTrue: [ ^ self cutValueOf: aHeapPointer ].
	holder := aHeapPointer holder object.
	aHeapPointer holder heapClass isContext ifTrue: [ ^ self cutSlot: aHeapPointer index of: holder ].
	aHeapPointer holder heapClass isCompiledCode ifTrue: [ ^ holder literalAt: aHeapPointer index - 1 put: nil ].
	MirrorPrimitives makeObject: holder readOnly: false.
	HeapScissors slotOf: holder at: aHeapPointer index put: nil
]

{ #category : 'cutting' }
HeapScissors >> cutSlot: index of: aContext [

	index <= Context instSize
		ifTrue: [ aContext instVarAt: index put: nil ]
		ifFalse: [ aContext basicAt: index - Context instSize put: nil ]
]

{ #category : 'cutting' }
HeapScissors >> cutValueOf: aHeapPointer [
	"The key has no variable for the value: the ephemeron has it."

	| ephemeron value |
	ephemeron := aHeapPointer ephemeron object.
	value := aHeapPointer target object.
	2 to: aHeapPointer ephemeron heapClass fixedSize do: [ :index |
	(HeapMirror slotOf: ephemeron at: index) == value ifTrue: [ HeapScissors slotOf: ephemeron at: index put: nil ] ]
]
