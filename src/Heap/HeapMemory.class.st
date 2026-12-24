"
I see whether the image has memory enough for the arrays of a snapshot before they are made.

	HeapMemory new require: 100 * 1024 * 1024 during: [ ByteArray new: 100 * 1024 * 1024 ]

signals a `HeapNotEnoughMemory` when the VM may not grow by 100 MB, and when it fails to.
"
Class {
	#name : 'HeapMemory',
	#superclass : 'Object',
	#instVars : [
		'virtualMachine'
	],
	#category : 'Heap-Taking',
	#package : 'Heap',
	#tag : 'Taking'
}

{ #category : 'accessing' }
HeapMemory >> availableBytes [
	"Answer how much memory the VM may still use, or nil when it has no limit of its own."

	| limit |
	limit := virtualMachine maxOldSpaceSize.
	^ (limit isNil or: [ limit = 0 ]) ifFalse: [ limit - virtualMachine oldSpace + virtualMachine freeOldSpaceSize max: 0 ]
]

{ #category : 'initialization' }
HeapMemory >> initialize [

	super initialize.
	virtualMachine := Smalltalk vm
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
HeapMemory >> virtualMachine: aVirtualMachine [

	virtualMachine := aVirtualMachine
]
