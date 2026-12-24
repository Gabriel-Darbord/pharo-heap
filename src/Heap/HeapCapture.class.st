"
I read all objects of the living image into the arrays of a `HeapGraph`.

I work in a process of my own, at the highest priority, while the process that asked waits: no pointer changes while I read. I send no message to the objects that I read. `HeapMirror` asks the VM for their classes and slots.

1. I collect the garbage, and make the VM write the frames of all stacks as contexts, because only contexts are objects.
2. I ask the VM for all objects. The place of an object in that array is its number.
3. I put the numbers in a hash table, `heads` and `links`, by the identity hash of the objects.
4. I count the pointers of each object, and see whether the memory is enough.
5. I write the pointers, each one as the number of its object.

What I leave out, and what the roots are, is said in `docs/what-counts.md`. In short: the snapshots, my process and the frames of the message `take` are not in the graph, and the process that asked is there as the active process.
"
Class {
	#name : 'HeapCapture',
	#superclass : 'HeapGraphMaker',
	#instVars : [
		'caller',
		'callerContext',
		'objects',
		'heads',
		'links',
		'classTable',
		'literalMethod',
		'literalArguments',
		'strings',
		'ownContexts',
		'hashes',
		'ignored',
		'behaviorKinds',
		'firstIndexes',
		'unfinishedClasses',
		'unfinishedDescriptions'
	],
	#category : 'Heap-Taking',
	#package : 'Heap',
	#tag : 'Taking'
}

