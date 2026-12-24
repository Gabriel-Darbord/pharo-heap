"
I keep the nodes that hold most, out of those that are added to me, and forget the others. So the largest of millions of nodes are found without sorting them all.

	| largest |
	largest := HeapLargest of: 20 in: heap dominators.
	(heap dominators childrenOf: 1) do: [ :node | largest add: node ].
	largest nodes ""the largest one is the first""

I let `found` become more than twice as long as the `limit`, and then sort it and keep the first ones. From then on a node must hold more than the last of these, the `threshold`. Of nodes with the same size, the first one that was added comes first.
"
Class {
	#name : 'HeapLargest',
	#superclass : 'Object',
	#instVars : [
		'limit',
		'tree',
		'found',
		'threshold'
	],
	#category : 'Heap-Model',
	#package : 'Heap',
	#tag : 'Model'
}

{ #category : 'instance creation' }
HeapLargest class >> of: anInteger in: aDominatorTree [

	^ self new
		  setLimit: anInteger tree: aDominatorTree;
		  yourself
]

{ #category : 'testing' }
HeapLargest >> accepts: node [
	"Tell whether the node holds enough to be kept."

	^ (tree retainedSizeOf: node) > threshold
]

{ #category : 'adding' }
HeapLargest >> add: node [

	(self accepts: node) ifFalse: [ ^ self ].
	found add: node.
	found size > (limit * 2 + 100) ifTrue: [ self forgetSmallOnes ]
]

{ #category : 'private' }
HeapLargest >> forgetSmallOnes [

	found := OrderedCollection withAll: self nodes.
	threshold := found ifEmpty: [ SmallInteger maxVal ] ifNotEmpty: [ tree retainedSizeOf: found last ]
]

{ #category : 'accessing' }
HeapLargest >> nodes [
	"The method sort: keeps the order of nodes with the same size."

	| sorted |
	sorted := found asArray sort: [ :a :b | (tree retainedSizeOf: a) >= (tree retainedSizeOf: b) ].
	^ sorted first: (limit min: sorted size)
]

{ #category : 'initialization' }
HeapLargest >> setLimit: anInteger tree: aDominatorTree [

	limit := anInteger.
	tree := aDominatorTree.
	found := OrderedCollection new.
	threshold := -1
]
