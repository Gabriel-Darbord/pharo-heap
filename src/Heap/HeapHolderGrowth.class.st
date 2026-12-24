"
I say that an old object, the `holder`, now holds new objects of one class. `bytes` is the memory of these objects with all that only they reach.

	(HeapSnapshot take growthSince: before) byHolder first objects first whyAlive

The holder is the object of all roots when several old objects lead to the new ones: ask one of the new objects for `allWays` then.
"
Class {
	#name : 'HeapHolderGrowth',
	#superclass : 'Object',
	#instVars : [
		'holder',
		'className',
		'objects',
		'bytes'
	],
	#category : 'Heap-Growth',
	#package : 'Heap',
	#tag : 'Growth'
}

{ #category : 'instance creation' }
HeapHolderGrowth class >> holder: aHeapObject className: aString [

	^ self new
		  setHolder: aHeapObject className: aString;
		  yourself
]

{ #category : 'adding' }
HeapHolderGrowth >> add: aHeapObject [

	objects add: aHeapObject.
	bytes := bytes + aHeapObject retainedSize
]

{ #category : 'accessing' }
HeapHolderGrowth >> bytes [

	^ bytes
]

{ #category : 'accessing' }
HeapHolderGrowth >> className [
	"The class of the new objects."

	^ className
]

{ #category : 'accessing' }
HeapHolderGrowth >> count [

	^ objects size
]

{ #category : 'accessing' }
HeapHolderGrowth >> holder [

	^ holder
]

{ #category : 'accessing' }
HeapHolderGrowth >> objects [
	"Answer the new objects."

	^ objects
]

{ #category : 'printing' }
HeapHolderGrowth >> printOn: aStream [

	aStream
		nextPutAll: holder description;
		nextPutAll: (holder isRoot
				 ifTrue: [ ' hold ' ]
				 ifFalse: [ ' holds ' ]);
		print: self count;
		nextPutAll: ' new ';
		nextPutAll: className;
		nextPutAll: ' (';
		nextPutAll: bytes asStringWithCommas;
		nextPutAll: ' bytes)'
]

{ #category : 'initialization' }
HeapHolderGrowth >> setHolder: aHeapObject className: aString [

	holder := aHeapObject.
	className := aString.
	objects := OrderedCollection new.
	bytes := 0
]
