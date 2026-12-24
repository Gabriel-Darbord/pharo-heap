"
I know all objects of an image at one moment: their classes, their sizes and their pointers.

	| heap |
	heap := HeapSnapshot take.
	heap largest: 20. ""the objects that hold most, with all that only they reach""
	heap whyAlive: SystemAnnouncer uniqueInstance. ""the shortest way from a root""
	heap allWaysTo: SystemAnnouncer uniqueInstance. ""what else keeps it""

Two of me show what an action leaves behind:

	| before |
	before := HeapSnapshot take.
	MyWindow new open; close.
	HeapSnapshot take growthSince: before

My answers are instances of `HeapObject`, `HeapPath` and `HeapGrowth`. The objects, their sizes, their holders and the ways to them are those of the moment when I was taken, and do not change afterwards. The texts can change: what a string says, a number that is a key, and the name of a temporary variable are read from the living objects when an answer is printed.

I hold no object alive. `living` is a weak array with the objects themselves, or nil when I come from a file. `texts` is a dictionary with the strings that a file had, or nil when I can ask the living objects. `firstIndexes` says where the elements of a collection began in its inner array, by its node, when it was not at 1. `hashes` has the identity hash of each object, to find the same object in two files. `dominators` and `ways` are computed when they are asked for the first time, and `lock` lets one process do it while the others wait.
"
Class {
	#name : 'HeapSnapshot',
	#superclass : 'Object',
	#instVars : [
		'graph',
		'classes',
		'rootNames',
		'living',
		'texts',
		'dominators',
		'ways',
		'hashes',
		'lock',
		'firstIndexes'
	],
	#category : 'Heap-Model',
	#package : 'Heap',
	#tag : 'Model'
}

