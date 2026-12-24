"
I find the shortest way from one node of a graph to the others, with a breadth-first walk. I do not follow weak pointers, nor the pointers that I am told to cut.

`arrivals at: node` is the position in the graph of the pointer by which the walk came to the node, or 0. A way is an array of such positions.

	| graph |
	graph := HeapGraph pointers: #( #( 2 3 ) #( 4 ) #( 4 ) #( ) ) roots: #( 1 ).
	(HeapWayFinder on: graph)
		findAll;
		wayTo: 4 ""#( 6 1 4 ): the pointer of the root, the first one of 1, the one of 2""
"
Class {
	#name : 'HeapWayFinder',
	#superclass : 'Object',
	#instVars : [
		'graph',
		'cuts',
		'start',
		'arrivals'
	],
	#category : 'Heap-Graph',
	#package : 'Heap',
	#tag : 'Graph'
}

{ #category : 'instance creation' }
HeapWayFinder class >> on: aGraph [

	^ self new
		  graph: aGraph;
		  yourself
]

{ #category : 'initialization' }
HeapWayFinder >> cut: position [
	"Do not follow this pointer."

	cuts add: position
]

{ #category : 'finding' }
HeapWayFinder >> findAll [
	"Find the ways to all nodes."

	self findUntil: 0
]

{ #category : 'finding' }
HeapWayFinder >> findUntil: goal [
	"Walk until this node is found."

	| queue first last |
	arrivals := WordArray new: graph root.
	queue := WordArray new: graph root.
	queue at: 1 put: start.
	first := last := 1.
	[ first <= last ] whileTrue: [
			| node |
			node := queue at: first.
			first := first + 1.
			(graph firstPointerOf: node) to: (graph lastPointerOf: node) do: [ :position |
					| target |
					target := graph strongTargetAt: position.
					(target > 0 and: [ (arrivals at: target) = 0 and: [ target ~= start and: [ (cuts includes: position) not ] ] ]) ifTrue: [
							arrivals at: target put: position.
							target = goal ifTrue: [ ^ self ].
							last := last + 1.
							queue at: last put: target ] ] ]
]

{ #category : 'initialization' }
HeapWayFinder >> graph: aGraph [

	graph := aGraph.
	start := graph root
]

{ #category : 'initialization' }
HeapWayFinder >> initialize [

	super initialize.
	cuts := Set new
]

{ #category : 'testing' }
HeapWayFinder >> reaches: node [

	^ node = start or: [ (arrivals at: node) > 0 ]
]

{ #category : 'initialization' }
HeapWayFinder >> start: node [
	"The ways begin at this node. Without this message, they begin at the root."

	start := node
]

{ #category : 'finding' }
HeapWayFinder >> wayTo: node [
	"Answer the positions of the pointers from the start to this node."

	| current way |
	way := OrderedCollection new.
	current := node.
	[ current = start ] whileFalse: [
			| position |
			position := arrivals at: current.
			way addFirst: position.
			current := graph ownerOfPointerAt: position ].
	^ way asArray
]
