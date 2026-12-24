"
I am one object of a snapshot, as it was when the snapshot was taken. I keep the snapshot, and not the object.

	| heap window |
	heap := HeapSnapshot take.
	window := (heap instancesOf: MorphicRenderLoop) first.
	window size. ""the memory of the object alone, in bytes""
	window retainedSize. ""the memory that becomes free when it goes away""
	window holder. ""the object that keeps it alive alone""
	window whyAlive. ""the shortest way from a root""

`object` answers the object itself, as long as it is alive in this image.
"
Class {
	#name : 'HeapObject',
	#superclass : 'Object',
	#instVars : [
		'snapshot',
		'node'
	],
	#category : 'Heap-Model',
	#package : 'Heap',
	#tag : 'Model'
}

{ #category : 'instance creation' }
HeapObject class >> snapshot: aSnapshot node: node [

	^ self new
		  setSnapshot: aSnapshot node: node;
		  yourself
]

{ #category : 'comparing' }
HeapObject >> = anObject [

	^ self species = anObject species and: [ node = anObject node and: [ snapshot == anObject snapshot ] ]
]

{ #category : 'pointers' }
HeapObject >> allWays [
	"Answer the ways that would keep this object alive one after the other, if the way before was cut. Cutting the pointer `cut` of each one frees the object. There are ten at most."

	^ self allWaysAtMost: 10
]

{ #category : 'pointers' }
HeapObject >> allWaysAtMost: anInteger [

	^ snapshot waysToNode: node atMost: anInteger
]

{ #category : 'accessing' }
HeapObject >> className [

	^ self isRoot
		  ifTrue: [ 'the roots' ]
		  ifFalse: [ self heapClass name ]
]

{ #category : 'printing' }
HeapObject >> codeText [
	"Answer the method of a frame or of a block, or nil. `method` is the fourth variable of a context, and `compiledBlock` the second one of a block."

	| class index |
	class := self heapClass.
	index := class isContext
		         ifTrue: [ 4 ]
		         ifFalse: [
				         (class name endsWith: 'BlockClosure') ifFalse: [ ^ nil ].
				         2 ].
	^ self textOfSlot: index
]

{ #category : 'printing' }
HeapObject >> description [
	"Answer what the object is in a few words: a class by its name, a string by its first characters, a block or a frame by its method, an association or a binding by its key, and the others by their class."

	self isRoot ifTrue: [ ^ 'the roots' ].
	(snapshot classAt: node) ifNotNil: [ :class | ^ 'the class ' , class name ].
	^ String streamContents: [ :stream |
			  stream nextPutAll: self heapClass nameWithArticle.
			  (self shortText ifNil: [ self codeText ifNil: [ self keyText ] ]) ifNotNil: [ :text |
					  stream
						  space;
						  nextPutAll: text ] ]
]

{ #category : 'comparing' }
HeapObject >> hash [

	^ node hash
]

{ #category : 'accessing' }
HeapObject >> heapClass [
	"Answer the description of the class of the object."

	^ snapshot classOf: node
]

{ #category : 'accessing' }
HeapObject >> heldObjects [
	"Answer the objects that have this one as their holder. The one that holds most is the first."

	^ self heldObjectsAtMost: self numberOfHeldObjects
]

{ #category : 'accessing' }
HeapObject >> heldObjectsAtMost: anInteger [
	"As heldObjects, but only the largest ones. A large collection can hold millions."

	| largest |
	largest := HeapLargest of: anInteger in: snapshot dominators.
	(snapshot dominators childrenOf: node) do: [ :child | largest add: child ].
	^ largest nodes collect: [ :child | snapshot objectAt: child ]
]

{ #category : 'accessing' }
HeapObject >> holder [
	"Answer the nearest object that every way from a root goes through. When it goes away, this one goes away. It is the object of all roots when no single object holds this one, and nil when no way leads here."

	| holder |
	holder := snapshot dominators dominatorOf: node.
	^ holder > 0 ifTrue: [ snapshot objectAt: holder ]
]

{ #category : 'testing' }
HeapObject >> isAlive [
	"Tell whether the object is still in this image."

	^ self object ~~ nil
]

{ #category : 'testing' }
HeapObject >> isClass [

	^ (snapshot classAt: node) isNotNil
]

{ #category : 'testing' }
HeapObject >> isReached [
	"Tell whether a way without weak pointers led here when the snapshot was taken."

	^ snapshot dominators reaches: node
]

{ #category : 'testing' }
HeapObject >> isRoot [

	^ node = snapshot graph root
]

{ #category : 'printing' }
HeapObject >> keyText [
	"Answer the text of the variable that names this object, in an association or a binding."

	| class |
	class := self heapClass.
	(class hasPointers and: [ class variableNames includes: 'value' ]) ifFalse: [ ^ nil ].
	#( 'key' 'name' ) do: [ :name |
			| index |
			index := class variableNames indexOf: name.
			index > 0 ifTrue: [ ^ self textOfSlot: index ] ].
	^ nil
]

{ #category : 'accessing' }
HeapObject >> node [
	"The number of the object in the graph of the snapshot."

	^ node
]

{ #category : 'accessing' }
HeapObject >> numberOfHeldObjects [

	^ snapshot dominators numberOfChildrenOf: node
]

{ #category : 'accessing' }
HeapObject >> object [
	"Answer the object itself, or nil when it is dead or in another image. It may be any object, one that answers `class` or `=` in its own way too."

	^ snapshot livingAt: node
]

{ #category : 'pointers' }
HeapObject >> pointers [
	"Answer the pointers of this object, weak ones included. Those to nil, to small integers and to characters are left out."

	| graph |
	graph := snapshot graph.
	^ ((graph firstPointerOf: node) to: (graph lastPointerOf: node))
		  select: [ :position | (graph targetAt: position) > 0 ]
		  thenCollect: [ :position | HeapPointer snapshot: snapshot position: position ]
]

{ #category : 'pointers' }
HeapObject >> pointersToMe [
	"Answer all pointers to this object, weak ones included. This looks at the whole snapshot."

	| found |
	found := OrderedCollection new.
	snapshot graph pointersTo: node do: [ :position | found add: (HeapPointer snapshot: snapshot position: position) ].
	^ found asArray
]

{ #category : 'printing' }
HeapObject >> printOn: aStream [

	aStream
		nextPutAll: self description;
		nextPutAll: ' (';
		nextPutAll: self size asStringWithCommas;
		nextPutAll: ' bytes, holds ';
		nextPutAll: self retainedSize asStringWithCommas;
		nextPutAll: ')'
]

{ #category : 'accessing' }
HeapObject >> retainedCount [
	"Answer how many objects go away with this one, itself included."

	^ snapshot dominators retainedCountOf: node
]

{ #category : 'accessing' }
HeapObject >> retainedSize [
	"Answer how many bytes become free when this object goes away: its own, and those of all objects that only it reaches."

	^ snapshot dominators retainedSizeOf: node
]

{ #category : 'initialization' }
HeapObject >> setSnapshot: aSnapshot node: aNode [

	snapshot := aSnapshot.
	node := aNode
]

{ #category : 'printing' }
HeapObject >> shortText [
	"Answer the text of a string as Pharo prints it, or the name of a method. Answer nil for the other objects."

	| text |
	text := self text ifNil: [ ^ nil ].
	self heapClass isCompiledCode ifTrue: [ ^ text ].
	text := text contractTo: 60.
	^ (self className endsWith: 'Symbol')
		  ifTrue: [ text asSymbol printString ]
		  ifFalse: [ text printString ]
]

{ #category : 'accessing' }
HeapObject >> size [
	"Answer the memory of the object alone in bytes, with its header and its padding."

	^ self isRoot
		  ifTrue: [ 0 ]
		  ifFalse: [ snapshot graph sizeOf: node ]
]

{ #category : 'accessing' }
HeapObject >> snapshot [

	^ snapshot
]

{ #category : 'accessing' }
HeapObject >> text [
	"Answer the characters of a string, or nil."

	^ self isRoot ifFalse: [ snapshot textOf: node ]
]

{ #category : 'printing' }
HeapObject >> textOfSlot: index [
	"Answer a short text for what this slot points to."

	| target object value |
	target := snapshot graph targetAt: (snapshot graph firstPointerOf: node) + index.
	target > 0 ifTrue: [
			| pointed |
			pointed := snapshot objectAt: target.
			pointed isClass ifTrue: [ ^ pointed description ].
			^ pointed shortText ifNil: [ pointed heapClass nameWithArticle ] ].
	object := self object.
	object == nil ifTrue: [ ^ nil ].
	value := HeapMirror slotOf: object at: index.
	^ (HeapMirror isImmediate: value) ifTrue: [ value printString ]
]

{ #category : 'pointers' }
HeapObject >> whyAlive [
	"Answer the shortest way from a root, or nil when none leads here."

	^ snapshot wayToNode: node
]
