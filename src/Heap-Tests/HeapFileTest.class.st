"
I write snapshots to files in memory, and read them again. I read one real image too, the file of the image that runs me.
"
Class {
	#name : 'HeapFileTest',
	#superclass : 'HeapTestCase',
	#instVars : [
		'heap',
		'objects',
		'file'
	],
	#category : 'Heap-Tests-Tests',
	#package : 'Heap-Tests',
	#tag : 'Tests'
}

{ #category : 'accessing' }
HeapFileTest class >> resources [

	^ { HeapSampleResource }
]

{ #category : 'private' }
HeapFileTest >> class: node named: aString variables: names [

	^ HeapClass new
		  node: node;
		  name: aString;
		  kind: 1;
		  fixedSize: names size;
		  variableNames: names;
		  isBehavior: node = 1;
		  isContext: false;
		  yourself
]

{ #category : 'private' }
HeapFileTest >> file: aFile includes: aString [

	^ (aFile binaryReadStreamDo: [ :stream | stream upToEnd ]) asString includesSubstring: aString
]

{ #category : 'private' }
HeapFileTest >> read: bytes [
	"Answer the snapshot in these bytes, or the error."

	file
		ensureDelete;
		binaryWriteStreamDo: [ :stream | stream nextPutAll: bytes ].
	^ [ HeapSnapshot readFrom: file ]
		  on: HeapFileError
		  do: [ :error | error ]
]

{ #category : 'running' }
HeapFileTest >> setUp [

	super setUp.
	heap := HeapSampleResource current heap.
	objects := HeapSampleResource current objects.
	file := FileSystem memory root / 'a.heap'
]

{ #category : 'private' }
HeapFileTest >> smallSnapshot [
	"Two classes and two objects. The class of the classes is the first one."

	| graph |
	graph := HeapGraph pointers: #( #( 1 ) #( 1 0 ) #( 2 4 0 ) #( 2 3 ) ) roots: #( 3 ).
	^ HeapSnapshot new
		  graph: graph;
		  rootNames: #( 'a root' );
		  hashes: (WordArray withAll: #( 1 2 3 4 ));
		  texts: Dictionary new;
		  classes: {
				  (self class: 1 named: 'Behavior' variables: #(  )).
				  (self class: 2 named: 'Pair' variables: #( 'first' nil )) };
		  yourself
]

{ #category : 'tests' }
HeapFileTest >> testDamagedClassTable [
	"The error of the numbers comes out as an error of the file."

	| bytes |
	bytes := Smalltalk imageFile binaryReadStreamDo: [ :stream | stream upToEnd ].
	bytes from: 4096 to: 200000 put: 0.
	self assert: (self read: bytes) class equals: HeapFileError
]

{ #category : 'tests' }
HeapFileTest >> testDamagedFile [
	"With a wrong byte the file is refused, or it gives a snapshot that answers."

	| bytes |
	self smallSnapshot writeTo: file.
	bytes := file binaryReadStreamDo: [ :stream | stream upToEnd ].
	1 to: bytes size do: [ :index |
			#( 0 5 128 255 ) do: [ :value |
					| read |
					read := self read: (bytes copy
							         at: index put: value;
							         yourself).
					read class = HeapSnapshot ifTrue: [ self assert: (read largest: 3) printString isString ] ] ]
]

{ #category : 'tests' }
HeapFileTest >> testDamagedImage [
	"Write over blocks in the header, near the beginning and all over the image. The image is refused, or it gives a snapshot that answers."

	| bytes random |
	bytes := Smalltalk imageFile binaryReadStreamDo: [ :stream | stream upToEnd ].
	random := Random seed: 7.
	{
		5.
		9.
		17.
		25.
		73.
		(bytes size // 100).
		(bytes size // 4).
		(bytes size // 2).
		(bytes size // 4 * 3) } doWithIndex: [ :start :index |
			| damaged read |
			damaged := bytes copy.
			start to: start + 7 do: [ :place |
					damaged at: place put: (index odd
							 ifTrue: [ (random nextInteger: 256) - 1 ]
							 ifFalse: [ 0 ]) ].
			read := self read: damaged.
			read class = HeapSnapshot ifTrue: [ self assert: (read largest: 3) printString isString ] ]
]

{ #category : 'tests' }
HeapFileTest >> testFileIsReplaced [

	heap writeTo: file.
	self smallSnapshot writeTo: file.
	self assert: (HeapSnapshot readFrom: file) graph size equals: 4
]

{ #category : 'tests' }
HeapFileTest >> testGrowthBetweenFiles [

	| other read new |
	heap writeTo: file.
	read := HeapSnapshot readFrom: file.
	new := (1 to: 10) collect: [ :index | HeapSampleNode new ].
	HeapSnapshot take writeTo: file.
	other := HeapSnapshot readFrom: file.
	self assert: ((other growthSince: read) byClass detect: [ :each | each className = 'HeapSampleNode' ]) count equals: new size
]

{ #category : 'tests' }
HeapFileTest >> testImage [
	"The names of classes and variables are in the file. Pharo 13 has a second announcer, held by Monticello."

	| read ways way |
	read := HeapSnapshot readFrom: Smalltalk imageFile.
	self deny: read isLiving.
	self assert: read size > 100000.
	ways := (read instancesOf: 'SystemAnnouncer') collect: [ :each | each whyAlive pointers ].
	way := ways detect: [ :each | each last holder description = 'the class SystemAnnouncer' ].
	self assert: way first name equals: 'Smalltalk globals'.
	self assert: (SystemAnnouncer class allInstVarNames includes: way last name)
]

{ #category : 'tests' }
HeapFileTest >> testImageWithoutStrings [

	| read string |
	read := HeapSnapshot readFrom: Smalltalk imageFile.
	string := (read instancesOf: 'ByteString') detect: [ :each | each size > 100 ].
	self assert: string text isNil.
	read := HeapSnapshot readWithStringsFrom: Smalltalk imageFile.
	self assert: (string size - 8 - (read objectAt: string node) text size between: 0 and: 7)
]

{ #category : 'tests' }
HeapFileTest >> testNamesOfCodeAreWritten [

	| read |
	heap writeTo: file.
	read := HeapSnapshot readFrom: file.
	self
		assert: (read objectAt: (heap objectFor: (objects at: #method)) node) description
		equals: 'a CompiledMethod HeapSampleNode>>#first'.
	self
		assert: (read objectAt: (heap objectFor: (HeapSampleNode classVariableNamed: 'Kept')) node) description
		equals: 'a ClassVariable #Kept'
]

{ #category : 'tests' }
HeapFileTest >> testObjectsOfFileAreNotLiving [

	| read |
	heap writeTo: file.
	read := HeapSnapshot readFrom: file.
	self assert: (read whyAlive: objects) isNil.
	self deny: (read objectAt: read size) isAlive
]

{ #category : 'tests' }
HeapFileTest >> testOtherFile [

	self assert: (self read: 'This is a text, and no snapshot.' asByteArray) class equals: HeapFileError.
	self assert: (self read: #[  ]) class equals: HeapFileError.
	self should: [ HeapSnapshot readFrom: FileSystem memory root ] raise: HeapFileError
]

{ #category : 'tests' }
HeapFileTest >> testPartOfFile [
	"However much of the end is missing, the reader says so."

	| bytes |
	self smallSnapshot writeTo: file.
	bytes := file binaryReadStreamDo: [ :stream | stream upToEnd ].
	0 to: bytes size - 1 do: [ :count | self assert: (self read: (bytes first: count)) class equals: HeapFileError ]
]

{ #category : 'tests' }
HeapFileTest >> testPartOfImage [

	| bytes |
	bytes := Smalltalk imageFile binaryReadStreamDo: [ :stream | stream next: 1000000 ].
	#( 4 100 128 5000 1000000 ) do: [ :count | self assert: (self read: (bytes first: count)) class equals: HeapFileError ]
]

{ #category : 'tests' }
HeapFileTest >> testReadGivesTheSameAnswers [

	| read node |
	heap writeTo: file.
	read := HeapSnapshot readFrom: file.
	self assert: read size equals: heap size.
	self assert: read retainedSize equals: heap retainedSize.
	self assert: ((read largest: 20) collect: #node) equals: ((heap largest: 20) collect: #node).
	node := (heap objectFor: (objects at: #chain) first first) node.
	self assert: (read objectAt: node) whyAlive pointers last printString equals: 'a HeapSampleNode first -> a HeapSampleNode'.
	self assert: (read objectAt: node) allWays size equals: (heap objectAt: node) allWays size
]

{ #category : 'tests' }
HeapFileTest >> testSmallSnapshot [

	| read |
	self smallSnapshot writeTo: file.
	read := HeapSnapshot readFrom: file.
	self assert: (read objectAt: 4) whyAlive printString equals: 'a root -> a Pair
first -> a Pair'.
	self assert: (read objectAt: 3) heapClass variableNames equals: #( 'first' nil )
]

{ #category : 'tests' }
HeapFileTest >> testStringsAreLeftOutOfSecondFile [
	"What was read with strings can be written without them."

	| secret read |
	secret := (objects at: #secret) first.
	heap writeWithStringsTo: file.
	read := HeapSnapshot readFrom: file.
	self assert: (read objectAt: (heap objectFor: secret) node) text equals: secret.
	read writeTo: file.
	self deny: (self file: file includes: secret).
	read := HeapSnapshot readFrom: file.
	self assert: (read objectAt: (heap objectFor: secret) node) text isNil
]

{ #category : 'tests' }
HeapFileTest >> testStringsAreNotWritten [

	| secret symbol |
	secret := (objects at: #secret) first.
	symbol := (objects at: #secret) second.
	heap writeTo: file.
	self deny: (self file: file includes: secret).
	self deny: (self file: file includes: symbol).
	heap writeWithStringsTo: file.
	self assert: (self file: file includes: secret).
	self assert: (self file: file includes: symbol)
]
