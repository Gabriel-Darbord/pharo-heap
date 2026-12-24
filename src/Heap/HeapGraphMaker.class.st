"
I write the arrays of a `HeapGraph`, in two passes over the objects. My subclasses know where the objects are: `HeapCapture` reads the living image, and `HeapImageReader` reads a saved image file.

1. The first pass is `count`. A subclass puts the size of each object in `sizes`, and the number of its pointers in `offsets`, one place further. `computeOffsets` makes positions out of the numbers.
2. The second pass writes. `writePointers` asks the subclass for the pointers of each object, with `writePointersOf:`.

An object with the size 0 is left out. `hashes` has the identity hash of each object. `strings` has the names of variables, so that each name is there once.

An ephemeron keeps its values as long as something else keeps its key. In the graph only one of the two can point to the values. It is the key, because it mostly goes away first. `ephemeronValues` has the values of each key until they are written. But a class that is a global stays, so it is never the reason: then the ephemeron points to the values. `globalClasses` has the nodes of these classes. When the key of an ephemeron is no object of the graph, it is an ordinary object.

`memory` sees whether the arrays fit. It is made before the work begins, because it asks the operating system.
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
		'ephemeronValues',
		'globalClasses',
		'memory',
		'strings',
		'hashes'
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
HeapGraphMaker >> collectGlobalClasses [
	"Fill `globalClasses`."

	self subclassResponsibility
]

{ #category : 'roots' }
HeapGraphMaker >> collectRoots [
	"Send addRootNode:named: for each root."

	self subclassResponsibility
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

{ #category : 'counting' }
HeapGraphMaker >> count [
	"The subclass has given a number to each object."

	self countPointers.
	self collectGlobalClasses.
	self countEphemeronValues.
	self collectRoots.
	self computeOffsets
]

{ #category : 'counting' }
HeapGraphMaker >> countEphemeronValues [
	"Send addValue:ofKey: for the values of each ephemeron that has a key."

	self subclassResponsibility
]

{ #category : 'counting' }
HeapGraphMaker >> countPointers [
	"Fill `sizes` and `offsets`, and put the ephemerons in `ephemerons`."

	self subclassResponsibility
]

{ #category : 'accessing' }
HeapGraphMaker >> graph [

	| graph |
	graph := HeapGraph offsets: offsets edges: edges sizes: sizes.
	HeapInnerEphemerons new removeFrom: graph ephemerons: ephemerons.
	^ graph
]

{ #category : 'initialization' }
HeapGraphMaker >> initialize [

	super initialize.
	ephemerons := OrderedCollection new.
	ephemeronValues := Dictionary new.
	globalClasses := Set new.
	roots := OrderedCollection new.
	rootNames := OrderedCollection new.
	strings := Dictionary new.
	memory := HeapMemory new
]

{ #category : 'testing' }
HeapGraphMaker >> keepsValues: key [
	"Tell whether this key, a node, points to the values of its ephemerons in the graph."

	^ key > 0 and: [ (globalClasses includes: key) not ]
]

{ #category : 'counting' }
HeapGraphMaker >> makeEdges [
	"Ask for the memory of the tree too: a snapshot without it answers little."

	| pointers |
	pointers := offsets last - 1.
	memory require: (HeapGraph bytesForPointers: pointers objects: sizes size) during: [ edges := WordArray new: pointers ]
]

{ #category : 'counting' }
HeapGraphMaker >> prepareFor: count [

	sizes := WordArray new: count.
	hashes := WordArray new: count.
	offsets := WordArray new: count + 2
]

{ #category : 'classes' }
HeapGraphMaker >> variableNamesIn: aLayout size: size [
	"Answer an array of that size, with the name of each variable, or nil where it has none. The subclass says how it knows the layout of a class."

	self subclassResponsibility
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
