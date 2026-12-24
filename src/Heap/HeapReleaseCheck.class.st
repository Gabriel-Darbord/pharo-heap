"
I tell whether objects go away, and why they do not. The assertions of `Heap-SUnit` use me.

	| check |
	check := HeapReleaseCheck new.
	check watchValueOf: [ OrderedCollection new ].
	check isReleased. ""true""

I keep the objects in a weak array only. I collect the garbage several times and wait in between, see `HeapPause`, because a finalizer, another process or an alarm may need its turn before it lets an object go. As soon as all objects are gone I answer. An object that stays costs the whole `patience`.

Only then do I take a snapshot. An object that no way leads to in the snapshot counts as released: it is garbage that the VM did not collect yet. So does one that went away while I looked for the ways. `failureText` shows the ways that keep the others.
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
HeapReleaseCheck >> isGoneNow [

	Smalltalk garbageCollect.
	^ self isGone
]

{ #category : 'testing' }
HeapReleaseCheck >> isReleased [

	self waitUntilGone ifTrue: [ ^ true ].
	self findWays.
	self isGoneNow ifTrue: [ ways := #(  ) ].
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
HeapReleaseCheck >> patience [
	"How many milliseconds an object has to go away. The alarm of a cursor keeps a closed window for a little more than one second."

	^ 3000
]

{ #category : 'private' }
HeapReleaseCheck >> waitUntilGone [
	"Look often in the beginning, because most objects go away at once."

	| end pause |
	end := Time microsecondClockValue + (self patience * 1000).
	pause := 5.
	[ self isGoneNow ] whileFalse: [
			Time microsecondClockValue > end ifTrue: [ ^ false ].
			HeapPause new milliseconds: pause.
			pause := pause * 2 min: 200 ].
	^ true
]

{ #category : 'watching' }
HeapReleaseCheck >> watchInstancesOf: aClass madeBy: aBlock [
	"Evaluate the block. The instances of the class that were not there before must go away. They get no message."

	| old |
	old := HeapObjectSet on: aClass allInstances.
	aBlock value.
	watched := HeapMirror weakCopyOf: (aClass allInstances reject: [ :each | old includes: each ])
]

{ #category : 'watching' }
HeapReleaseCheck >> watchValueOf: aBlock [
	"Evaluate the block. Its value must go away."

	watched := WeakArray with: aBlock value.
	(HeapMirror isImmediate: watched first) | (watched first == nil) ifTrue: [
		self error: 'The block must answer the object that has to go away.' ]
]

{ #category : 'accessing' }
HeapReleaseCheck >> ways [
	"Answer the ways to the first object that stays."

	^ ways
]
