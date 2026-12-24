"
I am signaled when the image has not enough memory for a snapshot. Nothing was changed, and what the snapshot had taken is free again.

`neededBytes` is what the snapshot needs. `availableBytes` is what the VM can still give, or nil when the VM only said that it cannot give more.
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
			  stream
				  << 'The snapshot needs ';
				  << neededBytes humanReadableByteSizeString;
				  << ' more memory'.
			  availableBytes ifNil: [ stream << ', and the VM cannot give it.' ] ifNotNil: [
					  stream
						  << ', and the VM can give ';
						  << availableBytes humanReadableByteSizeString;
						  << ': see VirtualMachine>>#maxOldSpaceSize.' ] ]
]

{ #category : 'accessing' }
HeapNotEnoughMemory >> neededBytes [

	^ neededBytes
]

{ #category : 'accessing' }
HeapNotEnoughMemory >> neededBytes: anInteger [

	neededBytes := anInteger
]
