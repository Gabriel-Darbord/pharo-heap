"
I write a snapshot to a binary stream. `HeapFileReader` reads it again.

	HeapSnapshot take writeTo: 'before.heap'

Images are often secret, so I leave out what the strings and the symbols say. I write names of code only: classes, variables, globals and methods. `withStrings: true` writes the text of all strings and symbols too.

All numbers have 32 bits, the lowest byte first. The parts of the file are:

1. `signature`, 16 bytes.
2. The number of objects, of pointers, of roots and of classes.
3. The names of the roots.
4. The classes: node, kind, fixed size, 1 for a class of classes plus 2 for the class of contexts, name, and names of the variables.
5. The arrays of the `HeapGraph`: offsets, edges and sizes. Then the identity hash of each object.
6. The number of texts, the node of each text, and the texts.

A string is the number of its bytes and its characters in UTF-8. `noString` in place of the number stands for nil.
"
Class {
	#name : 'HeapFileWriter',
	#superclass : 'Object',
	#instVars : [
		'snapshot',
		'stream',
		'withStrings'
	],
	#category : 'Heap-Files',
	#package : 'Heap',
	#tag : 'Files'
}

{ #category : 'constants' }
HeapFileWriter class >> chunkSize [
	"How many numbers go through memory at a time."

	^ 65536
]

{ #category : 'constants' }
HeapFileWriter class >> noString [

	^ 16rFFFFFFFF
]

{ #category : 'constants' }
HeapFileWriter class >> signature [
	"The digit is the version of the format."

	^ 'pharo-heap file1' asByteArray
]

{ #category : 'initialization' }
HeapFileWriter >> initialize [

	super initialize.
	withStrings := false
]

{ #category : 'initialization' }
HeapFileWriter >> snapshot: aSnapshot stream: aBinaryStream [

	snapshot := aSnapshot.
	stream := aBinaryStream
]

{ #category : 'initialization' }
HeapFileWriter >> withStrings: aBoolean [

	withStrings := aBoolean
]

{ #category : 'writing' }
HeapFileWriter >> write [

	stream nextPutAll: self class signature.
	self
		writeNumber: snapshot graph size;
		writeNumber: snapshot graph numberOfPointers;
		writeNumber: snapshot rootNames size;
		writeNumber: snapshot classes size.
	snapshot rootNames do: [ :name | self writeString: name ].
	snapshot classes do: [ :class | self writeClass: class ].
	self
		writeNumbers: snapshot graph offsets;
		writeNumbers: snapshot graph edges;
		writeNumbers: snapshot graph sizes;
		writeNumbers: snapshot hashes;
		writeTexts
]

{ #category : 'writing' }
HeapFileWriter >> writeClass: aHeapClass [

	self
		writeNumber: aHeapClass node;
		writeNumber: aHeapClass kind;
		writeNumber: aHeapClass fixedSize;
		writeNumber: aHeapClass isBehavior asBit + (aHeapClass isContext asBit * 2);
		writeString: aHeapClass name.
	aHeapClass variableNames do: [ :name | self writeString: name ]
]

{ #category : 'writing' }
HeapFileWriter >> writeNumber: anInteger [

	self writeNumbers: (WordArray with: anInteger)
]

{ #category : 'writing' }
HeapFileWriter >> writeNumbers: aWordArray [
	"A copy of a part becomes bytes without a step for each number. All machines that Pharo runs on have the lowest byte first."

	1 to: aWordArray size by: self class chunkSize do: [ :start |
			| part |
			part := aWordArray copyFrom: start to: (start + self class chunkSize - 1 min: aWordArray size).
			ByteArray adoptInstance: part.
			stream nextPutAll: part ]
]

{ #category : 'writing' }
HeapFileWriter >> writeString: aString [

	| bytes |
	aString ifNil: [ ^ self writeNumber: self class noString ].
	bytes := aString utf8Encoded.
	self writeNumber: bytes size.
	stream nextPutAll: bytes
]

{ #category : 'texts' }
HeapFileWriter >> writeTexts [

	| nodes |
	nodes := snapshot textNodesWithStrings: withStrings.
	self writeNumber: nodes size.
	self writeNumbers: (WordArray withAll: nodes).
	nodes do: [ :node | self writeString: (snapshot textOf: node) ]
]
