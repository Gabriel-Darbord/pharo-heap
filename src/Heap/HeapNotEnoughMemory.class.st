"
I am signaled when there is not enough memory for a snapshot. Nothing was changed, and what the snapshot had taken is free again.

`neededBytes` is what the snapshot needs. `availableBytes` is what the VM and the computer can still give, or nil when the VM only said that it cannot give more. See `HeapMemory`.
"
Class {
	#name : 'HeapNotEnoughMemory',
	#superclass : 'Error',
	#instVars : [
		'neededBytes',
		'availableBytes'
	],
	#category : 'Heap-Taking',
	#package : 'Heap',
	#tag : 'Taking'
}

{ #category : 'accessing' }
HeapNotEnoughMemory >> availableBytes [

	^ availableBytes
]

{ #category : 'accessing' }
HeapNotEnoughMemory >> availableBytes: anInteger [

	availableBytes := anInteger
]

{ #category : 'accessing' }
HeapNotEnoughMemory >> messageText [

	^ String streamContents: [ :stream |
			  stream << 'The snapshot needs ' << neededBytes humanReadableByteSizeString << ' more memory'.
			  availableBytes ifNil: [ stream << ', and the VM cannot give it.' ] ifNotNil: [
					  stream << ', and only ' << availableBytes humanReadableByteSizeString
					  << ' can be had. The limit is the memory of the computer, or VirtualMachine>>#maxOldSpaceSize.' ] ]
]

{ #category : 'accessing' }
HeapNotEnoughMemory >> neededBytes [

	^ neededBytes
]

{ #category : 'accessing' }
HeapNotEnoughMemory >> neededBytes: anInteger [

	neededBytes := anInteger
]
