"
I free objects of my own, and compare the memory that becomes free with their retained size. `HeapSizeCheck` does the same with objects chosen by chance, but it seldom chooses the key of an ephemeron.

`kept` is an array, and its first element is the object to free. `table` is a dictionary with weak keys.
"
Class {
	#name : 'HeapSizeCheckTest',
	#superclass : 'HeapTestCase',
	#instVars : [
		'kept',
		'table'
	],
	#category : 'Heap-Checks',
	#package : 'Heap-Checks'
}

{ #category : 'asserting' }
HeapSizeCheckTest >> assertFreedAtLeast: bytes [
	"Free the first object of `kept`. All that it holds must go away, and nothing else."

	| heap object check |
	heap := HeapSnapshot take.
	object := heap objectFor: kept first.
	check := HeapSizeCheck new
		         heap: heap object: object;
		         yourself.
	self assert: object retainedSize >= bytes.
	self assert: check freedBytes equals: object retainedSize.
	self assert: kept first isNil
]

{ #category : 'running' }
HeapSizeCheckTest >> setUp [

	super setUp.
	kept := Array with: (Array new: 3000).
	table := WeakKeyDictionary new
]

{ #category : 'tests' }
HeapSizeCheckTest >> testFreeArray [

	self assertFreedAtLeast: 24000
]

{ #category : 'tests' }
HeapSizeCheckTest >> testFreeHolderOfWeakKey [
	"The key is not the object that is cut, but one that it holds."

	table at: kept first put: (Array new: 2000).
	kept at: 1 put: (Array with: kept first).
	self assertFreedAtLeast: 40000
]

{ #category : 'tests' }
HeapSizeCheckTest >> testFreeOwnerOfDictionary [
	"The keys stay, and the dictionary goes away."

	| keys |
	keys := (1 to: 1000) collect: [ :index | Object new ].
	keys do: [ :key | table at: key put: 1 ].
	kept first at: 1 put: table.
	table := nil.
	self assertFreedAtLeast: 24000 + 32000.
	self assert: keys size equals: 1000
]

{ #category : 'tests' }
HeapSizeCheckTest >> testFreeWeakKey [

	table at: kept first put: 1.
	self assertFreedAtLeast: 24000
]

{ #category : 'tests' }
HeapSizeCheckTest >> testFreeWeakKeyOfDictionary [
	"The value is another dictionary, and the keys of that one stay."

	| keys inner |
	keys := (1 to: 1000) collect: [ :index | Object new ].
	inner := WeakKeyDictionary new.
	keys do: [ :key | inner at: key put: 1 ].
	table at: kept first put: inner.
	inner := nil.
	self assertFreedAtLeast: 24000 + 32000.
	self assert: keys size equals: 1000
]

{ #category : 'tests' }
HeapSizeCheckTest >> testFreeWeakKeyThatHoldsAnother [
	"The second key dies only when the ephemeron of the first one has lost its value."

	| key |
	key := Array new: 1000.
	table at: kept first put: key.
	table at: key put: (Array new: 2000).
	key := nil.
	self assertFreedAtLeast: 48000
]

{ #category : 'tests' }
HeapSizeCheckTest >> testFreeWeakKeyWithValue [

	table at: kept first put: (Array new: 2000).
	self assertFreedAtLeast: 40000
]