{ #category : 'instance creation' }
HeapSnapshot class >> readFrom: aFile [
	"Answer the snapshot in this file. The argument is a file, or the name of one. It is a file that writeTo: made, or an image that Pharo saved: the image is read and not started, so it may be one that no longer opens. The snapshot does not know what the strings of an image say: see readWithStringsFrom:."

	^ self readFrom: aFile withStrings: false
]

{ #category : 'private' }
HeapSnapshot class >> readFrom: aFile withStrings: aBoolean [

	| file |
	file := aFile asFileReference.
	file isDirectory ifTrue: [ ^ HeapFileError new signal: 'This is a directory. An image in several files cannot be read.' ].
	^ file binaryReadStreamDo: [ :stream |
			  | start |
			  start := stream next: 4.
			  stream position: 0.
			  start = HeapImageReader signature
				  ifTrue: [
						  HeapImageReader new
							  stream: stream size: file size;
							  withStrings: aBoolean;
							  read ]
				  ifFalse: [
						  HeapFileReader new
							  stream: stream size: file size;
							  read ] ]
]

{ #category : 'instance creation' }
HeapSnapshot class >> readWithStringsFrom: aFile [
	"As readFrom:, and what the strings of an image say is read too. A file that writeTo: made has no strings."

	^ self readFrom: aFile withStrings: true
]

{ #category : 'private' }
HeapSnapshot class >> stringClassNames [

	^ #( 'ByteString' 'ByteSymbol' 'WideString' 'WideSymbol' )
]

{ #category : 'instance creation' }
HeapSnapshot class >> take [
	"Answer a snapshot of all objects of this image. The garbage is collected first."

	^ HeapCapture new snapshotFrom: thisContext sender
]

{ #category : 'instance creation' }
HeapSnapshot class >> takeWithoutPointersOf: aCollection [
	"As take, but these objects keep nothing alive. A tool gives its own windows, so that the ways and the sizes are those of an image without the tool.
	The objects are compared by identity, and get no message."

	^ HeapCapture new
		  ignore: aCollection;
		  snapshotFrom: thisContext sender
]

{ #category : 'files' }
HeapSnapshot >> addCodeTextNodesTo: aSet [
	"Add the nodes of the methods, and of the names of globals and of class variables. A name can be missing, and then its node is 0."

	| names |
	names := #( 'GlobalVariable' 'ClassVariable' ).
	self nodesDo: [ :node :class |
			class isCompiledCode ifTrue: [ aSet add: node ].
			(names includes: class name) ifTrue: [
				aSet add: (graph targetAt: (graph firstPointerOf: node) + (class variableNames indexOf: 'name')) ] ].
	aSet remove: 0 ifAbsent: [ ]
]

{ #category : 'ways' }
HeapSnapshot >> addEphemeronWaysFor: positions to: found seen: seen atMost: limit [
	"When the way goes from a key to a value, the ephemeron is needed too. Show the way through it: a program often cuts it there, and not at the key."

	positions doWithIndex: [ :position :index |
			((graph isEphemeronAt: position) and: [ found size < limit and: [ (seen includes: position) not ] ]) ifTrue: [
					seen add: position.
					(self ephemeronWayFor: position) ifNotNil: [ :way |
							found add: ((HeapPath snapshot: self positions: way , (positions allButFirst: index))
									 cutPosition: way last;
									 yourself) ] ] ]
]

{ #category : 'files' }
HeapSnapshot >> addStringNodesTo: aSet [

	| names |
	names := self class stringClassNames.
	self nodesDo: [ :node :class | (names includes: class name) ifTrue: [ aSet add: node ] ]
]

{ #category : 'ways' }
HeapSnapshot >> allWaysTo: anObject [
	"Answer the ways that would keep this object alive one after the other, if the way before was cut. See HeapObject>>#allWays."

	^ (self objectFor: anObject) ifNil: [ #(  ) ] ifNotNil: [ :object | object allWays ]
]

{ #category : 'ways' }
HeapSnapshot >> bestCutOf: positions [
	"Answer the pointer that a program would most probably cut: one behind the objects that are always there, and with a target that nothing else keeps. If something else keeps the target, the next way differs from this one only before the target, and says nothing new."

	| first |
	first := self firstCutOf: positions.
	first to: positions size do: [ :index |
			| position |
			position := positions at: index.
			(self dominators dominatorOf: (graph strongTargetAt: position)) = (graph ownerOfPointerAt: position) ifTrue: [ ^ position ] ].
	^ positions at: first
]

{ #category : 'private' }
HeapSnapshot >> classAt: node [
	"Answer the description of a class, or nil when the node is none."

	^ classes at: node ifAbsent: [ nil ]
]

{ #category : 'private' }
HeapSnapshot >> classOf: node [

	^ classes at: (graph targetAt: (graph firstPointerOf: node))
]

{ #category : 'private' }
HeapSnapshot >> classes [

	^ classes
]

{ #category : 'initialization' }
HeapSnapshot >> classes: aCollection [
	"The argument may have nils between the classes."

	classes := Dictionary new.
	aCollection do: [ :each | each ifNotNil: [ classes at: each node put: each ] ]
]

{ #category : 'accessing' }
HeapSnapshot >> dominators [
	"The tree of the holders. It is made when it is asked for the first time."

	^ lock critical: [ dominators ifNil: [ dominators := HeapDominatorTree on: graph ephemerons: self ephemeronNodes ] ]
]

{ #category : 'private' }
HeapSnapshot >> ephemeronNodes [
	"An image has a few classes of ephemerons only."

	| classNodes found |
	classNodes := (classes select: [ :class | class isEphemeron ]) keys asArray.
	found := OrderedCollection new.
	classNodes isEmpty ifTrue: [ ^ found ].
	1 to: graph size do: [ :node |
			((graph unitsOf: node) > 0 and: [ classNodes includes: (graph targetAt: (graph firstPointerOf: node)) ]) ifTrue: [
				found add: node ] ].
	^ found
]

{ #category : 'ways' }
HeapSnapshot >> ephemeronWayFor: position [
	"Answer the positions of the way through the ephemeron to the target of this pointer, or nil when that way goes through the target before."

	| slot way target |
	slot := (HeapPointer snapshot: self position: position) ephemeronPosition ifNil: [ ^ nil ].
	way := self wayToNode: (graph ownerOfPointerAt: slot).
	target := graph targetAt: position.
	(way isNil or: [ way positions anySatisfy: [ :each | (graph targetAt: each) = target ] ]) ifTrue: [ ^ nil ].
	^ way positions copyWith: slot
]

{ #category : 'ways' }
HeapSnapshot >> firstCutOf: positions [
	"Answer the index of the first pointer behind the objects that are always there and behind the frames. It is the last pointer when there is no other."

	| trunk first |
	trunk := self trunk.
	first := 1.
	1 to: positions size - 1 do: [ :index |
			| target |
			target := graph strongTargetAt: (positions at: index).
			((trunk includes: target) or: [ self isPermanent: target ]) ifTrue: [ first := index + 1 ] ].
	[ first < positions size and: [ (self classOf: (graph strongTargetAt: (positions at: first))) isContext ] ] whileTrue: [
		first := first + 1 ].
	^ first
]

{ #category : 'private' }
HeapSnapshot >> firstIndexOf: node [
	"Answer where the elements of this collection begin in its inner array, or nil when the snapshot does not know it."

	^ firstIndexes ifNotNil: [ firstIndexes at: node ifAbsent: [ 1 ] ]
]

{ #category : 'private' }
HeapSnapshot >> globalsNode [
	"Answer the node of the system dictionary, the first root."

	| node |
	node := graph targetAt: (graph firstPointerOf: graph root).
	^ node > 0 ifTrue: [ node ]
]

{ #category : 'accessing' }
HeapSnapshot >> graph [

	^ graph
]

{ #category : 'initialization' }
HeapSnapshot >> graph: aGraph [

	graph := aGraph
]

{ #category : 'comparing moments' }
HeapSnapshot >> growthSince: anOlderSnapshot [
	"Answer what changed between the two, a HeapGrowth."

	^ HeapGrowth from: anOlderSnapshot to: self
]

{ #category : 'accessing' }
HeapSnapshot >> hashes [
	"The identity hash of each object."

	^ hashes
]

{ #category : 'initialization' }
HeapSnapshot >> hashes: aWordArray [

	hashes := aWordArray
]

{ #category : 'initialization' }
HeapSnapshot >> initialize [

	super initialize.
	lock := Mutex new
]

{ #category : 'accessing' }
HeapSnapshot >> instancesOf: aClass [
	"Answer the objects of this class, without those of its subclasses. The argument is a class or its name."

	| name found |
	name := aClass isString
		        ifTrue: [ aClass ]
		        ifFalse: [ aClass name ].
	found := OrderedCollection new.
	self dominators reachedNodesDo: [ :node | (self classOf: node) name = name ifTrue: [ found add: (self objectAt: node) ] ].
	^ found asArray
]

{ #category : 'testing' }
HeapSnapshot >> isInside: node [
	"Tell whether this object holds more than nine tenths of what its holder holds."

	| holder |
	holder := self dominators dominatorOf: node.
	(holder = 0 or: [ holder = graph root ]) ifTrue: [ ^ false ].
	^ (self dominators retainedSizeOf: node) * 10 > ((self dominators retainedSizeOf: holder) * 9)
]

{ #category : 'private' }
HeapSnapshot >> isLiving [
	"Tell whether this is a snapshot of this image, so that its objects can be looked at."

	^ living isNotNil
]

{ #category : 'ways' }
HeapSnapshot >> isPermanent: node [
	"Tell whether this is a class, or the binding of a global or of a class variable. Programs change what these point to, and seldom remove them. Methods point to a binding too."

	^ (self classAt: node) isNotNil or: [ #( 'GlobalVariable' 'ClassVariable' ) includes: (self classOf: node) name ]
]

{ #category : 'accessing' }
HeapSnapshot >> largest: count [
	"Answer the objects that hold most, each with all that only it reaches. The largest one is the first. An object that is the inside of its holder is left out: it holds nearly all that its holder holds, as the array of a dictionary does."

	| found |
	found := HeapLargest of: count in: self dominators.
	self dominators reachedNodesDo: [ :node | ((found accepts: node) and: [ (self isInside: node) not ]) ifTrue: [ found add: node ] ].
	^ found nodes collect: [ :node | self objectAt: node ]
]

{ #category : 'initialization' }
HeapSnapshot >> living: aWeakArray firstIndexes: aDictionary [

	living := aWeakArray.
	firstIndexes := aDictionary
]

{ #category : 'private' }
HeapSnapshot >> livingAt: node [
	"Answer the object itself, or nil when it is dead or when it was never in this image. The answer may be any object: send it no message."

	^ (living isNil or: [ node > living size ]) ifFalse: [ living at: node ]
]

{ #category : 'private' }
HeapSnapshot >> nodeOf: anObject [
	"Compare by identity, because the object may answer `=` in its own way."

	living ifNil: [ ^ nil ].
	anObject == nil ifTrue: [ ^ nil ].
	1 to: living size do: [ :node | (living at: node) == anObject ifTrue: [ ^ node ] ].
	^ nil
]

{ #category : 'files' }
HeapSnapshot >> nodesDo: aBlock [
	"Evaluate the block with each object that is in the graph, and with its class."

	1 to: graph size do: [ :node | (graph unitsOf: node) > 0 ifTrue: [ aBlock value: node value: (self classOf: node) ] ]
]

{ #category : 'accessing' }
HeapSnapshot >> objectAt: node [

	^ HeapObject snapshot: self node: node
]

{ #category : 'accessing' }
HeapSnapshot >> objectFor: anObject [
	"Answer what this snapshot knows about a living object, or nil when the object was not there. Only for a snapshot of this image."

	^ (self nodeOf: anObject) ifNotNil: [ :node | self objectAt: node ]
]

{ #category : 'printing' }
HeapSnapshot >> printOn: aStream [

	super printOn: aStream.
	graph ifNil: [ ^ self ].
	aStream
		nextPutAll: ' of ';
		print: graph size;
		nextPutAll: ' objects'
]

{ #category : 'accessing' }
HeapSnapshot >> retainedSize [
	"Answer the memory of all objects that a root leads to, in bytes."

	^ self dominators retainedSizeOf: graph root
]

{ #category : 'accessing' }
HeapSnapshot >> root [
	"Answer an object that stands for all roots together. What it holds is what no single object holds."

	^ self objectAt: graph root
]

{ #category : 'private' }
HeapSnapshot >> rootNameAt: index [

	^ rootNames at: index
]

{ #category : 'private' }
HeapSnapshot >> rootNames [

	^ rootNames
]

{ #category : 'initialization' }
HeapSnapshot >> rootNames: anArray [

	rootNames := anArray
]

{ #category : 'accessing' }
HeapSnapshot >> size [
	"Answer the number of objects that a root leads to."

	^ self dominators reachedCount
]

{ #category : 'files' }
HeapSnapshot >> textNodesWithStrings: aBoolean [
	"Answer the nodes that have a text in a file: those with the name of code, and all strings if they are asked for."

	| nodes |
	nodes := Set new.
	self addCodeTextNodesTo: nodes.
	aBoolean ifTrue: [ self addStringNodesTo: nodes ].
	^ nodes asArray sort
]

{ #category : 'private' }
HeapSnapshot >> textOf: node [
	"Answer the characters of a string, or the class and the selector of a method or of the method of a block. Answer nil for other objects, and where the snapshot does not know."

	| object class |
	texts ifNotNil: [ ^ texts at: node ifAbsent: [ nil ] ].
	object := self livingAt: node.
	class := HeapMirror classOf: object.
	({
		 ByteString.
		 ByteSymbol.
		 WideString.
		 WideSymbol } identityIncludes: class) ifTrue: [ ^ object asString copy ].
	class == CompiledMethod ifTrue: [ ^ object printString ].
	^ class == CompiledBlock ifTrue: [ 'in ' , object method printString ]
]

{ #category : 'initialization' }
HeapSnapshot >> texts: aDictionary [

	texts := aDictionary
]

{ #category : 'ways' }
HeapSnapshot >> trunk [
	"Answer the nodes that the roots point to, and the arrays that the first one points to."

	| trunk |
	trunk := Set new.
	(graph firstPointerOf: graph root) to: (graph lastPointerOf: graph root) do: [ :position | trunk add: (graph targetAt: position) ].
	self globalsNode ifNotNil: [ :globals |
			(graph firstPointerOf: globals) to: (graph lastPointerOf: globals) do: [ :position |
					| target |
					target := graph targetAt: position.
					(target > 0 and: [ (self classOf: target) name = 'Array' ]) ifTrue: [ trunk add: target ] ] ].
	^ trunk
]

{ #category : 'ways' }
HeapSnapshot >> wayToNode: node [

	| finder |
	finder := self ways.
	(finder reaches: node) ifFalse: [ ^ nil ].
	^ HeapPath snapshot: self positions: (finder wayTo: node)
]

{ #category : 'ways' }
HeapSnapshot >> ways [
	"The shortest ways to all objects. They are found when they are asked for the first time."

	^ lock critical: [
			  ways ifNil: [
					  ways := (HeapWayFinder on: graph)
						          findAll;
						          yourself ] ]
]

{ #category : 'ways' }
HeapSnapshot >> waysToNode: node atMost: limit [
	"All ways share the part from the root to the only holder of the object. Behind it, find the shortest way, cut it, and look again, until no way is left. So cutting all pointers `cut` frees the object."

	| holder shared cuts found seen |
	holder := self dominators dominatorOf: node.
	holder = 0 ifTrue: [ ^ #(  ) ].
	shared := (self wayToNode: holder) positions.
	cuts := OrderedCollection new.
	found := OrderedCollection new.
	seen := Set new.
	[ found size < limit ] whileTrue: [
			| finder way |
			finder := HeapWayFinder on: graph.
			finder start: holder.
			cuts do: [ :cut | finder cut: cut ].
			finder findUntil: node.
			(finder reaches: node) ifFalse: [ ^ found asArray ].
			way := finder wayTo: node.
			cuts add: (self bestCutOf: way).
			found add: ((HeapPath snapshot: self positions: shared , way)
					 cutPosition: cuts last;
					 yourself).
			self
				addEphemeronWaysFor: shared , way
				to: found
				seen: seen
				atMost: limit ].
	^ found asArray
]

{ #category : 'ways' }
HeapSnapshot >> whyAlive: anObject [
	"Answer the shortest way from a root to this object, a HeapPath. Answer nil when only weak pointers lead to it, or when it was not there."

	^ (self objectFor: anObject) ifNotNil: [ :object | object whyAlive ]
]

{ #category : 'files' }
HeapSnapshot >> writeTo: aFile [
	"Write me to a file that readFrom: can read, in this image or in another one. A file with this name is replaced.
	What the strings say is not written, and neither is what the symbols say, except the names of globals, class variables and methods."

	self writeTo: aFile withStrings: false
]

{ #category : 'files' }
HeapSnapshot >> writeTo: aFile withStrings: aBoolean [

	aFile asFileReference
		ensureDelete;
		binaryWriteStreamDo: [ :stream |
				HeapFileWriter new
					snapshot: self stream: stream;
					withStrings: aBoolean;
					write ]
]

{ #category : 'files' }
HeapSnapshot >> writeWithStringsTo: aFile [
	"As writeTo:, with the text of every string and of every symbol. Give the file only to people who may see all that is in the image."

	self writeTo: aFile withStrings: true
]
