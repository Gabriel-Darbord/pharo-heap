"
I find the dominators of a graph with the algorithm of Lengauer and Tarjan, and I am forgotten afterwards.

I give each node that can be reached a number, in the order in which a depth-first walk meets it. All my arrays but `numbers` are indexed by these numbers, and hold them.

- `numbers` gives the number of a node, 0 when no way leads to it, and `nodes` the node of a number.
- `parents` is the tree of the walk.
- `predecessorOffsets` and `predecessors` are the pointers, turned round.
- `semidominators`, `labels` and `ancestors` are those of the article, and `bucketHeads` and `bucketLinks` are its buckets, as linked lists.
- `path` is the stack that replaces the recursion of the article, which would be as deep as the longest linked list of the image.
"
Class {
	#name : 'HeapDominatorBuilder',
	#superclass : 'Object',
	#instVars : [
		'graph',
		'count',
		'numbers',
		'nodes',
		'parents',
		'semidominators',
		'labels',
		'ancestors',
		'dominators',
		'bucketHeads',
		'bucketLinks',
		'predecessorOffsets',
		'predecessors',
		'path'
	],
	#category : 'Heap-Graph',
	#package : 'Heap',
	#tag : 'Graph'
}

{ #category : 'building' }
HeapDominatorBuilder >> build [
	"Compute everything. The answers are then in `nodes` and `dominators`."

	self walk.
	self turnPointersRound.
	self findDominators
]

{ #category : 'accessing' }
HeapDominatorBuilder >> dominators [

	^ dominators
]

{ #category : 'building' }
HeapDominatorBuilder >> emptyBucketOf: parent [
	"The nodes whose semidominator is this one now know their dominator, or a node that has the same."

	| number |
	number := bucketHeads at: parent.
	[ number > 0 ] whileTrue: [
			| best |
			best := self evaluate: number.
			dominators at: number put: ((semidominators at: best) < (semidominators at: number)
					 ifTrue: [ best ]
					 ifFalse: [ parent ]).
			number := bucketLinks at: number ].
	bucketHeads at: parent put: 0
]

{ #category : 'building' }
HeapDominatorBuilder >> evaluate: number [
	"Answer the node with the smallest semidominator on the way up from this node in the forest. The way is made short for the next question."

	| length current |
	(ancestors at: number) = 0 ifTrue: [ ^ number ].
	length := 0.
	current := number.
	[ (ancestors at: (ancestors at: current)) > 0 ] whileTrue: [
			length := length + 1.
			path at: length put: current.
			current := ancestors at: current ].
	length to: 1 by: -1 do: [ :index |
			| node ancestor |
			node := path at: index.
			ancestor := ancestors at: node.
			(semidominators at: (labels at: ancestor)) < (semidominators at: (labels at: node)) ifTrue: [
				labels at: node put: (labels at: ancestor) ].
			ancestors at: node put: (ancestors at: ancestor) ].
	^ labels at: number
]

{ #category : 'building' }
HeapDominatorBuilder >> findDominators [
	"The steps 2 to 4 of the article."

	self initializeForest.
	count to: 2 by: -1 do: [ :number |
			| parent semidominator |
			parent := parents at: number.
			semidominator := number.
			(predecessorOffsets at: number) to: (predecessorOffsets at: number + 1) - 1 do: [ :position |
			semidominator := semidominator min: (semidominators at: (self evaluate: (predecessors at: position))) ].
			semidominators at: number put: semidominator.
			bucketLinks at: number put: (bucketHeads at: semidominator).
			bucketHeads at: semidominator put: number.
			ancestors at: number put: parent.
			self emptyBucketOf: parent ].
	2 to: count do: [ :number |
			(dominators at: number) = (semidominators at: number) ifFalse: [
				dominators at: number put: (dominators at: (dominators at: number)) ] ]
]

{ #category : 'accessing' }
HeapDominatorBuilder >> graph: aGraph [

	graph := aGraph
]

{ #category : 'building' }
HeapDominatorBuilder >> initializeForest [

	semidominators := WordArray new: count.
	labels := WordArray new: count.
	ancestors := WordArray new: count.
	dominators := WordArray new: count.
	bucketHeads := WordArray new: count.
	bucketLinks := WordArray new: count.
	path := WordArray new: count.
	1 to: count do: [ :number |
			semidominators at: number put: number.
			labels at: number put: number ]
]

{ #category : 'accessing' }
HeapDominatorBuilder >> nodes [

	^ nodes
]

{ #category : 'accessing' }
HeapDominatorBuilder >> numberOf: node [

	^ numbers at: node
]

{ #category : 'accessing' }
HeapDominatorBuilder >> numbers [

	^ numbers
]

{ #category : 'accessing' }
HeapDominatorBuilder >> predecessorsOf: node do: aBlock [
	"Evaluate the block with the node of each pointer that keeps this one alive."

	| number |
	number := numbers at: node.
	(predecessorOffsets at: number) to: (predecessorOffsets at: number + 1) - 1 do: [ :position |
	aBlock value: (nodes at: (predecessors at: position)) ]
]

{ #category : 'accessing' }
HeapDominatorBuilder >> reachedCount [
	"The number of nodes that some way leads to, with the root."

	^ count
]

{ #category : 'building' }
HeapDominatorBuilder >> turnPointersRound [
	"List the nodes that point to each node, by number. A first pass counts them, a second one writes them."

	| total |
	predecessorOffsets := WordArray new: count + 1.
	1 to: count do: [ :number |
			| node |
			node := nodes at: number.
			(graph firstPointerOf: node) to: (graph lastPointerOf: node) do: [ :position |
					| target |
					target := graph strongTargetAt: position.
					target > 0 ifTrue: [
							target := numbers at: target.
							predecessorOffsets at: target put: (predecessorOffsets at: target) + 1 ] ] ].
	total := 1.
	1 to: count + 1 do: [ :number |
			total := total + (predecessorOffsets at: number).
			predecessorOffsets at: number put: total ].
	predecessors := WordArray new: total - 1.
	1 to: count do: [ :number |
			| node |
			node := nodes at: number.
			(graph firstPointerOf: node) to: (graph lastPointerOf: node) do: [ :position |
					| target free |
					target := graph strongTargetAt: position.
					target > 0 ifTrue: [
							target := numbers at: target.
							free := (predecessorOffsets at: target) - 1.
							predecessorOffsets at: target put: free.
							predecessors at: free put: number ] ] ]
]

{ #category : 'building' }
HeapDominatorBuilder >> walk [
	"Number the nodes in the order of a depth-first walk from the root."

	| size current cursors |
	size := graph root.
	numbers := WordArray new: size.
	nodes := WordArray new: size.
	parents := WordArray new: size.
	cursors := WordArray new: size.
	count := 1.
	numbers at: graph root put: 1.
	nodes at: 1 put: graph root.
	cursors at: 1 put: (graph firstPointerOf: graph root).
	current := 1.
	[ current > 0 ] whileTrue: [
			| position target |
			position := cursors at: current.
			position > (graph lastPointerOf: (nodes at: current))
				ifTrue: [ current := parents at: current ]
				ifFalse: [
						cursors at: current put: position + 1.
						target := graph strongTargetAt: position.
						(target > 0 and: [ (numbers at: target) = 0 ]) ifTrue: [
								count := count + 1.
								numbers at: target put: count.
								nodes at: count put: target.
								parents at: count put: current.
								cursors at: count put: (graph firstPointerOf: target).
								current := count ] ] ]
]
