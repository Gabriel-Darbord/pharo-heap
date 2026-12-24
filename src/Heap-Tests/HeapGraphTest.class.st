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
