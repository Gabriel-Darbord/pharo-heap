"
I write the arrays of a `HeapGraph`, in two passes over the objects. My subclasses know where the objects are: `HeapCapture` reads the living image, and `HeapImageReader` reads a saved image file.

1. The first pass counts. A subclass puts the size of each object in `sizes`, and the number of its pointers in `offsets`, one place further.
2. `computeOffsets` makes positions out of the numbers.
3. The second pass writes. `writePointers` asks the subclass for the pointers of each object, with `writePointersOf:`.

An object with the size 0 is left out.

An ephemeron keeps its values as long as something else keeps its key. So in the graph the key points to the values, and the ephemeron does not. `ephemeronValues` has the values of each key until they are written. When the key of an ephemeron is no object of the graph, it is an ordinary object.
"
Class {
	#name : 'HeapGraphMaker',
	#superclass : 'Object',
	#instVars : [
		'offsets',
		'edges',
		'sizes',
		'position',
		'roots',
		'rootNames',
		'ephemerons',
		'ephemeronValues'
	],
	#category : 'Heap-Taking',
	#package : 'Heap',
	#tag : 'Taking'
}

{ #category : 'roots' }
HeapGraphMaker >> addRootNode: node named: aString [

	node > 0 ifFalse: [ ^ self ].
	roots add: node.
	rootNames add: aString
]

{ #category : 'counting' }
HeapGraphMaker >> addValue: value ofKey: key [
	"Both are nodes."

	value > 0 ifFalse: [ ^ self ].
	(ephemeronValues at: key ifAbsentPut: [ OrderedCollection new ]) add: value.
	offsets at: key + 1 put: (offsets at: key + 1) + 1
]

{ #category : 'counting' }
HeapGraphMaker >> computeOffsets [

	| total |
	offsets at: sizes size + 2 put: roots size.
	total := 1.
	1 to: offsets size do: [ :node |
			total := total + (offsets at: node).
			offsets at: node put: total ]
]

{ #category : 'accessing' }
HeapGraphMaker >> graph [

	^ HeapGraph offsets: offsets edges: edges sizes: sizes
]

{ #category : 'initialization' }
HeapGraphMaker >> initialize [

	super initialize.
	ephemerons := OrderedCollection new.
	ephemeronValues := Dictionary new.
	roots := OrderedCollection new.
	rootNames := OrderedCollection new
]

{ #category : 'counting' }
HeapGraphMaker >> makeEdges [
	"Ask for the memory of the tree too: a snapshot without it answers little."

	| pointers |
	pointers := (offsets at: offsets size) - 1.
	HeapMemory new require: (HeapGraph bytesForPointers: pointers objects: sizes size) during: [ edges := WordArray new: pointers ]
]

{ #category : 'counting' }
HeapGraphMaker >> prepareFor: count [

	sizes := WordArray new: count.
	offsets := WordArray new: count + 2
]

{ #category : 'writing' }
HeapGraphMaker >> write: anInteger [

	edges at: position put: anInteger.
	position := position + 1
]

{ #category : 'writing' }
HeapGraphMaker >> writeEphemeronValuesOf: node [

	(ephemeronValues at: node) do: [ :value | self write: value + HeapGraph ephemeronFlag ]
]

{ #category : 'writing' }
HeapGraphMaker >> writePointers [

	position := 1.
	1 to: sizes size do: [ :node |
			(sizes at: node) > 0 ifTrue: [
					self writePointersOf: node.
					position < (offsets at: node + 1) ifTrue: [ self writeEphemeronValuesOf: node ].
					self assert: position = (offsets at: node + 1) ] ].
	roots do: [ :node | self write: node ]
]

{ #category : 'writing' }
HeapGraphMaker >> writePointersOf: node [
	"Send write: with the class of the object, and then with each of its slots."

	self subclassResponsibility
]

{ #category : 'writing' }
HeapGraphMaker >> writeSlot: index of: node target: target [

	edges at: (offsets at: node) + index put: target
]

{ #category : 'writing' }
HeapGraphMaker >> writeWeak: node [

	self write: (node = 0
			 ifTrue: [ 0 ]
			 ifFalse: [ node + HeapGraph weakFlag ])
]
