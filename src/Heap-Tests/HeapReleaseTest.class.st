"
I test the assertions for tests: what they accept, what they refuse, and what the message of a failure says.
"
Class {
	#name : 'HeapReleaseTest',
	#superclass : 'HeapTestCase',
	#category : 'Heap-Tests-Tests',
	#package : 'Heap-Tests',
	#tag : 'Tests'
}

{ #category : 'private' }
HeapReleaseTest >> failureOf: aBlock [
	"Answer the message of the assertion that fails in the block."

	^ [
		  aBlock value.
		  self fail: 'The assertion should fail' ]
		  on: TestFailure
		  do: [ :failure | failure messageText ]
]

{ #category : 'running' }
HeapReleaseTest >> tearDown [

	HeapSampleNode kept: nil.
	super tearDown
]

{ #category : 'tests' }
HeapReleaseTest >> testBlockWithoutObject [

	self
		should: [ self assertReleased: [ 3 ] ]
		raise: Error
		whoseDescriptionIncludes: 'must answer the object'
		description: 'A number has no life of its own'
]

{ #category : 'tests' }
HeapReleaseTest >> testInstancesAreLeft [

	| text |
	text := self failureOf: [
			        self
				        assert: [
						        HeapSampleNode kept: {
								        HeapSampleNode new.
								        HeapSampleNode new } ]
				        leavesNoInstanceOf: HeapSampleNode ].
	self assert: (text beginsWith: 'a HeapSampleNode is still alive, and 1 more')
]

{ #category : 'tests' }
HeapReleaseTest >> testKeptByOwnVariable [

	| mine text |
	text := self failureOf: [ self assertReleased: [ mine := HeapSampleNode new ] ].
	self assert: (text beginsWith: 'a HeapSampleNode is still alive').
	self assert: mine isNotNil
]

{ #category : 'tests' }
HeapReleaseTest >> testNoInstanceIsLeft [

	| older |
	older := HeapSampleNode new.
	self assert: [ 5 timesRepeat: [ HeapSampleNode new ] ] leavesNoInstanceOf: HeapSampleNode.
	self assert: older isNotNil
]

{ #category : 'tests' }
HeapReleaseTest >> testNotReleased [

	| text |
	text := self failureOf: [
			        self assertReleased: [
					        HeapSampleNode
						        kept: HeapSampleNode new;
						        kept ] ].
	self assert: (text beginsWith: 'a HeapSampleNode is still alive').
	self assert: (text includesSubstring: 'at: #Kept')
]

{ #category : 'tests' }
HeapReleaseTest >> testReleased [

	self assertReleased: [ HeapSampleNode new ].
	self assertReleased: [ HeapSampleNode first: (OrderedCollection with: 1) second: nil ]
]

{ #category : 'tests' }
HeapReleaseTest >> testReleasedByAnotherProcess [
	"A finalizer, or a process that cleans up, may let the object go a moment later."

	self assertReleased: [
			HeapSampleNode kept: HeapSampleNode new.
			[
				20 milliSeconds wait.
				HeapSampleNode kept: nil ] fork.
			HeapSampleNode kept ]
]
