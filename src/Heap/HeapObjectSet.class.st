"
I remember objects without keeping them alive, and tell whether an object is one of them. I send no message to them. A `WeakIdentitySet` sends some, and a proxy answers those in its own way.

	(HeapObjectSet on: MyWindow allInstances) includes: aWindow

I am a table by the hash that the VM gives to each object. The objects with the same one are linked together, by their index in `objects`.
"
Class {
	#name : 'HeapObjectSet',
	#superclass : 'Object',
	#instVars : [
		'objects',
		'heads',
		'links'
	],
	#category : 'Heap-Checking',
	#package : 'Heap',
	#tag : 'Checking'
}

{ #category : 'instance creation' }
HeapObjectSet class >> on: anArray [

	^ self new
		  setObjects: anArray;
		  yourself
]

{ #category : 'private' }
HeapObjectSet >> bucketOf: anObject [

	^ (HeapMirror identityHashOf: anObject) \\ heads size + 1
]

{ #category : 'testing' }
HeapObjectSet >> includes: anObject [

	| index |
	index := heads at: (self bucketOf: anObject).
	[ index = 0 ] whileFalse: [
			(objects at: index) == anObject ifTrue: [ ^ true ].
			index := links at: index ].
	^ false
]

{ #category : 'initialization' }
HeapObjectSet >> setObjects: anArray [

	objects := HeapMirror weakCopyOf: anArray.
	heads := WordArray new: (objects size max: 1).
	links := WordArray new: objects size.
	1 to: objects size do: [ :index |
			| bucket |
			bucket := self bucketOf: (objects at: index).
			links at: index put: (heads at: bucket).
			heads at: bucket put: index ]
]
