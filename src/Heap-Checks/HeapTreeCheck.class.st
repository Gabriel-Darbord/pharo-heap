"
I write graphs and the holders that this project finds in them to files, for `checks/dominators.py`, which compares them with the ones of the Python library networkx.

	(HeapTreeCheck on: 'checks-output' asFileReference)
		writeRandomGraphs: 300 atMost: 10000 seed: 42;
		writeImage

The random graphs are real objects. All are in one snapshot, and what I write as their pointers is what was put into the arrays, not what the snapshot read. So the check covers the snapshot too.

`random.txt` has the lines

	graph 1
	p 1 2 3      the array 1 keeps the arrays 2 and 3
	d 3 1        the holder of the array 3 is the array 1

`image.bin` has the graph of the whole image as integers of 32 bits: the number of nodes, the number of pointers, the root, then for each node the place of its first pointer, then all pointers as the graph has them, then the holder of each node.
"
Class {
	#name : 'HeapTreeCheck',
	#superclass : 'Object',
	#instVars : [
		'directory'
	],
	#category : 'Heap-Checks',
	#package : 'Heap-Checks'
}

{ #category : 'instance creation' }
HeapTreeCheck class >> on: aFileReference [

	^ self new
		  directory: aFileReference;
		  yourself
]

{ #category : 'private' }
HeapTreeCheck >> bytesOf: aWordArray [

	| bytes |
	bytes := ByteArray new: aWordArray size * 4.
	aWordArray doWithIndex: [ :word :index | bytes unsignedLongAt: index - 1 * 4 + 1 put: word bigEndian: false ].
	^ bytes
]

{ #category : 'accessing' }
HeapTreeCheck >> directory: aFileReference [

	directory := aFileReference ensureCreateDirectory
]

{ #category : 'writing' }
HeapTreeCheck >> writeHoldersOf: graph in: heap on: stream [

	| pending |
	pending := OrderedCollection with: (heap objectFor: graph root).
	[ pending isEmpty ] whileFalse: [
			| holder |
			holder := pending removeLast.
			holder heldObjects do: [ :held |
					stream
						nextPutAll: 'd ';
						print: held object first;
						space;
						print: holder object first;
						lf.
					pending add: held ] ]
]

{ #category : 'writing' }
HeapTreeCheck >> writeImage [

	| heap graph file |
	heap := HeapSnapshot take.
	graph := heap graph.
	file := directory / 'image.bin'.
	file ensureDelete.
	file binaryWriteStreamDo: [ :stream |
			stream
				nextPutAll: (self bytesOf: (WordArray with: graph size with: graph numberOfPointers with: graph root));
				nextPutAll: (self bytesOf: graph offsets);
				nextPutAll: (self bytesOf: graph edges);
				nextPutAll: (self bytesOf: (WordArray withAll: ((1 to: graph size) collect: [ :node | heap dominators dominatorOf: node ]))) ]
]

{ #category : 'writing' }
HeapTreeCheck >> writePointersOf: graph on: stream [

	graph pointers doWithIndex: [ :targets :number |
			stream
				nextPutAll: 'p ';
				print: number.
			targets do: [ :target |
					stream
						space;
						print: target ].
			stream lf ]
]

{ #category : 'writing' }
HeapTreeCheck >> writeRandomGraphs: count atMost: size seed: seed [

	| random graphs heap file |
	random := Random seed: seed.
	graphs := (1 to: count) collect: [ :number |
			          HeapRandomObjects new
				          random: random;
				          makeAtMost: size;
				          yourself ].
	heap := HeapSnapshot take.
	file := directory / 'random.txt'.
	file ensureDelete.
	file writeStreamDo: [ :stream |
			graphs doWithIndex: [ :graph :number |
					stream
						nextPutAll: 'graph ';
						print: number;
						lf.
					self writePointersOf: graph on: stream.
					self writeHoldersOf: graph in: heap on: stream ] ]
]
