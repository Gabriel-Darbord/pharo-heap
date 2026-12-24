"
I make arrays that point to each other by chance, and I remember which pointers I made.

	| objects |
	objects := HeapRandomObjects new.
	objects random: (Random seed: 42).
	objects makeAtMost: 10000.
	objects root. ""the first array: all others are held by it, or are garbage""

The first element of each array is its number. `pointers at: number` lists the numbers that this array keeps alive. One array of ten is a `WeakArray`, which keeps nothing alive.

One graph of three is without any order. In the second kind each array points to near ones, so that there are long ways. In the third kind most arrays point to one that comes later, as in a tree with some cross pointers.
"
Class {
	#name : 'HeapRandomObjects',
	#superclass : 'Object',
	#instVars : [
		'random',
		'root',
		'size',
		'pointers'
	],
	#category : 'Heap-Checks',
	#package : 'Heap-Checks'
}

{ #category : 'making' }
HeapRandomObjects >> makeAtMost: maximum [

	| arrays kind |
	size := random nextInteger: maximum.
	kind := random nextInteger: 3.
	arrays := (1 to: size) collect: [ :number |
			          | class array |
			          class := (number > 1 and: [ (random nextInteger: 10) = 1 ])
				                   ifTrue: [ WeakArray ]
				                   ifFalse: [ Array ].
			          array := class new: (random nextInteger: 5).
			          array at: 1 put: number.
			          array ].
	pointers := arrays collect: [ :array |
			            | targets |
			            targets := (2 to: array size) collect: [ :index |
					                       | target |
					                       target := self targetFrom: (array at: 1) kind: kind.
					                       array at: index put: (arrays at: target).
					                       target ].
			            array class isWeak
				            ifTrue: [ #(  ) ]
				            ifFalse: [ targets ] ].
	root := arrays first
]

{ #category : 'accessing' }
HeapRandomObjects >> pointers [

	^ pointers
]

{ #category : 'accessing' }
HeapRandomObjects >> random: aRandom [

	random := aRandom
]

{ #category : 'accessing' }
HeapRandomObjects >> root [

	^ root
]

{ #category : 'accessing' }
HeapRandomObjects >> size [

	^ size
]

{ #category : 'making' }
HeapRandomObjects >> targetFrom: number kind: kind [

	kind = 1 ifTrue: [ ^ random nextInteger: size ].
	kind = 2 ifTrue: [ ^ (number + (random nextInteger: 9) - 4 max: 1) min: size ].
	(random nextInteger: 20) = 1 ifTrue: [ ^ random nextInteger: size ].
	^ number * 2 + (random nextInteger: 3) - 2 min: size
]
