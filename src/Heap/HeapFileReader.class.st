"
I read a snapshot that `HeapFileWriter` wrote. The comment of that class describes the file.

	HeapSnapshot readFrom: 'before.heap'

I look at each number before I use it, so a damaged file gives a `HeapFileError`, and not a snapshot that fails later.
"
Class {
	#name : 'HeapFileReader',
	#superclass : 'Object',
	#instVars : [
		'stream',
		'size'
	],
	#category : 'Heap-Files',
	#package : 'Heap',
	#tag : 'Files'
}

{ #category : 'testing' }
HeapFileReader >> check: aSnapshot [
	"Each object must have a class, and each root a name."

	| graph classes |
	graph := aSnapshot graph.
	classes := aSnapshot classes.
	((graph lastPointerOf: graph root) = graph numberOfPointers and: [
		 graph numberOfPointers - (graph firstPointerOf: graph root) + 1 = aSnapshot rootNames size ]) ifFalse: [ ^ self signalDamaged ].
	1 to: graph size do: [ :node |
			((graph unitsOf: node) = 0 or: [
					 (graph lastPointerOf: node) >= (graph firstPointerOf: node) and: [
						 classes includesKey: (graph targetAt: (graph firstPointerOf: node)) ] ]) ifFalse: [ ^ self signalDamaged ] ]
]

{ #category : 'testing' }
HeapFileReader >> checkEdges: edges sizes: sizes [
	"Each one is 0 or an object, and may have a mark."

	| mask |
	mask := HeapGraph weakFlag - 1.
	1 to: edges size do: [ :index |
			| target |
			target := (edges at: index) bitAnd: mask.
			(target = 0 or: [ target <= sizes size and: [ (sizes at: target) > 0 ] ]) ifFalse: [ ^ self signalDamaged ].
			(edges at: index) >= (HeapGraph ephemeronFlag + HeapGraph weakFlag) ifTrue: [ ^ self signalDamaged ] ]
]

{ #category : 'testing' }
HeapFileReader >> checkOffsets: offsets [

	(offsets at: 1) = 1 ifFalse: [ self signalDamaged ].
	2 to: offsets size do: [ :index | (offsets at: index) < (offsets at: index - 1) ifTrue: [ self signalDamaged ] ]
]

{ #category : 'testing' }
HeapFileReader >> checkRoom: numberOfNumbers [
	"A wrong number must not make the image ask for much memory."

	numberOfNumbers * 4 > size ifTrue: [ self signalDamaged ]
]

{ #category : 'reading' }
HeapFileReader >> read [
	"Answer the snapshot."

	| count pointers rootCount classCount snapshot offsets edges sizes |
	(self readBytes: HeapFileWriter signature size) = HeapFileWriter signature ifFalse: [
		^ HeapFileError new signal: 'This is no file of a snapshot, or one of another version.' ].
	count := self readNumber.
	pointers := self readNumber.
	rootCount := self readNumber.
	classCount := self readNumber.
	self checkRoom: count * 3 + pointers + rootCount + classCount.
	HeapMemory new require: (HeapGraph bytesForPointers: pointers objects: count) + (count * 16) during: [
			snapshot := HeapSnapshot new
				            rootNames: (self readStrings: rootCount);
				            classes: ((1 to: classCount) collect: [ :index | self readClass ]);
				            yourself.
			offsets := self readNumbers: count + 2.
			edges := self readNumbers: pointers.
			sizes := self readNumbers: count.
			self
				checkOffsets: offsets;
				checkEdges: edges sizes: sizes.
			snapshot
				graph: (HeapGraph offsets: offsets edges: edges sizes: sizes);
				hashes: (self readNumbers: count);
				texts: self readTexts ].
	self check: snapshot.
	^ snapshot
]

{ #category : 'reading' }
HeapFileReader >> readBytes: count [

	| bytes |
	count > size ifTrue: [ self signalDamaged ].
	bytes := stream next: count.
	(bytes isNil or: [ bytes size < count ]) ifTrue: [ self signalDamaged ].
	^ bytes
]

{ #category : 'reading' }
HeapFileReader >> readClass [

	| class flags name |
	class := HeapClass new
		         node: self readNumber;
		         kind: self readNumber;
		         fixedSize: self readNumber;
		         yourself.
	flags := self readNumber.
	name := self readString.
	name isEmptyOrNil ifTrue: [ ^ self signalDamaged ].
	^ class
		  isBehavior: (flags bitAnd: 1) > 0;
		  isContext: (flags bitAnd: 2) > 0;
		  name: name;
		  variableNames: (self readStrings: class fixedSize);
		  yourself
]

{ #category : 'reading' }
HeapFileReader >> readNumber [

	^ (self readNumbers: 1) at: 1
]

{ #category : 'reading' }
HeapFileReader >> readNumbers: count [
	"See HeapFileWriter>>#writeNumbers:."

	| numbers |
	self checkRoom: count.
	numbers := WordArray new: count.
	1 to: count by: HeapFileWriter chunkSize do: [ :start |
			| stop part |
			stop := start + HeapFileWriter chunkSize - 1 min: count.
			part := self readBytes: stop - start + 1 * 4.
			WordArray adoptInstance: part.
			numbers
				replaceFrom: start
				to: stop
				with: part
				startingAt: 1 ].
	^ numbers
]

{ #category : 'reading' }
HeapFileReader >> readString [

	| count |
	count := self readNumber.
	count = HeapFileWriter noString ifTrue: [ ^ nil ].
	^ [ (self readBytes: count) utf8Decoded ]
		  on: ZnCharacterEncodingError
		  do: [ self signalDamaged ]
]

{ #category : 'reading' }
HeapFileReader >> readStrings: count [

	self checkRoom: count.
	^ (1 to: count) collect: [ :index | self readString ]
]

{ #category : 'reading' }
HeapFileReader >> readTexts [

	| nodes texts |
	nodes := self readNumbers: self readNumber.
	texts := Dictionary new: nodes size.
	nodes do: [ :node | self readString ifNotNil: [ :text | texts at: node put: text ] ].
	^ texts
]

{ #category : 'reading' }
HeapFileReader >> signalDamaged [

	^ HeapFileError new signal: 'The file is damaged, or a part of it is missing.'
]

{ #category : 'initialization' }
HeapFileReader >> stream: aBinaryStream size: anInteger [
	"The size is the one of the whole file."

	stream := aBinaryStream.
	size := anInteger
]
