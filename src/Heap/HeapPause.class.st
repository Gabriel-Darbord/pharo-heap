"
I wait, and let the rest of the image finish what it has begun: finalizers, other processes, and the alarms of the windows.

	HeapPause new milliseconds: 1500

An alarm of Morphic can keep a window alive after it was closed. The cursor of a text field has one that blinks, and it runs about a second longer than the window. Only the process of the windows runs the alarms. When this process itself waits, nobody runs them, so I do it in its place.
"
Class {
	#name : 'HeapPause',
	#superclass : 'Object',
	#category : 'Heap-Checking',
	#package : 'Heap',
	#tag : 'Checking'
}

{ #category : 'waiting' }
HeapPause >> milliseconds: duration [

	| end |
	self runsInProcessOfWindows ifFalse: [ ^ (Delay forMilliseconds: duration) wait ].
	end := Time microsecondClockValue + (duration * 1000).
	[ Time microsecondClockValue < end ] whileTrue: [
			self userInterface currentWorld runStepMethods.
			(Delay forMilliseconds: 5) wait ]
]

{ #category : 'testing' }
HeapPause >> runsInProcessOfWindows [

	| process |
	process := self userInterface ifNotNil: [ :interface | interface uiProcess ].
	^ process isNotNil and: [ process == Processor activeProcess ]
]

{ #category : 'waiting' }
HeapPause >> untilWindowsAreGone [
	"Wait as long as the alarm of a cursor keeps a closed window."

	self milliseconds: 1500
]

{ #category : 'private' }
HeapPause >> userInterface [
	"Answer nil in an image without windows."

	^ self class environment at: #UIManager ifPresent: [ :class | class default ] ifAbsent: [ nil ]
]
