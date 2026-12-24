"
I make steps with short names from the pointers of a path. Several pointers become one step where they are the inside of a collection: `array`, `[12]` and `value` become `at: #MyWindow`.

I know a collection by the names of its variables, because a snapshot from a file has nothing else.

`steps` answers associations from the name of a step to its last pointer.
"
Class {
	#name : 'HeapPathWriter',
	#superclass : 'Object',
	#instVars : [
		'pointers',
		'index'
	],
	#category : 'Heap-Model',
	#package : 'Heap',
	#tag : 'Model'
}

{ #category : 'instance creation' }
HeapPathWriter class >> on: pointers [

	^ self new
		  pointers: pointers;
		  yourself
]

{ #category : 'writing' }
HeapPathWriter >> dictionaryName: aString [
	"The third pointer comes from an association or a binding, and may go to its key."

	| pointer key |
	pointer := pointers at: index + 2.
	key := pointer holder keyText ifNil: [ '?' ].
	index := index + 3.
	^ (aString ifNil: [ '' ]) , (pointer name = 'value'
		   ifTrue: [ 'at: ' , key ]
		   ifFalse: [ 'key' ])
]

{ #category : 'testing' }
HeapPathWriter >> holderHas: aString [
	"Tell whether the holder of the next pointer has a variable of this name."

	| holder |
	holder := (pointers at: index) holder.
	^ holder isRoot not and: [ holder heapClass variableNames includes: aString ]
]

{ #category : 'testing' }
HeapPathWriter >> isClassVariables [
	"The pool of a class goes on with an array and a binding."

	| pointer |
	pointer := pointers at: index.
	^ pointer holder isClass and: [ index + 3 <= pointers size and: [ pointer name = 'classPool' ] ]
]

{ #category : 'testing' }
HeapPathWriter >> isDictionaryValue [

	| binding |
	(self holderHas: 'tally') ifFalse: [ ^ false ].
	index + 2 <= pointers size ifFalse: [ ^ false ].
	binding := pointers at: index + 2.
	^ (#( 'key' 'name' 'value' ) includes: binding name) and: [ binding holder heapClass variableNames includes: 'value' ]
]

{ #category : 'testing' }
HeapPathWriter >> isInnerArray [
	"Tell whether the next two pointers go through the array of a collection."

	| pointer |
	pointer := pointers at: index.
	^ index < pointers size and: [
		  pointer name = 'array' and: [ pointer target className = 'Array' and: [ (pointers at: index + 1) index > 0 ] ] ]
]

{ #category : 'testing' }
HeapPathWriter >> isMethod [

	^ (self holderHas: 'tally') and: [ (pointers at: index + 1) target heapClass isCompiledCode ]
]

{ #category : 'writing' }
HeapPathWriter >> methodName [

	index := index + 2.
	^ 'method'
]

{ #category : 'writing' }
HeapPathWriter >> nextName [
	"Answer the name of the next step, and go behind its pointers."

	| prefix |
	prefix := self isClassVariables ifTrue: [
			          index := index + 1.
			          'class variables ' ].
	self isInnerArray ifFalse: [ ^ self singleName ].
	self isDictionaryValue ifTrue: [ ^ self dictionaryName: prefix ].
	self isMethod ifTrue: [ ^ self methodName ].
	(self holderHas: 'firstIndex') ifTrue: [ ^ self orderedName ].
	(self holderHas: 'tally') ifTrue: [
			index := index + 2.
			^ 'element' ].
	^ self singleName
]

{ #category : 'accessing' }
HeapPathWriter >> numberOfStepWithPointer: anInteger [
	"Answer which step the pointer with this number is a part of. Several pointers can make one step."

	| number |
	number := 0.
	index := 1.
	[ index <= anInteger ] whileTrue: [
			self nextName.
			number := number + 1 ].
	^ number
]

{ #category : 'writing' }
HeapPathWriter >> orderedName [
	"The first element is not always the first one of the array. Only the living collection knows where it is."

	| collection slot first |
	collection := (pointers at: index) holder.
	slot := (pointers at: index + 1) index.
	first := collection object ifNotNil: [ :object |
		         HeapMirror slotOf: object at: (collection heapClass variableNames indexOf: 'firstIndex') ].
	index := index + 2.
	^ first isInteger
		  ifTrue: [ 'at: ' , (slot - first + 1) printString ]
		  ifFalse: [ 'element' ]
]

{ #category : 'initialization' }
HeapPathWriter >> pointers: aCollection [

	pointers := aCollection
]

{ #category : 'writing' }
HeapPathWriter >> singleName [

	index := index + 1.
	^ (pointers at: index - 1) name
]

{ #category : 'accessing' }
HeapPathWriter >> steps [

	| steps |
	steps := OrderedCollection new.
	index := 1.
	[ index <= pointers size ] whileTrue: [
			| name |
			name := self nextName.
			steps add: name -> (pointers at: index - 1) target ].
	^ steps asArray
]
