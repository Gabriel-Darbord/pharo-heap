"
I ask the operating system how much memory the computer can still give.

	HeapMachine new availableBytes

The VM has no limit of its own by default. When the memory of the computer is used up, the VM does not fail: the computer becomes very slow, or the system stops the VM. So the number of the system must be known before.

- On macOS, I multiply `hw.memsize` by `kern.memorystatus_level`, the part of the memory that is free, in percent. Both come from the C function `sysctlbyname`.
- On Linux, I read the line `MemAvailable` of the file `/proc/meminfo`. The limit of a container is not in it.
- On Windows I answer nil, which says that I do not know. I also do when the system gives no answer.
"
Class {
	#name : 'HeapMachine',
	#superclass : 'Object',
	#category : 'Heap-Taking',
	#package : 'Heap',
	#tag : 'Taking'
}

{ #category : 'accessing' }
HeapMachine >> availableBytes [
	"Answer nil when it is not known. A snapshot must not fail because of that."

	^ [
		  OSPlatform current isMacOS
			  ifTrue: [ self bytesOnMacOS ]
			  ifFalse: [ OSPlatform current isUnix ifTrue: [ self bytesOnLinux ] ] ]
		  on: Error
		  do: [ nil ]
]

{ #category : 'private' }
HeapMachine >> bytesOnLinux [
	"The file has no size, so read its beginning. The line has the form `MemAvailable:   12345 kB`."

	| text line |
	text := '/proc/meminfo' asFileReference binaryReadStreamDo: [ :stream | (stream next: 1024) asString ].
	line := text lines detect: [ :each | each beginsWith: 'MemAvailable:' ].
	^ line substrings second asInteger * 1024
]

{ #category : 'private' }
HeapMachine >> bytesOnMacOS [

	| bytes percent |
	bytes := (self systemNumber: 'hw.memsize' size: 8) unsignedLongLongAt: 1.
	percent := (self systemNumber: 'kern.memorystatus_level' size: 4) unsignedLongAt: 1.
	^ bytes * percent // 100
]

{ #category : 'private' }
HeapMachine >> sysctl: aString value: value length: length [

	^ self
		  ffiCall: #( int sysctlbyname #( String aString #, void #* value #, void #* length #, void #* 0 #, size_t 0 ) )
		  module: LibC
]

{ #category : 'private' }
HeapMachine >> systemNumber: aString size: size [
	"Answer the bytes of one number that the system knows."

	| value length |
	value := ByteArray new: size.
	length := ByteArray new: 8.
	length unsignedLongLongAt: 1 put: size.
	(self sysctl: aString value: value length: length) = 0 ifFalse: [ self error: aString ].
	^ value
]
