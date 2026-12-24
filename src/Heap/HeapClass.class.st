"
I describe a class of a snapshot: its name, the names of its variables and the format of its instances. I hold copies and never the class, so I can be written to a file, and I keep nothing alive.

- `node` is the number of the class in the graph.
- `kind` is the format of the instances, as the VM numbers it: `Behavior>>#instSpec` lists the values.
- `fixedSize` counts the named variables. The variables with an index come after them.
- `isBehavior` tells whether the instances are classes, and `isContext` whether they are contexts, the frames of a stack.
- `firstIndexSlot` is the place of the variable `firstIndex`, which an `OrderedCollection` has, or 0.
"
Class {
	#name : 'HeapClass',
	#superclass : 'Object',
	#instVars : [
		'name',
		'variableNames',
		'isBehavior',
		'isContext',
		'fixedSize',
		'kind',
		'node',
		'firstIndexSlot'
	],
	#category : 'Heap-Graph',
	#package : 'Heap',
	#tag : 'Graph'
}

{ #category : 'accessing' }
HeapClass >> firstIndexSlot [

	^ firstIndexSlot
]

{ #category : 'accessing' }
HeapClass >> fixedSize [

	^ fixedSize
]

{ #category : 'accessing' }
HeapClass >> fixedSize: anInteger [

	fixedSize := anInteger
]

{ #category : 'testing' }
HeapClass >> hasPointers [
	"Tell whether the slots of an instance point to objects. Compiled code is not among them: only its literals do."

	^ kind between: 1 and: 5
]

{ #category : 'testing' }
HeapClass >> isBehavior [

	^ isBehavior
]

{ #category : 'accessing' }
HeapClass >> isBehavior: aBoolean [

	isBehavior := aBoolean
]

{ #category : 'testing' }
HeapClass >> isCompiledCode [

	^ kind >= 24
]

{ #category : 'testing' }
HeapClass >> isContext [

	^ isContext
]

{ #category : 'accessing' }
HeapClass >> isContext: aBoolean [

	isContext := aBoolean
]

{ #category : 'testing' }
HeapClass >> isEphemeron [

	^ kind = 5
]

{ #category : 'testing' }
HeapClass >> isWeak [
	"Tell whether the variables with an index do not keep what they point to."

	^ kind = 4
]

{ #category : 'accessing' }
HeapClass >> kind [

	^ kind
]

{ #category : 'accessing' }
HeapClass >> kind: anInteger [

	kind := anInteger
]

{ #category : 'accessing' }
HeapClass >> name [

	^ name
]

{ #category : 'accessing' }
HeapClass >> name: aString [

	name := aString
]

{ #category : 'accessing' }
HeapClass >> nameOfSlot: index [
	"Answer how a program calls this slot of an instance: the name of a variable, or an index."

	kind >= 24 ifTrue: [ ^ 'literal ' , (index - 1) printString ].
	index > fixedSize ifTrue: [ ^ '[' , (index - fixedSize) printString , ']' ].
	^ (variableNames at: index ifAbsent: [ nil ]) ifNil: [ 'variable ' , index printString ]
]

{ #category : 'accessing' }
HeapClass >> nameWithArticle [

	^ (name first isVowel
		   ifTrue: [ 'an ' ]
		   ifFalse: [ 'a ' ]) , name
]

{ #category : 'accessing' }
HeapClass >> node [

	^ node
]

{ #category : 'accessing' }
HeapClass >> node: anInteger [

	node := anInteger
]

{ #category : 'printing' }
HeapClass >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: name;
		nextPut: $)
]

{ #category : 'accessing' }
HeapClass >> unitsWith: count [
	"Answer the memory of an instance with this number of indexed elements, in units of 8 bytes: a header, a second one from 255 slots on, and at least one slot."

	| slots |
	slots := kind <= 5
		         ifTrue: [ fixedSize + count ]
		         ifFalse: [
				         kind = 9
					         ifTrue: [ count ]
					         ifFalse: [
							         kind < 12
								         ifTrue: [ count + 1 // 2 ]
								         ifFalse: [
										         kind < 16
											         ifTrue: [ count + 3 // 4 ]
											         ifFalse: [ count + 7 // 8 ] ] ] ].
	^ (slots max: 1) + (slots < 255
		   ifTrue: [ 1 ]
		   ifFalse: [ 2 ])
]

{ #category : 'accessing' }
HeapClass >> variableNames [

	^ variableNames
]

{ #category : 'accessing' }
HeapClass >> variableNames: anArray [

	variableNames := anArray.
	firstIndexSlot := anArray indexOf: 'firstIndex'
]
