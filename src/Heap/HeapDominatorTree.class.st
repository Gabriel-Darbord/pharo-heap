"
I know, for each node of a graph, which single node keeps it alive, and how much memory goes away with it.

A node D dominates a node N when every way from the root to N goes through D. The nearest one is the dominator of N, its holder: when it goes away, N goes away. The holders make a tree, and the retained size of a node is the size of all nodes below it, and its own.

I use the algorithm of Lengauer and Tarjan, in its simple version (A Fast Algorithm for Finding Dominators in a Flowgraph, 1979). It takes O(p log n) steps for n nodes and p pointers, whatever the shape of the graph.

	| tree |
	tree := (HeapGraph pointers: #( #( 2 3 ) #( 4 ) #( 4 ) #( ) ) roots: #( 1 )) dominators.
	tree dominatorOf: 4. ""1, because 2 and 3 both point to 4""
"
Class {
	#name : 'HeapDominatorTree',
	#superclass : 'Object',
	#instVars : [
		'graph',
		'dominators',
		'retainedSizes',
		'childOffsets',
		'children',
		'reachedCount'
	],
	#category : 'Heap-Graph',
	#package : 'Heap',
	#tag : 'Graph'
}

{ #category : 'instance creation' }
HeapDominatorTree class >> on: aGraph [

	^ self new
		  graph: aGraph;
		  build;
		  yourself
]

{ #category : 'building' }
HeapDominatorTree >> build [

	| builder |
	builder := HeapDominatorBuilder new.
	builder graph: graph.
	builder build.
	self collectSizesFrom: builder.
	self collectChildrenFrom: builder
]

{ #category : 'accessing' }
HeapDominatorTree >> childrenOf: node [
	"Answer the nodes that this one holds alone, in no order."

	^ children copyFrom: (childOffsets at: node) to: (childOffsets at: node + 1) - 1
]

{ #category : 'building' }
HeapDominatorTree >> collectChildrenFrom: aBuilder [

	| nodes total |
	nodes := aBuilder nodes.
	childOffsets := WordArray new: graph root + 1.
	2 to: reachedCount do: [ :number |
			| dominator |
			dominator := dominators at: (nodes at: number).
			childOffsets at: dominator put: (childOffsets at: dominator) + 1 ].
	total := 1.
	1 to: childOffsets size do: [ :node |
			total := total + (childOffsets at: node).
			childOffsets at: node put: total ].
	children := WordArray new: total - 1.
	2 to: reachedCount do: [ :number |
			| node dominator free |
			node := nodes at: number.
			dominator := dominators at: node.
			free := (childOffsets at: dominator) - 1.
			childOffsets at: dominator put: free.
			children at: free put: node ]
]

{ #category : 'building' }
HeapDominatorTree >> collectSizesFrom: aBuilder [
	"A node has a higher number than its dominator, so going down adds each node to its dominator when its own size is complete."

	| nodes numbers |
	nodes := aBuilder nodes.
	numbers := aBuilder dominators.
	reachedCount := aBuilder reachedCount.
	dominators := WordArray new: graph root.
	retainedSizes := WordArray new: graph root.
	reachedCount to: 2 by: -1 do: [ :number |
			| node dominator |
			node := nodes at: number.
			dominator := nodes at: (numbers at: number).
			dominators at: node put: dominator.
			retainedSizes at: node put: (retainedSizes at: node) + (graph unitsOf: node).
			retainedSizes at: dominator put: (retainedSizes at: dominator) + (retainedSizes at: node) ]
]

{ #category : 'accessing' }
HeapDominatorTree >> dominatorOf: node [
	"Answer the only holder of this node: the nearest node that every way from the root goes through. It is the root itself when several roots lead to the node, and 0 when no way does."

	^ dominators at: node
]

{ #category : 'initialization' }
HeapDominatorTree >> graph: aGraph [

	graph := aGraph
]

{ #category : 'testing' }
HeapDominatorTree >> is: node heldBy: holder [
	"Tell whether this node goes away with the other one."

	| current |
	current := node.
	[ current = 0 or: [ current = holder ] ] whileFalse: [ current := dominators at: current ].
	^ current = holder and: [ self reaches: node ]
]

{ #category : 'accessing' }
HeapDominatorTree >> numberOfChildrenOf: node [

	^ (childOffsets at: node + 1) - (childOffsets at: node)
]

{ #category : 'accessing' }
HeapDominatorTree >> reachedCount [
	"The number of objects that some way leads to."

	^ reachedCount - 1
]

{ #category : 'enumerating' }
HeapDominatorTree >> reachedNodesDo: aBlock [
	"Evaluate the block with each object that some way leads to, in the order of the graph."

	1 to: graph size do: [ :node | (dominators at: node) > 0 ifTrue: [ aBlock value: node ] ]
]

{ #category : 'testing' }
HeapDominatorTree >> reaches: node [

	^ (dominators at: node) > 0 or: [ node = graph root ]
]

{ #category : 'accessing' }
HeapDominatorTree >> retainedCountOf: node [
	"Answer how many objects go away with this node, itself included."

	| pending total |
	pending := OrderedCollection with: node.
	total := 0.
	[ pending isEmpty ] whileFalse: [
			total := total + 1.
			pending addAll: (self childrenOf: pending removeLast) ].
	^ total
]

{ #category : 'accessing' }
HeapDominatorTree >> retainedSizeOf: node [
	"Answer how many bytes become free when this node goes away."

	^ (retainedSizes at: node) * 8
]
