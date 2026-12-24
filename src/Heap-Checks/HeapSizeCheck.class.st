"
I compare a retained size with the memory that really becomes free.

	HeapSizeCheck new run: 17

takes a snapshot, chooses an object by chance, writes nil over every pointer that keeps it, collects the garbage, and writes one line to the standard output:

	17 OrderedCollection cut 1 said 1392 freed 1392 passed over 0

The number is the seed of the choice. **This destroys the image**: the object may be one that Pharo needs. So `checks/sizes.sh` starts a new process for each number, and the process ends without saving.

I choose again when a pointer to the object cannot be cut: an object cannot lose its class, and a root is always there. `passed over` counts these.

I run at the highest priority, from the snapshot to the measure, so no other process makes or frees an object. What I need for the measure is made before the cut.

So the process that finalizes does not run either. When the key of an ephemeron dies, the VM puts the ephemeron in a queue, and from then on the ephemeron keeps the key, until somebody has finalized it. I empty this queue myself. I do not send `mourn`, because a finalizer makes and frees other objects. I only write nil over the key and the values, as the snapshot says that they go away. The VM alone decides which keys are dead.

`ownValues` has the ephemerons that keep their values when the key dies, because the key is a class that is a global. See `HeapGraphMaker`.
"
Class {
	#name : 'HeapSizeCheck',
	#superclass : 'Object',
	#instVars : [
		'random',
		'heap',
		'object',
		'passedOver',
		'least',
		'ownValues'
	],
	#category : 'Heap-Checks',
	#package : 'Heap-Checks'
}

{ #category : 'choosing' }
HeapSizeCheck >> canFree [

	^ self pointersToCut allSatisfy: [ :pointer | HeapScissors new canCut: pointer ]
]

{ #category : 'choosing' }
HeapSizeCheck >> choose [

	passedOver := 0.
	[
		object := heap objectAt: (random nextInteger: heap graph size).
		object isReached and: [ object retainedSize >= least and: [ object isAlive and: [ self canFree ] ] ] ] whileFalse: [
		(object isReached and: [ object retainedSize >= least ]) ifTrue: [ passedOver := passedOver + 1 ] ]
]

{ #category : 'finalizing' }
HeapSizeCheck >> ephemeronsWithOwnValues [
	"The second slot of an ephemeron has its first value."

	| graph nodes |
	graph := heap graph.
	nodes := heap ephemeronNodes reject: [ :node | graph isWeakAt: (graph firstPointerOf: node) + 2 ].
	^ HeapMirror weakCopyOf: (nodes collect: [ :node | (heap objectAt: node) object ])
]

{ #category : 'finalizing' }
HeapSizeCheck >> finish: anEphemeron [
	"The queue can have weak arrays too. They have lost their elements already."

	| class |
	class := HeapMirror classOf: anEphemeron.
	class isEphemeronClass ifFalse: [ ^ self ].
	HeapScissors slotOf: anEphemeron at: 1 put: nil.
	(self hasOwnValues: anEphemeron) ifTrue: [ ^ self ].
	2 to: (HeapMirror fixedSizeOf: class) do: [ :index | HeapScissors slotOf: anEphemeron at: index put: nil ]
]

{ #category : 'finalizing' }
HeapSizeCheck >> finishEphemerons [
	"A key can have been the only one that kept another key, so look again until the queue stays empty."

	| ephemeron found |
	[
		Smalltalk garbageCollect.
		found := false.
		[ (ephemeron := FinalizationProcess primitiveFetchMourner) isNil ] whileFalse: [
				found := true.
				self finish: ephemeron ].
		found ] whileTrue
]

{ #category : 'measuring' }
HeapSizeCheck >> freeObject [
	"Cut the object loose, and answer how many bytes became free. No block between the two measures: it would make a context of this frame, and that is an object."

	| pointers scissors before after |
	pointers := self pointersToCut.
	ownValues := self ephemeronsWithOwnValues.
	scissors := HeapScissors new.
	self finishEphemerons.
	before := self usedMemory.
	before := self usedMemory.
	1 to: pointers size do: [ :index | scissors cut: (pointers at: index) ].
	self finishEphemerons.
	after := self usedMemory.
	^ before - after
]

{ #category : 'running' }
HeapSizeCheck >> freedBytes [
	"Cut the object loose, and answer how many bytes became free."

	| freed |
	heap dominators.
	self runAlone: [ freed := self freeObject ].
	^ freed
]

{ #category : 'finalizing' }
HeapSizeCheck >> hasOwnValues: anEphemeron [

	1 to: ownValues size do: [ :index | (ownValues at: index) == anEphemeron ifTrue: [ ^ true ] ].
	^ false
]

{ #category : 'initialization' }
HeapSizeCheck >> heap: aSnapshot object: aHeapObject [
	"Measure this object, in place of one chosen by chance."

	heap := aSnapshot.
	object := aHeapObject
]

{ #category : 'measuring' }
HeapSizeCheck >> measure: aNumber [

	| cuts freed |
	cuts := self pointersToCut size.
	freed := self freeObject.
	self show: ('{1} {2} cut {3} said {4} freed {5} passed over {6}' format: {
				 aNumber.
				 object className.
				 cuts.
				 object retainedSize.
				 freed.
				 passedOver })
]

{ #category : 'choosing' }
HeapSizeCheck >> pointersToCut [
	"The pointers from objects that the chosen one holds go away with it."

	^ object pointersToMe reject: [ :pointer |
		  pointer isWeak or: [ pointer holder isReached not or: [ heap dominators is: pointer holder node heldBy: object node ] ] ]
]

{ #category : 'running' }
HeapSizeCheck >> run: aNumber [

	self run: aNumber atLeast: 0
]

{ #category : 'running' }
HeapSizeCheck >> run: aNumber atLeast: bytes [
	"Choose among the objects that hold this much. Most objects of an image are small. No other process runs from the snapshot to the measure, because it could give an object more to hold.
	An image that starts can have ephemerons that wait for the process that finalizes. This process has a higher priority than mine, so it does its work during the first garbage collection."

	random := Random seed: aNumber.
	least := bytes.
	Smalltalk garbageCollect.
	self runAlone: [
			heap := HeapSnapshot take.
			heap dominators.
			self choose.
			self measure: aNumber ]
]

{ #category : 'running' }
HeapSizeCheck >> runAlone: aBlock [
	"At the highest priority no other process runs."

	| done |
	done := Semaphore new.
	[
		aBlock value.
		done signal ] forkAt: Processor highestPriority.
	done wait
]

{ #category : 'measuring' }
HeapSizeCheck >> show: aString [

	Stdio stdout
		nextPutAll: aString;
		lf;
		flush
]

{ #category : 'measuring' }
HeapSizeCheck >> usedMemory [
	"What survives the garbage collection may still be in the young space."

	| vm |
	vm := Smalltalk vm.
	3 timesRepeat: [ Smalltalk garbageCollect ].
	^ vm oldSpace - vm freeOldSpaceSize + vm youngSpaceSize
]
