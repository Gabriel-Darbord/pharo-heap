"
I stand for a VM with a limit, and for a computer that knows how much memory it can give. So the tests need no image that is nearly full.
"
Class {
	#name : 'HeapMemoryTest',
	#superclass : 'HeapTestCase',
	#instVars : [
		'limit',
		'used',
		'free',
		'machine'
	],
	#category : 'Heap-Tests-Tests',
	#package : 'Heap-Tests',
	#tag : 'Tests'
}

{ #category : 'as a computer' }
HeapMemoryTest >> availableBytes [

	^ machine
]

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
		  virtualMachine: self machine: self;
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
HeapMemoryTest >> testComputerHasALimit [
	"A VM has no limit by default. What the image takes after the question is no longer there."

	| memory |
	limit := 0.
	machine := 5000.
	memory := self memory.
	self assert: memory availableBytes equals: 5100.
	used := 1700.
	self assert: memory availableBytes equals: 4100.
	self should: [ memory require: 4101 during: [ self fail ] ] raise: HeapNotEnoughMemory
]

{ #category : 'tests' }
HeapMemoryTest >> testEnoughMemory [

	self assert: (self memory require: 400 during: [ #done ]) equals: #done
]

{ #category : 'tests' }
HeapMemoryTest >> testLowerLimitCounts [

	machine := 5000.
	self assert: self memory availableBytes equals: 400.
	machine := 50.
	self assert: self memory availableBytes equals: 150
]

{ #category : 'tests' }
HeapMemoryTest >> testNoLimit [
	"Neither the VM nor the computer says a number."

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
HeapMemoryTest >> testThisComputer [
	"No computer has a petabyte. Windows is not asked, so there is no number."

	OSPlatform current isWindows ifTrue: [ ^ self assert: HeapMachine new availableBytes isNil ].
	self assert: (HeapMachine new availableBytes between: 1024 * 1024 and: (1 bitShift: 50)).
	self should: [ HeapMemory new require: (1 bitShift: 50) during: [ self fail ] ] raise: HeapNotEnoughMemory
]

{ #category : 'tests' }
HeapMemoryTest >> testVMHasNoMemory [
	"A VM without a limit can fail too."

	limit := nil.
	self should: [ self memory require: 400 during: [ OutOfMemory signal ] ] raise: HeapNotEnoughMemory
]
