"
I keep the nodes that hold most, out of those that are added to me, and forget the others. So the largest of millions of nodes are found without sorting them all.

	| largest |
	largest := HeapLargest of: 20 in: heap dominators.
	(heap dominators childrenOf: 1) do: [ :node | largest add: node ].
	largest nodes ""the largest one is the first""
"
Class {
	#name : 'HeapLargest',
	#superclass : 'Object',
	#instVars : [
		'limit',
		'tree',
		'found'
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

	^ found size < limit or: [ (tree retainedSizeOf: node) > (tree retainedSizeOf: found last) ]
]

{ #category : 'adding' }
HeapLargest >> add: node [

	(self accepts: node) ifFalse: [ ^ self ].
	found add: node.
	found size > limit ifTrue: [ found removeLast ]
]

{ #category : 'accessing' }
HeapLargest >> nodes [

	^ found asArray
]

{ #category : 'initialization' }
HeapLargest >> setLimit: anInteger tree: aDominatorTree [

	limit := anInteger.
	tree := aDominatorTree.
	found := SortedCollection sortBlock: [ :a :b | (tree retainedSizeOf: a) >= (tree retainedSizeOf: b) ]
]
