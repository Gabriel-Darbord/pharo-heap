"
I tell whether objects go away, and why they do not. The assertions of `Heap-SUnit` use me.

	| check |
	check := HeapReleaseCheck new.
	check watchValueOf: [ OrderedCollection new ].
	check isReleased. ""true""

I keep the objects in a weak array only. I collect the garbage several times and wait a little in between, because a finalizer or another process may need its turn before it lets an object go. As soon as all objects are gone I answer.

Only when an object stays do I take a snapshot. An object that no way leads to in the snapshot counts as released: it is garbage that the VM did not collect yet. `failureText` shows the ways that keep the others.
"
Class {
	#name : 'HeapReleaseCheck',
	#superclass : 'Object',
	#instVars : [
		'watched',
		'context',
		'ways'
	],
	#category : 'Heap-Checking',
	#package : 'Heap',
	#tag : 'Checking'
}

{ #category : 'initialization' }
HeapReleaseCheck >> context: aContext [
	"The snapshot shows the active process as if it had stopped in this context. So the frames of an assertion do not count."

	context := aContext
]

{ #category : 'accessing' }
HeapReleaseCheck >> failureText [

	^ String streamContents: [ :stream |
			  stream
				  nextPutAll: ways first object description;
				  nextPutAll: ' is still alive'.
			  self numberOfLeft > 1 ifTrue: [
					  stream
						  nextPutAll: ', and ';
						  print: self numberOfLeft - 1;
						  nextPutAll: ' more' ].
			  stream nextPutAll: '. What keeps it:'.
			  ways do: [ :way |
					  stream
						  cr;
						  cr;
						  print: way ] ]
]

{ #category : 'private' }
HeapReleaseCheck >> findWays [

	| heap |
	heap := HeapCapture new snapshotFrom: (context ifNil: [ thisContext sender ]).
	1 to: watched size do: [ :index |
	ways isEmpty ifTrue: [ (heap objectFor: (watched at: index)) ifNotNil: [ :object | ways := object allWaysAtMost: 3 ] ] ]
]

{ #category : 'initialization' }
HeapReleaseCheck >> initialize [

	super initialize.
	watched := WeakArray new.
	ways := #(  )
]

{ #category : 'testing' }
HeapReleaseCheck >> isGone [

	1 to: watched size do: [ :index | (watched at: index) == nil ifFalse: [ ^ false ] ].
	^ true
]

{ #category : 'testing' }
HeapReleaseCheck >> isReleased [

	1 to: self numberOfRounds do: [ :round |
			Smalltalk garbageCollect.
			self isGone ifTrue: [ ^ true ].
			(Delay forMilliseconds: round * 5) wait ].
	self findWays.
	^ ways isEmpty
]

{ #category : 'private' }
HeapReleaseCheck >> numberOfLeft [

	| count |
	count := 0.
	1 to: watched size do: [ :index | (watched at: index) == nil ifFalse: [ count := count + 1 ] ].
	^ count
]

{ #category : 'accessing' }
HeapReleaseCheck >> numberOfRounds [
	"Ten rounds wait about a quarter of a second. Only an object that stays costs that."

	^ 10
]

{ #category : 'watching' }
HeapReleaseCheck >> watchInstancesOf: aClass madeBy: aBlock [
	"Evaluate the block. The instances of the class that were not there before must go away."

	| old |
	old := WeakIdentitySet withAll: aClass allInstances.
	aBlock value.
	watched := WeakArray withAll: (aClass allInstances reject: [ :each | old includes: each ])
]

{ #category : 'watching' }
HeapReleaseCheck >> watchValueOf: aBlock [
	"Evaluate the block. Its value must go away."

	watched := WeakArray with: aBlock value.
	(HeapMirror isImmediate: (watched at: 1)) | ((watched at: 1) == nil) ifTrue: [
		self error: 'The block must answer the object that has to go away.' ]
]

{ #category : 'accessing' }
HeapReleaseCheck >> ways [
	"Answer the ways to the first object that stays."

	^ ways
]
