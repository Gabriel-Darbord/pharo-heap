"
I read objects without sending them a message. The primitives of the VM take the object as an argument, so a proxy, or an object that answers `class` in its own way, is read as it is in memory.

	HeapMirror classOf: 3 / 4. ""Fraction""
	HeapMirror slotOf: 3 / 4 at: 2 ""4""

A slot is a named variable or an indexed one, counted from 1, the named ones first.
"
Class {
	#name : 'HeapMirror',
	#superclass : 'Object',
	#category : 'Heap-Taking',
	#package : 'Heap',
	#tag : 'Taking'
}

{ #category : 'primitives' }
HeapMirror class >> classOf: anObject [

	<primitive: 111>
	^ self primitiveFailed
]

{ #category : 'reading' }
HeapMirror class >> fixedSizeOf: aClass [

	^ (self formatOf: aClass) bitAnd: 16rFFFF
]

{ #category : 'reading' }
HeapMirror class >> formatOf: aClass [
	"The format is the third variable of every class. The VM relies on it."

	^ self slotOf: aClass at: 3
]

{ #category : 'primitives' }
HeapMirror class >> hashOf: anObject [

	<primitive: 75>
	^ self primitiveFailed
]

{ #category : 'primitives' }
HeapMirror class >> indexableSizeOf: anObject [

	<primitive: 62>
	^ 0
]

{ #category : 'reading' }
HeapMirror class >> is: anObject from: aClass [
	"Tell whether the object is an instance of the class or of one that inherits from it. The superclass is the first variable of every class."

	| class |
	class := self classOf: anObject.
	[ class == nil or: [ class == aClass ] ] whileFalse: [ class := self slotOf: class at: 1 ].
	^ class == aClass
]

{ #category : 'reading' }
HeapMirror class >> isImmediate: anObject [
	"Tell whether the object is in the pointer itself, and not in memory."

	| class |
	class := self classOf: anObject.
	^ class == SmallInteger or: [ class == Character or: [ class == SmallFloat64 ] ]
]

{ #category : 'reading' }
HeapMirror class >> kindOf: aClass [
	"See Behavior>>#instSpec."

	^ ((self formatOf: aClass) bitShift: -16) bitAnd: 16r1F
]

{ #category : 'reading' }
HeapMirror class >> literalOf: aCompiledCode at: anInteger [
	"The first one is the header, a SmallInteger."

	^ MirrorPrimitives withReceiver: aCompiledCode andArguments: { anInteger } execute: self >> #literalAt:
]

{ #category : 'primitives' }
HeapMirror class >> slotOf: anObject at: anInteger [

	<primitive: 173>
	^ self primitiveFailed
]

{ #category : 'primitives' }
HeapMirror >> literalAt: anInteger [

	<primitive: 68>
	^ self primitiveFailed
]
