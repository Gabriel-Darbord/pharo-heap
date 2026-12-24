"
I am the objects of a snapshot and their pointers, as arrays of integers of 32 bits. A node is a number: the objects are 1 to `size`, and `root` is one more node, which points to the roots.

- `offsets at: node` is the position in `edges` where the pointers of the node begin. They end before the position of the next node.
- `edges` holds the number of the object that each pointer points to. For an object, the first one is its class and the others are its slots, in their order. It is 0 when the pointer is not in the graph: nil, an immediate object, or an object that was left out.
- `sizes at: node` is the memory of the object, in units of 8 bytes, with its header and its padding.

Two marks can be added to a pointer. `WeakFlag` says that it does not keep its object alive. `EphemeronFlag` says that it is a value that an ephemeron holds as long as its key, the owner of the pointer, is alive.

My algorithms use only `strongTargetAt:`, which answers 0 for a weak pointer.

	(HeapGraph pointers: #( #( 2 3 ) #( 3 ) #( ) ) roots: #( 1 )) dominators

is the tree of a graph with three nodes.
"
Class {
	#name : 'HeapGraph',
	#superclass : 'Object',
	#instVars : [
		'offsets',
		'edges',
		'sizes'
	],
	#classVars : [
		'EphemeronFlag',
		'WeakFlag'
	],
	#category : 'Heap-Graph',
	#package : 'Heap',
	#tag : 'Graph'
}

{ #category : 'accessing' }
HeapGraph class >> bytesForPointers: pointers objects: objects [
	"Answer how many more bytes a graph and its dominators take at most, when the sizes and the offsets are there already."

	^ pointers * 8 + (objects * 68)
]

{ #category : 'accessing' }
HeapGraph class >> ephemeronFlag [

	^ EphemeronFlag
]

{ #category : 'class initialization' }
HeapGraph class >> initialize [

	WeakFlag := 1 bitShift: 30.
	EphemeronFlag := 1 bitShift: 31
]

{ #category : 'accessing' }
HeapGraph class >> maximumSize [
	"The marks take the two highest bits, so this is the largest number of a node."

	^ WeakFlag - 2
]

{ #category : 'instance creation' }
HeapGraph class >> offsets: offsets edges: edges sizes: sizes [

	^ self new
		  setOffsets: offsets edges: edges sizes: sizes;
		  yourself
]

{ #category : 'instance creation' }
HeapGraph class >> pointers: anArrayOfArrays roots: roots [
	"Answer the graph where the node i points to the nodes that the element i lists. Each node has the size of an object without variables."

	| offsets edges position |
	offsets := WordArray new: anArrayOfArrays size + 2.
	edges := WordArray new: (anArrayOfArrays inject: roots size into: [ :sum :each | sum + each size ]).
	position := 1.
	anArrayOfArrays , { roots } doWithIndex: [ :targets :node |
			offsets at: node put: position.
			targets do: [ :target |
					edges at: position put: target.
					position := position + 1 ] ].
	offsets at: offsets size put: position.
	^ self offsets: offsets edges: edges sizes: ((WordArray new: anArrayOfArrays size)
			   atAllPut: 2;
			   yourself)
]

{ #category : 'accessing' }
HeapGraph class >> weakFlag [

	^ WeakFlag
]

{ #category : 'algorithms' }
HeapGraph >> dominators [

	^ HeapDominatorTree on: self
]

{ #category : 'private' }
HeapGraph >> edges [

	^ edges
]

{ #category : 'pointers' }
HeapGraph >> firstPointerOf: node [

	^ offsets at: node
]

{ #category : 'testing' }
HeapGraph >> isEphemeronAt: position [
	"Tell whether this pointer goes from the key of an ephemeron to what the ephemeron holds for it."

	^ (edges at: position) >= EphemeronFlag
]

{ #category : 'testing' }
HeapGraph >> isWeakAt: position [

	^ (edges at: position) between: WeakFlag and: EphemeronFlag - 1
]

{ #category : 'pointers' }
HeapGraph >> lastPointerOf: node [

	^ (offsets at: node + 1) - 1
]

{ #category : 'accessing' }
HeapGraph >> numberOfPointers [

	^ edges size
]

{ #category : 'private' }
HeapGraph >> offsets [

	^ offsets
]

{ #category : 'algorithms' }
HeapGraph >> onlyHolders [
	"Answer an array that has, for each node, the one node with a strong pointer to it. It is 0 when there is none, and more than `root` when there are several. A pointer of a node to itself does not count."

	| holders several |
	several := self root + 1.
	holders := WordArray new: sizes size.
	1 to: self root do: [ :node |
			(offsets at: node) to: (offsets at: node + 1) - 1 do: [ :position |
					| target holder |
					target := self strongTargetAt: position.
					(target = 0 or: [ target = node ]) ifFalse: [
							holder := holders at: target.
							holder = node ifFalse: [
									holders at: target put: (holder = 0
											 ifTrue: [ node ]
											 ifFalse: [ several ]) ] ] ] ].
	^ holders
]

{ #category : 'pointers' }
HeapGraph >> ownerOfPointerAt: position [
	"Answer the node that this pointer belongs to: the last one whose pointers begin at the position or before."

	| low high |
	low := 1.
	high := self root.
	[ low < high ] whileTrue: [
			| middle |
			middle := low + high + 1 // 2.
			(offsets at: middle) <= position
				ifTrue: [ low := middle ]
				ifFalse: [ high := middle - 1 ] ].
	^ low
]

{ #category : 'pointers' }
HeapGraph >> pointersTo: node do: aBlock [
	"Evaluate the block with the position of each pointer to this node, weak ones included. This looks at all pointers of the graph."

	| mask |
	mask := WeakFlag - 1.
	1 to: edges size do: [ :position | ((edges at: position) bitAnd: mask) = node ifTrue: [ aBlock value: position ] ]
]

{ #category : 'initialization' }
HeapGraph >> removePointerAt: position [

	edges at: position put: 0
]

{ #category : 'accessing' }
HeapGraph >> root [

	^ sizes size + 1
]

{ #category : 'initialization' }
HeapGraph >> setOffsets: aWordArray edges: anotherWordArray sizes: aThirdWordArray [

	offsets := aWordArray.
	edges := anotherWordArray.
	sizes := aThirdWordArray
]

{ #category : 'accessing' }
HeapGraph >> size [
	"The number of objects, with those that no root leads to."

	^ sizes size
]

{ #category : 'accessing' }
HeapGraph >> sizeOf: node [
	"The memory of the object in bytes, with its header and its padding."

	^ (sizes at: node) * 8
]

{ #category : 'private' }
HeapGraph >> sizes [

	^ sizes
]

{ #category : 'pointers' }
HeapGraph >> strongTargetAt: position [
	"Answer the node that this pointer keeps alive, or 0."

	| edge |
	edge := edges at: position.
	edge < WeakFlag ifTrue: [ ^ edge ].
	^ edge < EphemeronFlag
		  ifTrue: [ 0 ]
		  ifFalse: [ edge - EphemeronFlag ]
]

{ #category : 'pointers' }
HeapGraph >> targetAt: position [
	"Answer the node that this pointer points to, weak or not, or 0."

	^ (edges at: position) bitAnd: WeakFlag - 1
]

{ #category : 'accessing' }
HeapGraph >> unitsOf: node [
	"The memory of the object, in units of 8 bytes."

	^ sizes at: node
]
