"
I stand for a VM with a limit, so that the tests need no image that is nearly full.
"
Class {
	#name : 'HeapMemoryTest',
	#superclass : 'HeapTestCase',
	#instVars : [
		'limit',
		'used',
		'free'
	],
	#category : 'Heap-Tests-Tests',
	#package : 'Heap-Tests',
	#tag : 'Tests'
}

{ #category : 'as a VM' }
HeapMemoryTest >> freeOldSpaceSize [

	^ free
]

{ #category : 'as a VM' }
HeapMemoryTest >> maxOldSpaceSize [

	^ limit
]

{ #category : 'private' }
HeapMemoryTest >> memory [

	^ HeapMemory new
		  virtualMachine: self;
		  yourself
]

{ #category : 'as a VM' }
HeapMemoryTest >> oldSpace [

	^ used
]

{ #category : 'running' }
HeapMemoryTest >> setUp [

	super setUp.
	limit := 1000.
	used := 700.
	free := 100
]

{ #category : 'tests' }
HeapMemoryTest >> testAvailableBytes [

	self assert: self memory availableBytes equals: 400.
	used := 2000.
	self assert: self memory availableBytes equals: 0
]

{ #category : 'tests' }
HeapMemoryTest >> testEnoughMemory [

	self assert: (self memory require: 400 during: [ #done ]) equals: #done
]

{ #category : 'tests' }
HeapMemoryTest >> testNoLimit [

	limit := 0.
	self assert: self memory availableBytes isNil.
	self assert: (self memory require: 1000000 during: [ #done ]) equals: #done
]

{ #category : 'tests' }
HeapMemoryTest >> testNotEnoughMemory [
	"The block is not evaluated, and the error says both numbers."

	[
		self memory require: 401 during: [ self fail ].
		self fail ]
		on: HeapNotEnoughMemory
		do: [ :error |
				self assert: error neededBytes equals: 401.
				self assert: error availableBytes equals: 400 ]
]

{ #category : 'tests' }
HeapMemoryTest >> testVMHasNoMemory [
	"A VM without a limit can fail too."

	limit := nil.
	self should: [ self memory require: 400 during: [ OutOfMemory signal ] ] raise: HeapNotEnoughMemory
]