{ #category : 'roots' }
HeapCapture >> addRoot: anObject named: aString [

	self addRootNode: (self nodeOf: anObject) named: aString
]

{ #category : 'private' }
HeapCapture >> bytesForObjects [
	"What an array of all objects would take, when an object takes 50 bytes."

	^ Smalltalk vm oldSpace // 50 * 8
]

{ #category : 'capturing' }
HeapCapture >> capture [

	Smalltalk garbageCollect.
	self writeStacks.
	memory require: self bytesForObjects during: [ objects := SystemNavigation default allObjectsOrNil ].
	objects ifNil: [ ^ memory signalNeeded: self bytesForObjects available: nil ].
	memory require: objects size * 24 during: [
			self fillTable.
			self countPointers.
			self collectGlobalClasses.
			self countEphemeronValues.
			self collectRoots.
			self computeOffsets ].
	self makeEdges.
	self writePointers.
	self leaveMyselfOut.
	self leaveIgnoredOut.
	self weakenObjects
]

{ #category : 'classes' }
HeapCapture >> classHashOf: node [
	"Remember a class that has no hash, because it cannot be found by it."

	| hash |
	hash := HeapMirror behaviorHashOf: (objects at: node).
	hash = 0 ifTrue: [ unfinishedClasses add: node ].
	^ hash
]

{ #category : 'counting' }
HeapCapture >> collectGlobalClasses [

	Smalltalk globals do: [ :value | (HeapMirror is: value from: Behavior) ifTrue: [ globalClasses add: (self nodeOf: value) ] ]
]

{ #category : 'roots' }
HeapCapture >> collectRoots [
	"The order matters: of two ways with the same length, the first root gives the one that is shown."

	self addRoot: Smalltalk globals named: 'Smalltalk globals'.
	self addRoot: caller named: 'active process'.
	(HeapMirror slotOf: Processor at: 1) doWithIndex: [ :list :priority |
			| process |
			process := HeapMirror slotOf: list at: 1.
			[ process == nil ] whileFalse: [
					self addRoot: process named: 'runnable process'.
					process := HeapMirror slotOf: process at: 1 ] ].
	self addRoot: Smalltalk specialObjectsArray named: 'special objects of the VM'
]

{ #category : 'counting' }
HeapCapture >> countEphemeronValues [

	ephemerons do: [ :node |
			| ephemeron key |
			ephemeron := objects at: node.
			key := self nodeOf: (HeapMirror slotOf: ephemeron at: 1).
			(self keepsValues: key) ifTrue: [
					2 to: (self slotsOf: ephemeron in: (self descriptionOf: (HeapMirror classOf: ephemeron))) do: [ :index |
					self addValue: (self nodeOf: (HeapMirror slotOf: ephemeron at: index)) ofKey: key ] ] ]
]

{ #category : 'counting' }
HeapCapture >> countPointers [
	"The pointer to the class counts as one."

	self prepareFor: objects size.
	1 to: objects size do: [ :node |
			| object class description |
			object := objects at: node.
			class := HeapMirror classOf: object.
			(self leavesOut: object of: class)
				ifTrue: [ objects at: node put: nil ]
				ifFalse: [
						description := self descriptionOf: class.
						description isBehavior ifTrue: [ self descriptionOf: object ].
						description isEphemeron ifTrue: [ ephemerons add: node ].
						description firstIndexSlot > 0 ifTrue: [ self keepFirstIndexOf: node in: description ].
						sizes at: node put: (description unitsWith: (self elementsOf: object in: description)).
						offsets at: node + 1 put: (self slotsOf: object in: description) + 1 ] ]
]

{ #category : 'classes' }
HeapCapture >> describe: aClass [
	"The variable `superclass` is the first one of a class, and `layout` the fourth."

	| description superclass |
	description := HeapClass new
		               node: (self nodeOf: aClass);
		               kind: (HeapMirror kindOf: aClass);
		               fixedSize: (HeapMirror fixedSizeOf: aClass);
		               name: (self nameOf: aClass);
		               isContext: aClass == Context;
		               yourself.
	superclass := HeapMirror slotOf: aClass at: 1.
	superclass == nil
		ifTrue: [ description isBehavior: aClass == Behavior ]
		ifFalse: [
				| inherited |
				inherited := self descriptionOf: superclass.
				description isBehavior: (aClass == Behavior or: [ inherited isBehavior ]).
				inherited fixedSize = description fixedSize ifTrue: [ description variableNames: inherited variableNames ] ].
	description variableNames ifNil: [
		description variableNames: (self variableNamesIn: (HeapMirror slotOf: aClass at: 4) size: description fixedSize) ].
	^ description
]

{ #category : 'classes' }
HeapCapture >> descriptionOf: aClass [
	"The VM gives each class a hash of its own, from 1 on, so it is a good index. A class object that nobody has initialized has none."

	| index |
	index := HeapMirror behaviorHashOf: aClass.
	index = 0 ifTrue: [ ^ self descriptionOfUnfinished: aClass ].
	index > classTable size ifTrue: [ classTable := classTable , (Array new: index) ].
	^ (classTable at: index) ifNil: [ classTable at: index put: (self describe: aClass) ]
]

{ #category : 'classes' }
HeapCapture >> descriptionOfUnfinished: aClass [

	| node |
	node := self nodeOf: aClass.
	^ (unfinishedDescriptions includesKey: node)
		  ifTrue: [ unfinishedDescriptions at: node ]
		  ifFalse: [ unfinishedDescriptions at: node put: (self describe: aClass) ]
]

{ #category : 'counting' }
HeapCapture >> elementsOf: anObject in: aHeapClass [
	"Answer how many indexed elements the object has in memory. A context has room for the whole stack of its method, 56 or 16 slots, and a bit in the header of the method tells which."

	aHeapClass isContext ifTrue: [
			^ ((self headerOf: (HeapMirror slotOf: anObject at: 4)) bitAnd: 16r20000) = 0
				  ifTrue: [ 16 ]
				  ifFalse: [ 56 ] ].
	^ HeapMirror indexableSizeOf: anObject
]

{ #category : 'numbering' }
HeapCapture >> fillTable [
	"The identity hash has 22 bits. The objects with the same one are linked together."

	| mask |
	mask := (objects size asLargerPowerOfTwo min: 1 << 22) - 1.
	heads := WordArray new: mask + 1.
	links := WordArray new: objects size.
	hashes := WordArray new: objects size.
	1 to: objects size do: [ :node |
			| object hash bucket |
			object := objects at: node.
			hash := (self hasClassesAsInstances: (HeapMirror classOf: object))
				        ifTrue: [ self classHashOf: node ]
				        ifFalse: [ HeapMirror hashOf: object ].
			hashes at: node put: hash.
			bucket := (hash bitAnd: mask) + 1.
			links at: node put: (heads at: bucket).
			heads at: bucket put: node ]
]

{ #category : 'classes' }
HeapCapture >> hasClassesAsInstances: aClass [
	"The class of an object that lives has its hash."

	| index |
	index := HeapMirror hashOf: aClass.
	index > behaviorKinds size ifTrue: [ behaviorKinds := behaviorKinds , (Array new: index) ].
	^ (behaviorKinds at: index) ifNil: [ behaviorKinds at: index put: (HeapMirror is: aClass below: Behavior) ]
]

{ #category : 'counting' }
HeapCapture >> headerOf: aCompiledCode [

	^ self literalOf: aCompiledCode at: 1
]

{ #category : 'initialization' }
HeapCapture >> ignore: aCollection [
	"Leave out the pointers of these objects, as if they had none."

	ignored := aCollection
]

{ #category : 'initialization' }
HeapCapture >> initialize [

	super initialize.
	classTable := Array new: 32768.
	behaviorKinds := Array new: 32768.
	unfinishedClasses := OrderedCollection new.
	unfinishedDescriptions := Dictionary new.
	firstIndexes := Dictionary new.
	strings := Dictionary new.
	ignored := #(  ).
	literalMethod := HeapMirror >> #literalAt:.
	literalArguments := Array new: 1
]

{ #category : 'counting' }
HeapCapture >> keepFirstIndexOf: node in: aHeapClass [
	"An integer is no object of the graph, and the collection can change after the snapshot. Most collections begin at 1."

	| index |
	index := HeapMirror slotOf: (objects at: node) at: aHeapClass firstIndexSlot.
	index == 1 ifTrue: [ ^ self ].
	firstIndexes at: node put: ((HeapMirror classOf: index) == SmallInteger ifTrue: [ index ])
]

{ #category : 'capturing' }
HeapCapture >> leaveIgnoredOut [
	"The class stays: every object of the graph has one."

	ignored do: [ :object |
			| node |
			node := self nodeOf: object.
			node > 0 ifTrue: [ (offsets at: node) + 1 to: (offsets at: node + 1) - 1 do: [ :pointer | edges at: pointer put: 0 ] ] ]
]

{ #category : 'roots' }
HeapCapture >> leaveMyselfOut [
	"Write the pointers as they would be if the process that asked ran on: it is the active one, waits for nothing, and its stack ends where it asked."

	| process |
	process := self nodeOf: caller.
	self writeSlot: 2 of: (self nodeOf: Processor) target: process.
	self writeSlot: 1 of: process target: 0.
	self writeSlot: 2 of: process target: (self nodeOf: callerContext).
	self writeSlot: 4 of: process target: 0
]

{ #category : 'testing' }
HeapCapture >> leavesOut: anObject of: aClass [
	"Tell whether the object is a snapshot, or a frame of my own stack. My stack must not be read: it changes while I run, and it holds return addresses that are no objects."

	aClass == HeapSnapshot ifTrue: [ ^ true ].
	aClass == Context ifFalse: [ ^ false ].
	ownContexts do: [ :context | context == anObject ifTrue: [ ^ true ] ].
	^ false
]

{ #category : 'counting' }
HeapCapture >> literalOf: aCompiledCode at: index [
	"As HeapMirror does it, without a new array for each of the million literals."

	literalArguments at: 1 put: index.
	^ MirrorPrimitives withReceiver: aCompiledCode andArguments: literalArguments execute: literalMethod
]

{ #category : 'classes' }
HeapCapture >> nameOf: aClass [
	"A class can answer its own message `name`, so the variable is read."

	| name |
	(HeapMirror is: aClass from: Metaclass) ifTrue: [
		^ (self nameOf: (HeapMirror slotOf: aClass at: (Metaclass allInstVarNames indexOf: 'thisClass'))) , ' class' ].
	(HeapMirror is: aClass from: Class) ifFalse: [ ^ 'a class without name' ].
	name := HeapMirror slotOf: aClass at: (Class allInstVarNames indexOf: 'name').
	^ name == nil
		  ifTrue: [ 'a class without name' ]
		  ifFalse: [ name asString copy ]
]

{ #category : 'numbering' }
HeapCapture >> nodeOf: anObject [
	"Answer the number of an object, or 0 for nil, for an immediate object and for one that is not in the graph."

	| node class |
	anObject == nil ifTrue: [ ^ 0 ].
	class := HeapMirror classOf: anObject.
	class == SmallInteger ifTrue: [ ^ 0 ].
	class == Character ifTrue: [ ^ 0 ].
	class == SmallFloat64 ifTrue: [ ^ 0 ].
	unfinishedClasses isEmpty ifFalse: [ unfinishedClasses do: [ :each | (objects at: each) == anObject ifTrue: [ ^ each ] ] ].
	node := heads at: ((HeapMirror hashOf: anObject) bitAnd: heads size - 1) + 1.
	[ node = 0 or: [ (objects at: node) == anObject ] ] whileFalse: [ node := links at: node ].
	^ node
]

{ #category : 'counting' }
HeapCapture >> slotsOf: anObject in: aHeapClass [
	"Answer how many places for pointers the object has. The header of compiled code counts as one."

	aHeapClass hasPointers ifTrue: [ ^ aHeapClass fixedSize + (HeapMirror indexableSizeOf: anObject) ].
	aHeapClass isCompiledCode ifTrue: [ ^ ((self headerOf: anObject) bitAnd: 16r7FFF) + 1 ].
	^ 0
]

{ #category : 'capturing' }
HeapCapture >> snapshotFrom: aContext [
	"Answer a snapshot of the image, where the active process stops in this context."

	| done error |
	caller := Processor activeProcess.
	callerContext := aContext.
	done := Semaphore new.
	[
		[ self capture ]
			on: Error
			do: [ :signaled | error := signaled ].
		done signal ] forkAt: Processor highestPriority named: 'Heap snapshot'.
	done wait.
	error ifNotNil: [ error signal ].
	^ HeapSnapshot new
		  graph: self graph;
		  classes: classTable , unfinishedDescriptions values;
		  rootNames: rootNames asArray;
		  hashes: hashes;
		  living: objects firstIndexes: firstIndexes;
		  yourself
]

{ #category : 'classes' }
HeapCapture >> variableNamesIn: aLayout size: size [
	"A slot can be of any class, so its name may be missing. Its index is shown then."

	| names |
	names := Array new: size.
	[
		aLayout allSlots do: [ :slot |
			slot size = 1 ifTrue: [ names at: slot index put: (strings at: slot name asString ifAbsentPut: [ slot name asString copy ]) ] ] ]
		on: Error
		do: [ ].
	^ names
]

{ #category : 'capturing' }
HeapCapture >> weakenObjects [
	"Keep what is needed to find an object again, and nothing that keeps it alive."

	| weak |
	memory require: objects size * 8 during: [ weak := WeakArray new: objects size ].
	weak
		replaceFrom: 1
		to: objects size
		with: objects
		startingAt: 1.
	objects := weak.
	heads := links := caller := callerContext := ignored := nil
]

{ #category : 'writing' }
HeapCapture >> writePointersOf: node [

	| object class |
	object := objects at: node.
	class := self descriptionOf: (HeapMirror classOf: object).
	self write: class node.
	class hasPointers ifTrue: [
			class isEphemeron ifTrue: [ ^ self writePointersOfEphemeron: object in: class ].
			1 to: class fixedSize do: [ :index | self write: (self nodeOf: (HeapMirror slotOf: object at: index)) ].
			class isWeak ifTrue: [ ^ self writeWeakPointersOf: object in: class ].
			class fixedSize + 1 to: (self slotsOf: object in: class) do: [ :index |
			self write: (self nodeOf: (HeapMirror slotOf: object at: index)) ].
			^ self ].
	class isCompiledCode ifTrue: [
		1 to: (self slotsOf: object in: class) do: [ :index | self write: (self nodeOf: (self literalOf: object at: index)) ] ]
]

{ #category : 'writing' }
HeapCapture >> writePointersOfEphemeron: anObject in: aHeapClass [
	"The first slot has the key. See HeapGraphMaker."

	| key byKey |
	key := self nodeOf: (HeapMirror slotOf: anObject at: 1).
	byKey := self keepsValues: key.
	self writeWeak: key.
	2 to: (self slotsOf: anObject in: aHeapClass) do: [ :index |
			| target |
			target := self nodeOf: (HeapMirror slotOf: anObject at: index).
			byKey
				ifTrue: [ self writeWeak: target ]
				ifFalse: [ self write: target ] ]
]

{ #category : 'capturing' }
HeapCapture >> writeStacks [
	"Make the VM write the frames of all processes as contexts, because only contexts are objects. Asking for the sender of a frame would make its context too, but one that still reads the stack of the VM. The VM then counts one slot too many in some of them, and that slot is a return address and no object."

	| context |
	Smalltalk vm voidCogVMState.
	ownContexts := OrderedCollection new.
	context := thisContext.
	[ context isNil ] whileFalse: [
			ownContexts add: context.
			context := context sender ]
]

{ #category : 'writing' }
HeapCapture >> writeWeakPointersOf: anObject in: aHeapClass [

	aHeapClass fixedSize + 1 to: (self slotsOf: anObject in: aHeapClass) do: [ :index |
	self writeWeak: (self nodeOf: (HeapMirror slotOf: anObject at: index)) ]
]
