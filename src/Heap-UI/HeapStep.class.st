"
I am one line of a way in a table: the `name` of a variable, a key or an index, the `object` that it leads to, and whether this is the place to cut.

	HeapStep allOf: aHeapObject allWays first
"
Class {
	#name : 'HeapStep',
	#superclass : 'Object',
	#instVars : [
		'name',
		'object',
		'isCut'
	],
	#category : 'Heap-UI',
	#package : 'Heap-UI'
}

{ #category : 'instance creation' }
HeapStep class >> allOf: aHeapPath [

	| cut |
	cut := aHeapPath numberOfCutStep.
	^ aHeapPath steps collectWithIndex: [ :step :index | self name: step key object: step value isCut: index = cut ]
]

{ #category : 'instance creation' }
HeapStep class >> name: aString object: aHeapObject isCut: aBoolean [

	^ self new
		  setName: aString object: aHeapObject isCut: aBoolean;
		  yourself
]

{ #category : 'accessing' }
HeapStep >> cutText [

	^ isCut
		  ifTrue: [ 'cut here' ]
		  ifFalse: [ '' ]
]

{ #category : 'testing' }
HeapStep >> isCut [

	^ isCut
]

{ #category : 'accessing' }
HeapStep >> name [

	^ name
]

{ #category : 'accessing' }
HeapStep >> object [

	^ object
]

{ #category : 'initialization' }
HeapStep >> setName: aString object: aHeapObject isCut: aBoolean [

	name := aString.
	object := aHeapObject.
	isCut := aBoolean
]
