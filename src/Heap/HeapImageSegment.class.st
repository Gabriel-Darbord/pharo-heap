"
I am a piece of the memory of a saved image.

- `address` is where I was in the memory of the image, and `size` is my number of bytes.
- `place` is where I begin in the words that `HeapImageReader` has read.
"
Class {
	#name : 'HeapImageSegment',
	#superclass : 'Object',
	#instVars : [
		'address',
		'size',
		'place'
	],
	#category : 'Heap-Files',
	#package : 'Heap',
	#tag : 'Files'
}

{ #category : 'accessing' }
HeapImageSegment >> address [

	^ address
]

{ #category : 'initialization' }
HeapImageSegment >> address: anAddress size: aSize place: aPlace [

	address := anAddress.
	size := aSize.
	place := aPlace
]

{ #category : 'accessing' }
HeapImageSegment >> end [
	"Answer the place behind my last object. A bridge to the next segment follows."

	^ place + (size // 4) - 4
]

{ #category : 'testing' }
HeapImageSegment >> includes: anAddress [

	^ anAddress >= address and: [ anAddress < (address + size) ]
]

{ #category : 'accessing' }
HeapImageSegment >> place [

	^ place
]

{ #category : 'accessing' }
HeapImageSegment >> placeOf: anAddress [

	^ anAddress - address // 4 + place
]

{ #category : 'accessing' }
HeapImageSegment >> size [

	^ size
]
