"
I say how many more instances a class has in a second snapshot, and how many more bytes they take. Both numbers are negative when there are fewer.

	(HeapSnapshot take growthSince: before) byClass first count
"
Class {
	#name : 'HeapClassGrowth',
	#superclass : 'Object',
	#instVars : [
		'className',
		'count',
		'bytes'
	],
	#category : 'Heap-Growth',
	#package : 'Heap',
	#tag : 'Growth'
}

{ #category : 'instance creation' }
HeapClassGrowth class >> className: aString [

	^ self new
		  className: aString;
		  yourself
]

{ #category : 'adding' }
HeapClassGrowth >> addCount: anInteger bytes: anotherInteger [

	count := count + anInteger.
	bytes := bytes + anotherInteger
]

{ #category : 'accessing' }
HeapClassGrowth >> bytes [

	^ bytes
]

{ #category : 'accessing' }
HeapClassGrowth >> className [

	^ className
]

{ #category : 'initialization' }
HeapClassGrowth >> className: aString [

	className := aString
]

{ #category : 'accessing' }
HeapClassGrowth >> count [

	^ count
]

{ #category : 'initialization' }
HeapClassGrowth >> initialize [

	super initialize.
	count := 0.
	bytes := 0
]

{ #category : 'testing' }
HeapClassGrowth >> isEmpty [

	^ count = 0 and: [ bytes = 0 ]
]

{ #category : 'printing' }
HeapClassGrowth >> printOn: aStream [

	count > 0 ifTrue: [ aStream nextPut: $+ ].
	aStream
		print: count;
		space;
		nextPutAll: className;
		nextPutAll: ' ('.
	bytes > 0 ifTrue: [ aStream nextPut: $+ ].
	aStream
		nextPutAll: bytes asStringWithCommas;
		nextPutAll: ' bytes)'
]
