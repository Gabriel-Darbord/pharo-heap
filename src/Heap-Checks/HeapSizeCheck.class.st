"
I compare a retained size with the memory that really becomes free.

	HeapSizeCheck new run: 17

takes a snapshot, chooses an object by chance, writes nil over every pointer that keeps it, collects the garbage, and writes one line to the standard output:

	17 OrderedCollection cut 1 said 1392 freed 1392 passed over 0

The number is the seed of the choice. **This destroys the image**: the object may be one that Pharo needs. So `checks/sizes.sh` starts a new process for each number, and the process ends without saving.

I choose again when a pointer to the object cannot be cut: an object cannot lose its class, and a root is always there. `passed over` counts these.

I measure at the highest priority, so no other process makes or frees an object. What I need for the measure is made before the cut.
"
Class {
	#name : 'HeapSizeCheck',
	#superclass : 'Object',
	#instVars : [
		'random',
		'heap',
		'object',
		'passedOver',
		'least'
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

{ #category : 'measuring' }
HeapSizeCheck >> measure: aNumber [
	"No block between the two measures: it would make a context of this frame, and that is an object."

	| pointers before after scissors |
	pointers := self pointersToCut.
	scissors := HeapScissors new.
	before := self usedMemory.
	before := self usedMemory.
	1 to: pointers size do: [ :index | scissors cut: (pointers at: index) ].
	after := self usedMemory.
	self show:
		aNumber printString , ' ' , object className , ' cut ' , pointers size printString , ' said ' , object retainedSize printString
		, ' freed ' , (before - after) printString , ' passed over ' , passedOver printString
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
	"Choose among the objects that hold this much. Most objects of an image are small."

	| done |
	random := Random seed: aNumber.
	least := bytes.
	heap := HeapSnapshot take.
	heap dominators.
	self choose.
	done := Semaphore new.
	[
		self measure: aNumber.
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
