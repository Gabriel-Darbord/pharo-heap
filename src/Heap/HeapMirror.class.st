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
HeapMirror class >> behaviorHashOf: aBehavior [
	"The hash of a class is its index in the class table of the VM. See Behavior>>#basicIdentityHash. The primitive 75 would give a class without a hash any number, and the VM would then make its instances with a wrong class.
	The primitive fails for a class object that nobody has initialized. It has no index and no hash yet, and must not get one: answer 0."

	<primitive: 175>
	^ 0
]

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
	"The format is the third variable of every class. The VM relies on it. A class object that nobody has initialized has none, and no instances: 0 says that they have no variables."

	| value |
	value := self slotOf: aClass at: 3.
	^ (self classOf: value) == SmallInteger
		  ifTrue: [ value ]
		  ifFalse: [ 0 ]
]

{ #category : 'primitives' }
HeapMirror class >> hashOf: anObject [
	"Only for an object that is no class, or for one that has its hash already: see behaviorHashOf:."

	<primitive: 75>
	^ self primitiveFailed
]

{ #category : 'reading' }
HeapMirror class >> identityHashOf: anObject [
	"Answer the hash that the VM gives to any object, a class or not."

	^ (self is: anObject from: Behavior)
		  ifTrue: [ self behaviorHashOf: anObject ]
		  ifFalse: [ self hashOf: anObject ]
]

{ #category : 'primitives' }
HeapMirror class >> indexableSizeOf: anObject [

	<primitive: 62>
	^ 0
]

{ #category : 'reading' }
HeapMirror class >> is: aClass below: anotherClass [
	"Tell whether the first class is the second one, or inherits from it. The superclass is the first variable of every class."

	| class |
	class := aClass.
	[ class == nil or: [ class == anotherClass ] ] whileFalse: [ class := self slotOf: class at: 1 ].
	^ class == anotherClass
]

{ #category : 'reading' }
HeapMirror class >> is: anObject from: aClass [
	"Tell whether the object is an instance of the class or of one that inherits from it."

	^ self is: (self classOf: anObject) below: aClass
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

{ #category : 'accessing' }
HeapMirror class >> weakCopyOf: anArray [
	"Answer a WeakArray with the same elements. WeakArray class>>#withAll: does it with one call of the VM, but the time of that call grows with the square of the number of ephemerons: 100,000 of them take 8 seconds."

	| copy |
	copy := WeakArray new: anArray size.
	1 to: anArray size do: [ :index | copy at: index put: (anArray at: index) ].
	^ copy
]

{ #category : 'primitives' }
HeapMirror >> literalAt: anInteger [

	<primitive: 68>
	^ self primitiveFailed
]
