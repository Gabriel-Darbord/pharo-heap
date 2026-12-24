"
I test the graph, the holders and the ways on small graphs made of numbers. The holders of random graphs are compared with a slow method: an object holds what cannot be reached without it.
"
Class {
	#name : 'HeapGraphTest',
	#superclass : 'TestCase',
	#category : 'Heap-Tests-Tests',
	#package : 'Heap-Tests',
	#tag : 'Tests'
}

{ #category : 'private' }
HeapGraphTest >> ephemeronGraphWithSeed: seed [
	"Answer a graph with the nodes 1 to 30, the ephemerons 31 to 38 and two nodes that hold them, 39 and 40. Of an ephemeron, the first pointer is the class, the second one the key, and the others are values. The key points to the values too."

	| random pointers |
	random := Random seed: seed.
	pointers := (1 to: 30)
		            collect: [ :node |
		            (1 to: (random nextInteger: 4) - 1) collect: [ :each | random nextInteger: 30 ] as: OrderedCollection ]
		            as: OrderedCollection.
	31 to: 38 do: [ :node |
			| key values |
			key := random nextInteger: 30.
			values := (1 to: (random nextInteger: 2)) collect: [ :each | random nextInteger: 30 ].
			values do: [ :value | (pointers at: key) add: value + HeapGraph ephemeronFlag ].
			pointers add: { 0 } , ({ key } , values collect: [ :each | each + HeapGraph weakFlag ]) ].
	pointers
		add: (31 to: 34) asArray;
		add: (34 to: 38) asArray.
	^ HeapGraph pointers: pointers asArray roots: {
			  39.
			  40.
			  (random nextInteger: 30).
			  (random nextInteger: 30) }
]

{ #category : 'accessing' }
HeapGraphTest >> graphOfDictionaryWithRoots: roots [
	"1 is a key, 2 a dictionary, 3 its array, 4 its ephemeron and 5 its owner. The first pointer of the ephemeron is its class, and here it is 0."

	^ HeapGraph
		  pointers: {
				  { (2 + HeapGraph ephemeronFlag) }.
				  #( 3 ).
				  #( 4 ).
				  {
					  0.
					  (1 + HeapGraph weakFlag).
					  (2 + HeapGraph weakFlag) }.
				  #( 2 ) }
		  roots: roots
]

{ #category : 'private' }
HeapGraphTest >> nodesAliveIn: aGraph without: removed [
	"As nodesReachedIn:without:, but a value is alive only when its key and the ephemeron both are."

	| alive size |
	alive := Set with: aGraph root.
	[
		size := alive size.
		alive copy do: [ :node |
				| first key |
				first := aGraph firstPointerOf: node.
				key := (node between: 31 and: 38) ifTrue: [ aGraph targetAt: first + 1 ].
				first to: (aGraph lastPointerOf: node) do: [ :position |
						| target keeps |
						target := aGraph targetAt: position.
						keeps := key
							         ifNil: [ (aGraph isEphemeronAt: position) not ]
							         ifNotNil: [ position > (first + 1) and: [ alive includes: key ] ].
						(keeps and: [ target ~= removed ]) ifTrue: [ alive add: target ] ] ].
		alive size > size ] whileTrue.
	^ alive
]

{ #category : 'private' }
HeapGraphTest >> nodesReachedIn: aGraph without: removed [
	"Answer the nodes that are left when one is taken away."

	| seen pending |
	seen := Set with: aGraph root.
	pending := OrderedCollection with: aGraph root.
	[ pending isEmpty ] whileFalse: [
			| node |
			node := pending removeLast.
			(aGraph firstPointerOf: node) to: (aGraph lastPointerOf: node) do: [ :position |
					| target |
					target := aGraph strongTargetAt: position.
					(target = 0 or: [ target = removed or: [ seen includes: target ] ]) ifFalse: [
							seen add: target.
							pending add: target ] ] ].
	^ seen
]

{ #category : 'private' }
HeapGraphTest >> randomGraphWith: size seed: seed [
	"Answer a graph where each node has up to four pointers. About a tenth of them are weak."

	| random pointers |
	random := Random seed: seed.
	pointers := (1 to: size) collect: [ :node |
			            (1 to: (random nextInteger: 5) - 1)
				            collect: [ :each |
						            (random nextInteger: size) + ((random nextInteger: 10) = 1
							             ifTrue: [ HeapGraph weakFlag ]
							             ifFalse: [ 0 ]) ]
				            as: Array ].
	^ HeapGraph pointers: pointers asArray roots: ((1 to: 3) collect: [ :each | random nextInteger: size ] as: Array)
]

{ #category : 'tests - dominators' }
HeapGraphTest >> testDominatorOfDiamond [

	| tree |
	tree := (HeapGraph pointers: #( #( 2 3 ) #( 4 ) #( 4 ) #(  ) ) roots: #( 1 )) dominators.
	self assert: (tree dominatorOf: 4) equals: 1.
	self assert: (tree dominatorOf: 2) equals: 1.
	self assert: (tree dominatorOf: 1) equals: 5.
	self assert: (tree retainedSizeOf: 1) equals: 4 * 16.
	self assert: (tree retainedSizeOf: 2) equals: 16.
	self assertCollection: (tree childrenOf: 1) hasSameElements: #( 2 3 4 )
]

{ #category : 'tests - dominators' }
HeapGraphTest >> testDominatorsOfArticle [
	"The example of the article of Lengauer and Tarjan. The nodes R A B C D E F G H I J K L are 1 to 13."

	| tree |
	tree := (HeapGraph
		         pointers:
		         #( #( 2 3 4 ) #( 5 ) #( 2 5 6 ) #( 7 8 ) #( 13 ) #( 9 ) #( 10 ) #( 10 11 ) #( 6 12 ) #( 12 ) #( 10 ) #( 10 1 )
		            #( 9 ) )
		         roots: #( 1 )) dominators.
	self assert: ((1 to: 13) collect: [ :node | tree dominatorOf: node ] as: Array) equals: #( 14 1 1 1 1 1 4 4 1 1 8 1 5 )
]

{ #category : 'tests - dominators' }
HeapGraphTest >> testDominatorsOfLongList [
	"A walk that calls itself would need a stack of a hundred thousand frames."

	| size tree |
	size := 100000.
	tree := (HeapGraph
		         pointers: ((1 to: size) collect: [ :node |
					          node < size
						          ifTrue: [ { (node + 1) } ]
						          ifFalse: [ #(  ) ] ])
		         roots: #( 1 )) dominators.
	self assert: (tree dominatorOf: size) equals: size - 1.
	self assert: (tree retainedSizeOf: 1) equals: size * 16
]

{ #category : 'tests - dominators' }
HeapGraphTest >> testDominatorsOfRandomGraphs [
	"By definition: what is no longer reached without a node is what the node holds."

	1 to: 30 do: [ :seed |
			| graph tree all |
			graph := self randomGraphWith: 40 seed: seed.
			tree := graph dominators.
			all := self nodesReachedIn: graph without: 0.
			self assert: tree reachedCount equals: all size - 1.
			all do: [ :node |
					| rest |
					rest := self nodesReachedIn: graph without: node.
					node = graph root ifFalse: [
							self assertCollection: (all select: [ :each | tree is: each heldBy: node ]) hasSameElements: (all copyWithoutAll: rest).
							self assert: (tree retainedCountOf: node) equals: all size - rest size ] ] ]
]

{ #category : 'tests - dominators' }
HeapGraphTest >> testLargestOfMany [
	"The same nodes in the same order as when all are sorted. Nodes with the same size stay in the order of the graph."

	| count random graph tree children |
	count := 50000.
	random := Random seed: 3.
	graph := HeapGraph pointers: { (2 to: count) asArray } , (Array new: count - 1 withAll: #(  )) roots: #( 1 ).
	2 to: count do: [ :node | graph sizes at: node put: (random nextInteger: 1000) ].
	tree := graph dominators.
	children := (2 to: count) asArray sort: [ :a :b |
		            (graph unitsOf: a) > (graph unitsOf: b) or: [ (graph unitsOf: a) = (graph unitsOf: b) and: [ a <= b ] ] ].
	#( 0 1 20 5000 60000 ) do: [ :limit |
			| largest |
			largest := HeapLargest of: limit in: tree.
			2 to: count do: [ :node | largest add: node ].
			self assert: largest nodes equals: (children first: (limit min: count - 1)) ]
]

{ #category : 'tests - ephemerons' }
HeapGraphTest >> testManyEphemeronsInLongList [
	"Each node of the list is the key of an ephemeron, and the next node is the value. The work must not grow with the square of the length."

	| size pointers tree |
	size := 20000.
	pointers := (1 to: size) collect: [ :node |
			            node = size
				            ifTrue: [ #(  ) ]
				            ifFalse: [ { (node + 1 + HeapGraph ephemeronFlag) } ] ].
	pointers := pointers , ((1 to: size - 1) collect: [ :node |
			             {
				             0.
				             (node + HeapGraph weakFlag).
				             (node + 1 + HeapGraph weakFlag) } ]).
	tree := HeapDominatorTree
		        on: (HeapGraph pointers: pointers roots: { 1 } , (size + 1 to: size * 2 - 1))
		        ephemerons: (size + 1 to: size * 2 - 1).
	self assert: (tree retainedSizeOf: 1) equals: size * 16
]

{ #category : 'tests - pointers' }
HeapGraphTest >> testMarks [

	| graph |
	graph := HeapGraph
		         pointers: {
				         {
					         (2 + HeapGraph weakFlag).
					         (3 + HeapGraph ephemeronFlag).
					         3 }.
				         #(  ).
				         #(  ) }
		         roots: #( 1 ).
	self assert: (graph isWeakAt: 1).
	self deny: (graph isEphemeronAt: 1).
	self assert: (graph targetAt: 1) equals: 2.
	self assert: (graph strongTargetAt: 1) equals: 0.
	self assert: (graph isEphemeronAt: 2).
	self deny: (graph isWeakAt: 2).
	self assert: (graph strongTargetAt: 2) equals: 3.
	self deny: ((graph isWeakAt: 3) or: [ graph isEphemeronAt: 3 ])
]

{ #category : 'tests - dominators' }
HeapGraphTest >> testNodeWithoutWay [

	| tree |
	tree := (HeapGraph pointers: #( #(  ) #( 1 ) ) roots: #( 1 )) dominators.
	self assert: (tree dominatorOf: 2) equals: 0.
	self deny: (tree reaches: 2).
	self assert: tree reachedCount equals: 1
]

{ #category : 'tests - pointers' }
HeapGraphTest >> testOwnerOfPointer [

	| graph |
	graph := HeapGraph pointers: #( #(  ) #( 1 3 ) #(  ) #(  ) #( 2 ) #(  ) ) roots: #( 5 ).
	self assert: ((1 to: 4) collect: [ :position | graph ownerOfPointerAt: position ] as: Array) equals: #( 2 2 5 7 )
]

{ #category : 'tests - pointers' }
HeapGraphTest >> testPointersTo [

	| graph found |
	graph := HeapGraph
		         pointers: {
				         #( 2 ).
				         #(  ).
				         {
					         1.
					         (2 + HeapGraph weakFlag) } }
		         roots: #( 1 3 ).
	found := OrderedCollection new.
	graph pointersTo: 2 do: [ :position | found add: position ].
	self assert: found asArray equals: #( 1 3 )
]

{ #category : 'tests - ways' }
HeapGraphTest >> testShortestWay [

	| graph finder |
	graph := HeapGraph pointers: #( #( 2 3 ) #( 5 ) #( 4 ) #( 5 ) #(  ) ) roots: #( 1 ).
	finder := HeapWayFinder on: graph.
	finder findAll.
	self assert: (finder wayTo: 5) equals: #( 6 1 3 ).
	finder cut: 1.
	finder findAll.
	self assert: (finder wayTo: 5) equals: #( 6 2 4 5 ).
	self deny: (finder reaches: 2)
]

{ #category : 'tests - ephemerons' }
HeapGraphTest >> testSizesWithEphemerons [
	"What a node holds is never more than what goes away with it, and it is more than the tree alone says for some nodes. Each node takes 16 bytes."

	| more |
	more := 0.
	1 to: 60 do: [ :seed |
			| graph tree plain all |
			graph := self ephemeronGraphWithSeed: seed.
			tree := HeapDominatorTree on: graph ephemerons: (31 to: 38).
			plain := graph dominators.
			all := self nodesAliveIn: graph without: 0.
			tree reachedNodesDo: [ :node |
					| gone |
					gone := all size - (self nodesAliveIn: graph without: node) size.
					self assert: (tree retainedSizeOf: node) <= (gone * 16).
					self assert: (tree retainedCountOf: node) * 16 equals: (tree retainedSizeOf: node).
					self assert: (tree retainedSizeOf: node) >= (plain retainedSizeOf: node).
					(tree retainedSizeOf: node) > (plain retainedSizeOf: node) ifTrue: [ more := more + 1 ] ] ].
	self assert: more > 60
]

{ #category : 'tests - ephemerons' }
HeapGraphTest >> testValueCountsForItsEphemeron [
	"The root 5 holds the key 1 and the dictionary 2. The ephemeron 3 is in the dictionary, and 4 is its value."

	| graph tree |
	graph := HeapGraph
		         pointers: {
				         { (4 + HeapGraph ephemeronFlag) }.
				         #( 3 ).
				         {
					         0.
					         (1 + HeapGraph weakFlag).
					         (4 + HeapGraph weakFlag) }.
				         #(  ) }
		         roots: #( 1 2 ).
	tree := HeapDominatorTree on: graph ephemerons: #( 3 ).
	self assert: (tree dominatorOf: 4) equals: 1.
	self assert: ((1 to: 4) collect: [ :node | tree retainedCountOf: node ]) equals: #( 2 3 2 1 ).
	self assert: ((1 to: 5) collect: [ :node | tree retainedSizeOf: node ]) equals: #( 32 48 32 16 64 )
]

{ #category : 'tests - ephemerons' }
HeapGraphTest >> testValueThatHoldsItsEphemeron [
	"The value of the ephemeron 4 is the dictionary 2. Only the owner 5 holds it, and not the key 1."

	| graph |
	graph := self graphOfDictionaryWithRoots: #( 1 5 ).
	self assert: (graph dominators dominatorOf: 2) equals: graph root.
	HeapInnerEphemerons new removeFrom: graph ephemerons: #( 4 ).
	self assert: (graph targetAt: 1) equals: 0.
	self assert: (graph dominators dominatorOf: 2) equals: 5
]

{ #category : 'tests - ephemerons' }
HeapGraphTest >> testValueThatHoldsItsEphemeronWithOthers [
	"Here a root points to the ephemeron too. So the ephemeron can keep the dictionary, and the pointer stays."

	| graph |
	graph := self graphOfDictionaryWithRoots: #( 1 4 5 ).
	HeapInnerEphemerons new removeFrom: graph ephemerons: #( 4 ).
	self assert: (graph isEphemeronAt: 1).
	self assert: (graph targetAt: 1) equals: 2
]

{ #category : 'tests - ways' }
HeapGraphTest >> testWayFromAnotherNode [

	| graph finder |
	graph := HeapGraph pointers: #( #( 2 ) #( 3 1 ) #(  ) ) roots: #( 1 ).
	finder := HeapWayFinder on: graph.
	finder start: 2.
	finder findUntil: 3.
	self assert: (finder wayTo: 3) equals: #( 2 ).
	self assertEmpty: (finder wayTo: 2)
]
