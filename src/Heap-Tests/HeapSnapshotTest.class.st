"
I test what a snapshot says about living objects: their sizes, their holders, and that nothing is sent to them. The objects are those of `HeapSampleResource`.
"
Class {
	#name : 'HeapSnapshotTest',
	#superclass : 'HeapTestCase',
	#instVars : [
		'heap',
		'objects'
	],
	#category : 'Heap-Tests-Tests',
	#package : 'Heap-Tests',
	#tag : 'Tests'
}

{ #category : 'accessing' }
HeapSnapshotTest class >> resources [

	^ { HeapSampleResource }
]

{ #category : 'private' }
HeapSnapshotTest >> assert: aHeapObject is: anObject [

	self assert: aHeapObject object identicalTo: anObject
]

{ #category : 'private' }
HeapSnapshotTest >> at: aSymbol [
	"What the snapshot knows about one of the objects."

	^ heap objectFor: (objects at: aSymbol)
]

{ #category : 'running' }
HeapSnapshotTest >> setUp [

	super setUp.
	heap := HeapSampleResource current heap.
	objects := HeapSampleResource current objects
]

{ #category : 'tests - objects' }
HeapSnapshotTest >> testClassesThatAreNotInitialized [

	| classes snapshot |
	classes := {
		           Class basicNew.
		           Metaclass basicNew.
		           Trait basicNew }.
	snapshot := HeapSnapshot take.
	1 to: classes size do: [ :index |
			| object |
			object := snapshot objectFor: (classes at: index).
			self assert: (object description beginsWith: 'the class a class without name').
			self assert: object whyAlive isNotNil ]
]

{ #category : 'tests - objects' }
HeapSnapshotTest >> testDescriptions [

	self assert: (self at: #chain) description equals: 'a HeapSampleNode'.
	self assert: (heap objectFor: (objects at: #chain) first second) description equals: 'a ByteString ''abc'''.
	self assert: (heap objectFor: HeapSampleNode) description equals: 'the class HeapSampleNode'.
	self assert: (heap objectFor: HeapSampleNode class) description equals: 'the class HeapSampleNode class'.
	self assert: (self at: #method) description equals: 'a CompiledMethod HeapSampleNode>>#first'.
	self assert: (self at: #block) description equals: 'a FullBlockClosure in HeapSampleResource>>#blockWith:'.
	self assert: heap root description equals: 'the roots'
]

{ #category : 'tests - holders' }
HeapSnapshotTest >> testDictionaryWithWeakKeysIsHeldByItsOwner [
	"Each association knows its dictionary. That does not make a living key a holder of the dictionary."

	| keys owner snapshot dictionary |
	keys := (1 to: 1000) collect: [ :index | Object new ].
	owner := Array with: WeakKeyDictionary new.
	keys do: [ :key | owner first at: key put: 1 ].
	snapshot := HeapSnapshot take.
	dictionary := snapshot objectFor: owner first.
	self assert: dictionary holder is: owner.
	self assert: dictionary retainedSize > 32000.
	self assert: (snapshot objectFor: owner) retainedSize equals: (snapshot objectFor: owner) size + dictionary retainedSize.
	self assert: (snapshot allWaysTo: owner first) size equals: 1.
	self assert: keys size equals: 1000
]

{ #category : 'tests - holders' }
HeapSnapshotTest >> testHeldObjects [

	| held |
	held := (self at: #chain) heldObjects.
	self assert: held size equals: 1.
	self assert: held first is: (objects at: #chain) first.
	self assert: held first holder equals: (self at: #chain)
]

{ #category : 'tests - objects' }
HeapSnapshotTest >> testInstancesOf [

	| nodes |
	nodes := heap instancesOf: HeapSampleNode.
	self assert: (nodes includes: (self at: #chain)).
	self assert: (heap instancesOf: 'HeapSampleNode') equals: nodes
]

{ #category : 'tests - holders' }
HeapSnapshotTest >> testLargest [

	| largest sizes |
	largest := heap largest: 20.
	self assert: largest size equals: 20.
	sizes := largest collect: [ :each | each retainedSize ].
	self assert: sizes equals: sizes sorted reversed.
	largest do: [ :each | self deny: (heap isInside: each node) ]
]

{ #category : 'tests' }
HeapSnapshotTest >> testManyEphemeronsAreFast [
	"The time once grew with the square of their number: 100,000 of them took eight times as long as none."

	| keys dictionary without with |
	keys := (1 to: 100000) collect: [ :index | Object new ].
	dictionary := IdentityDictionary new.
	keys do: [ :key | dictionary at: key put: 1 ].
	without := [ HeapSnapshot take ] timeToRun.
	dictionary := WeakKeyDictionary new.
	keys do: [ :key | dictionary at: key put: 1 ].
	with := [ HeapSnapshot take ] timeToRun.
	self assert: dictionary size equals: 100000.
	self assert: with < (without * 4)
]

{ #category : 'tests - looking changes nothing' }
HeapSnapshotTest >> testNewClassKeepsItsIndex [
	"The hash of a class is its index in the class table. With any other hash, its first instance would have a wrong class."

	| class |
	class := Class basicNew.
	HeapSnapshot take.
	1 to: 4 do: [ :slot | HeapSampleProxy slotOf: class at: slot put: (HeapMirror slotOf: HeapSampleNode at: slot) ].
	HeapSnapshot take.
	self assert: (HeapMirror classOf: class basicNew) identicalTo: class
]

{ #category : 'tests - looking changes nothing' }
HeapSnapshotTest >> testNoMessageIsSentToObjects [
	"The test resource took a snapshot with a proxy in it. Asking about it sends no message either."

	| proxy |
	proxy := (self at: #proxy) pointers last target.
	self assert: proxy className equals: 'HeapSampleProxy'.
	self assert: proxy whyAlive object equals: proxy.
	self assert: proxy allWays size equals: 1.
	proxy pointersToMe do: [ :pointer | self assert: pointer isTrueNow ].
	proxy
		printString;
		heldObjects.
	self assertEmpty: HeapSampleProxy received
]

{ #category : 'tests - objects' }
HeapSnapshotTest >> testObjectThatWasNotThere [

	self assert: (heap objectFor: Object new) isNil.
	self assert: (heap objectFor: 3) isNil.
	self assert: (heap objectFor: nil) isNil.
	self assert: (heap whyAlive: Object new) isNil.
	self assertEmpty: (heap allWaysTo: Object new)
]

{ #category : 'tests - objects' }
HeapSnapshotTest >> testPointersToMe [

	| shared holders |
	shared := heap objectFor: (objects at: #left) first.
	holders := shared pointersToMe collect: [ :pointer | pointer holder ].
	self assertCollection: holders hasSameElements: {
			(self at: #left).
			(self at: #right) }
]

{ #category : 'tests - sizes' }
HeapSnapshotTest >> testRetainedSize [
	"Three nodes of 24 bytes, and a string of 16."

	| chain |
	chain := self at: #chain.
	self assert: chain size equals: 24.
	self assert: chain retainedSize equals: 3 * 24 + 16.
	self assert: chain retainedCount equals: 4
]

{ #category : 'tests - sizes' }
HeapSnapshotTest >> testRetainedSizeOfRootIsTheSum [

	| sum |
	sum := 0.
	heap dominators reachedNodesDo: [ :node | sum := sum + (heap graph sizeOf: node) ].
	self assert: heap retainedSize equals: sum
]

{ #category : 'tests - holders' }
HeapSnapshotTest >> testSharedObjectIsHeldByTheCommonHolder [

	| shared |
	shared := heap objectFor: (objects at: #left) first.
	self deny: shared holder equals: (self at: #left).
	self deny: shared holder equals: (self at: #right).
	self assert: (self at: #left) retainedSize equals: 24
]

{ #category : 'tests - sizes' }
HeapSnapshotTest >> testSizeOfContext [

	| sizes |
	sizes := (heap instancesOf: Context) collect: [ :each | each size ] as: Set.
	self assertCollection: sizes hasSameElements: {
			(6 + 16 + 1 * 8).
			(6 + 56 + 1 * 8) }
]

{ #category : 'tests - sizes' }
HeapSnapshotTest >> testSizeOfLargeObject [
	"From 255 slots on, an object has a second header."

	self assert: (self at: #large) size equals: 300 + 2 * 8
]

{ #category : 'tests - sizes' }
HeapSnapshotTest >> testSizesAreThoseOfTheVM [
	"Compare one object of fifty with what the VM says. A context is another case, because the VM counts only the used part of its stack."

	1 to: heap graph size by: 50 do: [ :node |
			| object class |
			object := heap livingAt: node.
			class := HeapMirror classOf: object.
			(object == nil or: [ class == Context or: [ (heap graph unitsOf: node) = 0 ] ]) ifFalse: [
				self assert: (heap graph sizeOf: node) equals: (class byteSizeOfInstanceOfSize: (HeapMirror indexableSizeOf: object)) ] ]
]

{ #category : 'tests - looking changes nothing' }
HeapSnapshotTest >> testSnapshotKeepsNoObject [

	| holder weak second |
	holder := Array with: Object new.
	weak := WeakArray withAll: holder.
	second := HeapSnapshot take.
	self assert: (second objectFor: weak first) isAlive.
	holder at: 1 put: nil.
	Smalltalk garbageCollect.
	self assert: weak first isNil.
	self deny: (second instancesOf: Object) isEmpty
]

{ #category : 'tests - looking changes nothing' }
HeapSnapshotTest >> testSnapshotsAreLeftOut [
	"The resource holds a snapshot. A second one must not see it, and has the objects of the tool as garbage."

	| second |
	second := HeapSnapshot take.
	self assertEmpty: (second instancesOf: HeapSnapshot).
	self assertEmpty: (second instancesOf: HeapGraph).
	self assertEmpty: (second instancesOf: HeapCapture)
]

{ #category : 'tests - ways' }
HeapSnapshotTest >> testTwoProcessesAskAtTheSameTime [
	"The second one asks while the first one still looks for the ways, or for the holders."

	#( #whyAlive #holder ) do: [ :question |
			| fresh first other done |
			fresh := HeapSnapshot take.
			first := fresh objectFor: SystemAnnouncer.
			other := fresh objectFor: HeapSampleNode.
			done := Semaphore new.
			[
				first perform: question.
				done signal ] forkAt: Processor activePriority - 1.
			20 milliSeconds wait.
			self assert: (other perform: question) isNotNil.
			done wait ]
]

{ #category : 'tests - holders' }
HeapSnapshotTest >> testValueOfClassIsHeldByTheDictionary [
	"A class that is a global stays, so it is not the reason why the value is alive."

	| cache snapshot way |
	cache := WeakKeyDictionary new.
	cache at: HeapSampleNode put: (Array new: 10000).
	snapshot := HeapSnapshot take.
	self assert: (snapshot objectFor: cache) retainedSize > 80000.
	self assert: (snapshot objectFor: HeapSampleNode) retainedSize < 80000.
	way := snapshot whyAlive: (cache at: HeapSampleNode).
	self assert: (way goesThrough: cache).
	self assert: way steps last key equals: 'at: the class HeapSampleNode'.
	self assert: way isTrueNow
]

{ #category : 'tests - holders' }
HeapSnapshotTest >> testValueOfEphemeronIsHeldByItsKey [
	"It goes away with the ephemeron too, so its size counts for both."

	| value ephemeron |
	value := heap objectFor: (objects at: #ephemeron) value.
	self assert: value holder is: (objects at: #key).
	ephemeron := self at: #ephemeron.
	self assert: ephemeron retainedSize equals: ephemeron size + value retainedSize.
	self assert: ephemeron retainedCount equals: 2
]

{ #category : 'tests - holders' }
HeapSnapshotTest >> testValueOfEphemeronWithoutKey [

	| value |
	value := heap objectFor: (objects at: #ephemeronWithoutKey) value.
	self assert: value holder is: (objects at: #ephemeronWithoutKey)
]

{ #category : 'tests - holders' }
HeapSnapshotTest >> testValueOfObjectIsHeldByKeyAndDictionary [
	"The key and the dictionary are both needed. Both have the size, and both ways are shown."

	| cache key snapshot ways |
	cache := WeakKeyDictionary new.
	key := HeapSampleNode new.
	cache at: key put: (Array with: (Array new: 10000)).
	snapshot := HeapSnapshot take.
	self assert: (snapshot objectFor: cache) retainedSize > 80000.
	self assert: (snapshot objectFor: key) retainedSize > 80000.
	ways := snapshot allWaysTo: (cache at: key) first.
	self assert: (ways anySatisfy: [ :way | way goesThrough: cache ]).
	self assert: (ways anySatisfy: [ :way | (way goesThrough: cache) not ]).
	ways do: [ :way | self assert: way isTrueNow ].
	self assert: (ways detect: [ :way | way goesThrough: cache ]) cut name equals: 'value'
]

{ #category : 'tests - holders' }
HeapSnapshotTest >> testWeakPointerDoesNotKeep [
	"The weak array points to the inner node of the chain. The chain is its holder all the same."

	| inner pointer |
	inner := heap objectFor: (objects at: #chain) first first.
	self assert: inner holder is: (objects at: #chain) first.
	pointer := (self at: #weak) pointers last.
	self assert: pointer target equals: inner.
	self assert: pointer isWeak
]
