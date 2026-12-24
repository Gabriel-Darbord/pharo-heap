"
I am the last row below an object that holds more objects than the tree shows. I stand for all the small ones together.

	HeapRest count: 3000 retainedSize: 48000

is shown as ""3,000 smaller objects"".
"
Class {
	#name : 'HeapRest',
	#superclass : 'Object',
	#instVars : [
		'count',
		'retainedSize'
	],
	#category : 'Heap-UI',
	#package : 'Heap-UI'
}

{ #category : 'instance creation' }
HeapRest class >> count: anInteger retainedSize: anotherInteger [

	^ self new
		  setCount: anInteger retainedSize: anotherInteger;
		  yourself
]

{ #category : 'accessing' }
HeapRest >> count [

	^ count
]

{ #category : 'accessing' }
HeapRest >> description [

	^ count asStringWithCommas , ' smaller objects'
]

{ #category : 'testing' }
HeapRest >> isObject [
	"Tell whether the row is one object, which can be looked at."

	^ false
]

{ #category : 'accessing' }
HeapRest >> retainedSize [

	^ retainedSize
]

{ #category : 'accessing' }
HeapRest >> rows [

	^ #(  )
]

{ #category : 'initialization' }
HeapRest >> setCount: anInteger retainedSize: anotherInteger [

	count := anInteger.
	retainedSize := anotherInteger
]

{ #category : 'accessing' }
HeapRest >> sizeText [

	^ ''
]
