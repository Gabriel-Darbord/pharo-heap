"
I say that an old object, the `holder`, now holds new objects of one class. `bytes` is the memory of these objects with all that only they reach.

	(HeapSnapshot take growthSince: before) byHolder first objects first whyAlive

`objects` are the ones that no other new object holds, and `count` is their number. `behind` counts the new objects of the same class that these hold in their turn. In a linked list one new link holds the next one, so nearly all are behind the first. `total` is the sum.

The holder of a new link is what holds the whole list, and not the old link before it. The same is true for the nodes of a tree.

The holder is the object of all roots when several old objects lead to the new ones: ask one of the new objects for `allWays` then.
"
Class {
	#name : 'HeapHolderGrowth',
	#superclass : 'Object',
	#instVars : [
		'holder',
		'className',
		'objects',
		'bytes',
		'behind'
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
HeapHolderGrowth >> add: aHeapObject behind: anInteger [
	"The number counts the new objects of the same class that this one holds."

	objects add: aHeapObject.
	bytes := bytes + aHeapObject retainedSize.
	behind := behind + anInteger
]

{ #category : 'accessing' }
HeapHolderGrowth >> behind [

	^ behind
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
		nextPutAll: className.
	behind > 0 ifTrue: [
			aStream
				nextPutAll: ' with ';
				print: behind;
				nextPutAll: ' more behind' ].
	aStream
		nextPutAll: ' (';
		nextPutAll: bytes asStringWithCommas;
		nextPutAll: ' bytes)'
]

{ #category : 'initialization' }
HeapHolderGrowth >> setHolder: aHeapObject className: aString [

	holder := aHeapObject.
	className := aString.
	objects := OrderedCollection new.
	bytes := 0.
	behind := 0
]

{ #category : 'accessing' }
HeapHolderGrowth >> total [

	^ self count + behind
]
