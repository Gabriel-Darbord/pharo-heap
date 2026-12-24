"
I see whether there is memory enough for the arrays of a snapshot before they are made.

	HeapMemory new require: 100 * 1024 * 1024 during: [ ByteArray new: 100 * 1024 * 1024 ]

signals a `HeapNotEnoughMemory` when there are no 100 MB left, and when the VM fails to give them.

Two things limit the memory: the VM may have a limit of its own, `VirtualMachine>>#maxOldSpaceSize`, and the computer has only what `HeapMachine` says. The lower number counts.

I ask the computer once, when I am made: `machineBytes`. The call goes to a C function, and a snapshot must not do that while it reads the objects. `startSize` is the size of the image at that time, so I know how much of the memory the image has taken since.
"
Class {
	#name : 'HeapMemory',
	#superclass : 'Object',
	#instVars : [
		'virtualMachine',
		'machineBytes',
		'startSize'
	],
	#category : 'Heap-Taking',
	#package : 'Heap',
	#tag : 'Taking'
}

{ #category : 'accessing' }
HeapMemory >> availableBytes [
	"Answer how much memory the image may still use, or nil when no limit is known."

	| limits |
	limits := {
		          self bytesOfVirtualMachine.
		          self bytesOfMachine } reject: [ :each | each isNil ].
	^ limits ifNotEmpty: [ limits min + virtualMachine freeOldSpaceSize max: 0 ] ifEmpty: [ nil ]
]

{ #category : 'private' }
HeapMemory >> bytesOfMachine [
	"Answer how much larger the image can become, or nil when it is not known."

	^ machineBytes ifNotNil: [ machineBytes - (virtualMachine oldSpace - startSize) ]
]

{ #category : 'private' }
HeapMemory >> bytesOfVirtualMachine [
	"Answer how much larger the VM lets the image become, or nil when the VM has no limit."

	| limit |
	limit := virtualMachine maxOldSpaceSize.
	^ (limit isNil or: [ limit = 0 ]) ifFalse: [ limit - virtualMachine oldSpace ]
]

{ #category : 'initialization' }
HeapMemory >> initialize [

	super initialize.
	self virtualMachine: Smalltalk vm machine: HeapMachine new
]

{ #category : 'evaluating' }
HeapMemory >> require: bytes during: aBlock [
	"Answer the value of the block, which makes arrays of this size together. Signal when they do not fit."

	| available |
	available := self availableBytes.
	(available isNotNil and: [ available < bytes ]) ifTrue: [ ^ self signalNeeded: bytes available: available ].
	^ aBlock
		  on: OutOfMemory
		  do: [ self signalNeeded: bytes available: nil ]
]

{ #category : 'evaluating' }
HeapMemory >> signalNeeded: bytes available: available [

	^ HeapNotEnoughMemory new
		  neededBytes: bytes;
		  availableBytes: available;
		  signal
]

{ #category : 'initialization' }
HeapMemory >> virtualMachine: aVirtualMachine machine: aMachine [

	virtualMachine := aVirtualMachine.
	startSize := virtualMachine oldSpace.
	machineBytes := aMachine availableBytes
]
