"
I test the ways to the objects of `HeapSampleResource`: the names on each step, the other ways, and where to cut them.
"
Class {
	#name : 'HeapPathTest',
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
HeapPathTest class >> resources [

	^ { HeapSampleResource }
]

{ #category : 'private' }
HeapPathTest >> lastStepTo: anObject [

	^ (heap whyAlive: anObject) steps last key
]

{ #category : 'running' }
HeapPathTest >> setUp [

	super setUp.
	heap := HeapSampleResource current heap.
	objects := HeapSampleResource current objects
]

{ #category : 'tests' }
HeapPathTest >> testAllWays [
	"Two nodes point to the shared one, so there are two ways. Each has the pointer that has to be cut."

	| ways holders |
	ways := heap allWaysTo: (objects at: #left) first.
	self assert: ways size equals: 2.
	holders := ways collect: [ :way | way pointers last holder object ].
	self assertCollection: holders hasSameElements: {
			(objects at: #left).
			(objects at: #right) }
]

{ #category : 'tests' }
HeapPathTest >> testAllWaysAreCutAtTheirOwnPointer [
	"Two nodes point to the hub, and only the hub points to the object. The ways differ only before the hub, so one way is enough, and it is cut at the hub."

	| ways hub |
	hub := (objects at: #hubLeft) first.
	ways := heap allWaysTo: hub first.
	self assert: ways size equals: 1.
	self assert: ways first cut holder object identicalTo: hub
]

{ #category : 'tests' }
HeapPathTest >> testCutWayIsNoLongerTrue [

	| kept way |
	kept := HeapSampleNode first: HeapSampleNode new second: nil.
	way := HeapSnapshot take whyAlive: kept first.
	self assert: way isTrueNow.
	kept first: nil.
	self deny: way isTrueNow
]

{ #category : 'tests' }
HeapPathTest >> testNameOfClassVariable [
	"The dictionary is held by a class variable, and by the test resource."

	| way |
	way := (heap allWaysTo: objects) detect: [ :each | each goesThrough: HeapSampleNode ].
	self assert: way steps last key equals: 'class variables at: #Kept'.
	self assert: way cut name equals: 'value'.
	self assert: way cut holder className equals: 'ClassVariable'
]

{ #category : 'tests' }
HeapPathTest >> testNameOfEphemeronValue [

	self
		assert: (self lastStepTo: (objects at: #ephemeron) value)
		equals: 'value that a WeakKeyAssociation a HeapSampleNode keeps with it'
]

{ #category : 'tests' }
HeapPathTest >> testNameOfIndex [

	self assert: (self lastStepTo: (objects at: #ordered) last) equals: 'at: 3'
]

{ #category : 'tests' }
HeapPathTest >> testNameOfIndexStays [
	"The collection changes after the snapshot, and the way does not."

	| kept way text |
	kept := OrderedCollection withAll: ((1 to: 5) collect: [ :each | HeapSampleNode new ]).
	kept removeFirst.
	way := HeapSnapshot take whyAlive: kept third.
	text := way printString.
	self assert: way steps last key equals: 'at: 3'.
	kept removeFirst: 2.
	self assert: way printString equals: text
]

{ #category : 'tests' }
HeapPathTest >> testNameOfKey [

	self assert: (self lastStepTo: (objects at: #chain)) equals: 'at: #chain'
]

{ #category : 'tests' }
HeapPathTest >> testNameOfMethod [

	self assert: (self lastStepTo: (objects at: #method)) equals: 'method'
]

{ #category : 'tests' }
HeapPathTest >> testNameOfTemporaryVariableInBlock [

	| pointer |
	pointer := (heap objectFor: (objects at: #block)) pointers last.
	self assert: pointer name equals: 'temporary variable outsideNode'
]

{ #category : 'tests' }
HeapPathTest >> testNameOfTemporaryVariableInFrame [

	| local |
	local := HeapSampleNode new.
	self assert: (HeapSnapshot take whyAlive: local) steps last key equals: 'temporary variable local'
]

{ #category : 'tests' }
HeapPathTest >> testNameOfVariable [

	self assert: (self lastStepTo: (objects at: #left) first) equals: 'second'.
	self assert: (self lastStepTo: (objects at: #chain) first) equals: 'first'
]

{ #category : 'tests' }
HeapPathTest >> testObjectWithoutWay [
	"Only a weak array points to the string when the garbage is collected. An object that stays without a way is a part of the tool."

	| garbage |
	garbage := heap graph size to: 1 by: -1.
	garbage := garbage detect: [ :node | (heap graph unitsOf: node) > 0 and: [ (heap dominators reaches: node) not ] ].
	garbage := heap objectAt: garbage.
	self deny: garbage isReached.
	self assert: garbage whyAlive isNil.
	self assert: garbage holder isNil.
	self assertEmpty: garbage allWays
]

{ #category : 'tests' }
HeapPathTest >> testWayEndsAtTheObject [

	| way |
	way := heap whyAlive: (objects at: #ordered) last.
	self assert: way pointers first isFromRoot.
	self assert: way object object identicalTo: (objects at: #ordered) last.
	self assert: (way goesThrough: (objects at: #ordered)).
	way pointers overlappingPairsDo: [ :one :next | self assert: one target equals: next holder ].
	way pointers do: [ :pointer | self deny: pointer isWeak ]
]

{ #category : 'tests' }
HeapPathTest >> testWaysAreTrueNow [

	| kept |
	kept := HeapSampleNode new.
	self assert: (HeapSnapshot take whyAlive: kept) isTrueNow
]
