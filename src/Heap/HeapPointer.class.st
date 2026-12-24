"
I am one pointer of a snapshot: it goes from a `holder` to a `target`, and `name` says which variable, index or literal of the holder it is.

The class of an object is a pointer too, named `class`. The pointers of the roots have the root of the graph as their holder.

	(heap whyAlive: aMorph) pointers last name ""'[3]'""

`isTrueNow` looks at the living objects, and tells whether the pointer is still there.
"
Class {
	#name : 'HeapPointer',
	#superclass : 'Object',
	#instVars : [
		'snapshot',
		'position',
		'holderNode'
	],
	#category : 'Heap-Model',
	#package : 'Heap',
	#tag : 'Model'
}

{ #category : 'instance creation' }
HeapPointer class >> snapshot: aSnapshot position: position [

	^ self new
		  setSnapshot: aSnapshot position: position;
		  yourself
]

{ #category : 'accessing' }
HeapPointer >> ephemeron [
	"For a pointer from a key to a value, answer the ephemeron with this key and this value, or nil."

	^ self ephemeronPosition ifNotNil: [ :slot | snapshot objectAt: (snapshot graph ownerOfPointerAt: slot) ]
]

{ #category : 'accessing' }
HeapPointer >> ephemeronPosition [
	"For a pointer from a key to a value, answer the position of the slot of the ephemeron that has this value, or nil."

	| graph target |
	graph := snapshot graph.
	target := graph targetAt: position.
	graph pointersTo: holderNode do: [ :each |
			| owner |
			owner := graph ownerOfPointerAt: each.
			(owner < graph root and: [ (snapshot classOf: owner) isEphemeron and: [ each = ((graph firstPointerOf: owner) + 1) ] ])
				ifTrue: [ each + 1 to: (graph lastPointerOf: owner) do: [ :other | (graph targetAt: other) = target ifTrue: [ ^ other ] ] ] ].
	^ nil
]

{ #category : 'accessing' }
HeapPointer >> holder [

	^ snapshot objectAt: holderNode
]

{ #category : 'accessing' }
HeapPointer >> index [
	"Answer the place of the slot in the holder. The class is at 0."

	^ position - (snapshot graph firstPointerOf: holderNode)
]

{ #category : 'testing' }
HeapPointer >> isFrameNow: aContext [

	| frame |
	frame := thisContext.
	[ frame isNil ] whileFalse: [
			frame == aContext ifTrue: [ ^ true ].
			frame := frame sender ].
	^ false
]

{ #category : 'testing' }
HeapPointer >> isFrameOfActiveProcess [
	"The process that runs has no frame in its variable `suspendedContext`, but the snapshot shows it as if it had."

	^ self holder object == Processor activeProcess and: [ self name = 'suspendedContext' ]
]

{ #category : 'testing' }
HeapPointer >> isFromEphemeron [
	"Tell whether the holder is an ephemeron and the target its value. Then the pointer keeps the target as long as the key is alive."

	^ self isFromRoot not and: [
		  self index > 1 and: [ (snapshot classOf: holderNode) isEphemeron and: [ (snapshot graph targetAt: position) > 0 ] ] ]
]

{ #category : 'testing' }
HeapPointer >> isFromKey [
	"Tell whether the holder is the key of an ephemeron and the target a value. The ephemeron keeps the value as long as the key is alive, so the key keeps it, and no variable of the key shows it."

	^ snapshot graph isEphemeronAt: position
]

{ #category : 'testing' }
HeapPointer >> isFromRoot [

	^ holderNode = snapshot graph root
]

{ #category : 'testing' }
HeapPointer >> isRootNow: anObject [
	"A process stays a root as long as it can run."

	anObject == Smalltalk globals ifTrue: [ ^ true ].
	anObject == Smalltalk specialObjectsArray ifTrue: [ ^ true ].
	^ (HeapMirror classOf: anObject) == Process and: [ anObject isTerminated not ]
]

{ #category : 'testing' }
HeapPointer >> isTrueNow [
	"Look at the living objects, and tell whether the pointer is still there. This sends no message to them, except to contexts."

	| holder target |
	target := self target object.
	target == nil ifTrue: [ ^ false ].
	self isFromRoot ifTrue: [ ^ self isRootNow: target ].
	self isFromKey ifTrue: [ ^ self ephemeron isNotNil and: [ self isValueNow: target ] ].
	holder := self holder object.
	holder == nil ifTrue: [ ^ false ].
	self index = 0 ifTrue: [ ^ (HeapMirror classOf: holder) == target ].
	self isFrameOfActiveProcess ifTrue: [ ^ self isFrameNow: target ].
	(snapshot classOf: holderNode) isContext ifTrue: [ ^ (self slotOfContext: holder) == target ].
	(snapshot classOf: holderNode) isCompiledCode ifTrue: [ ^ (HeapMirror literalOf: holder at: self index) == target ].
	^ (HeapMirror slotOf: holder at: self index) == target
]

{ #category : 'testing' }
HeapPointer >> isValueNow: target [
	"Tell whether the ephemeron still has this key and this value."

	| ephemeron |
	ephemeron := self ephemeron object.
	(ephemeron == nil or: [ (HeapMirror slotOf: ephemeron at: 1) ~~ self holder object ]) ifTrue: [ ^ false ].
	2 to: self ephemeron heapClass fixedSize + (HeapMirror indexableSizeOf: ephemeron) do: [ :slot |
	(HeapMirror slotOf: ephemeron at: slot) == target ifTrue: [ ^ true ] ].
	^ false
]

{ #category : 'testing' }
HeapPointer >> isWeak [
	"Tell whether the pointer does not keep its target alive."

	^ (snapshot graph isWeakAt: position) and: [ self isFromEphemeron not ]
]

{ #category : 'accessing' }
HeapPointer >> name [
	"Answer how a program calls the slot."

	| class |
	self isFromRoot ifTrue: [ ^ snapshot rootNameAt: self index + 1 ].
	self index = 0 ifTrue: [ ^ 'class' ].
	self isFromKey ifTrue: [
			^ self ephemeron
				  ifNil: [ 'value of an ephemeron' ]
				  ifNotNil: [ :ephemeron | 'value that ' , ephemeron description , ' keeps with it' ] ].
	class := snapshot classOf: holderNode.
	self index > class fixedSize ifTrue: [ self temporaryName ifNotNil: [ :name | ^ name ] ].
	^ class nameOfSlot: self index
]

{ #category : 'accessing' }
HeapPointer >> position [
	"The place of the pointer in the graph of the snapshot."

	^ position
]

{ #category : 'printing' }
HeapPointer >> printOn: aStream [

	aStream
		nextPutAll: self holder description;
		space;
		nextPutAll: self name;
		nextPutAll: ' -> ';
		nextPutAll: self target description.
	self isWeak ifTrue: [ aStream nextPutAll: ' (weak)' ].
	self isFromEphemeron ifTrue: [ aStream nextPutAll: ' (while the key is alive)' ]
]

{ #category : 'initialization' }
HeapPointer >> setSnapshot: aSnapshot position: anInteger [

	snapshot := aSnapshot.
	position := anInteger.
	holderNode := aSnapshot graph ownerOfPointerAt: anInteger
]

{ #category : 'testing' }
HeapPointer >> slotOfContext: aContext [
	"The VM may have the frame of this context on its own stack, and then the slots in memory are old. The messages of the context ask the VM."

	self index = 1 ifTrue: [ ^ aContext sender ].
	^ self index <= Context instSize
		  ifTrue: [ aContext instVarAt: self index ]
		  ifFalse: [ aContext basicAt: self index - Context instSize ]
]

{ #category : 'accessing' }
HeapPointer >> target [

	^ snapshot objectAt: (snapshot graph targetAt: position)
]

{ #category : 'accessing' }
HeapPointer >> temporaryName [
	"Answer the name of a variable of a frame, or of a variable that a block took from outside. Answer nil when the snapshot does not know it: the names come from the source of the method, and only the living object shows which one it is. A block has no names, but the frame that would run it has."

	| class object target name |
	class := snapshot classOf: holderNode.
	(class isContext or: [ class name endsWith: 'BlockClosure' ]) ifFalse: [ ^ nil ].
	object := self holder object.
	object == nil ifTrue: [ ^ nil ].
	target := self target object.
	name := [
		        | frame |
		        frame := class isContext
			                 ifTrue: [ object ]
			                 ifFalse: [ object asContextWithSender: nil ].
		        self variableOf: frame with: target ]
		        on: Error
		        do: [ nil ].
	^ name ifNotNil: [ 'temporary variable ' , name ]
]

{ #category : 'accessing' }
HeapPointer >> variableNamesOf: aContext [
	"Pharo 13 has another name for this message."

	^ (aContext respondsTo: #temporaryVariableNames)
		  ifTrue: [ aContext temporaryVariableNames ]
		  ifFalse: [ aContext tempNames ]
]

{ #category : 'accessing' }
HeapPointer >> variableOf: aContext with: anObject [
	"A name that the frame has not reached yet cannot be read."

	^ (self variableNamesOf: aContext)
		  detect: [ :name |
				  [ (aContext tempNamed: name) == anObject ]
					  on: Error
					  do: [ false ] ]
		  ifNone: [ nil ]
]
