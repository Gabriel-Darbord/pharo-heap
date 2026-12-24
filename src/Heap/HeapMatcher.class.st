"
I find the objects of one snapshot in another one. `HeapGrowth` says how I know them again.

- `matches at: node` is the number that a node of the new snapshot had in the old one, or 0.
- `reverseMatches` is the same from the old one to the new one.
- `heads` and `links` are a hash table of the objects of the old snapshot, by their identity hash.
- `unhashed` has the objects of the old snapshot without an identity hash. The VM gives an object its hash when somebody asks for it, so many objects of an image file have none. All I can say of these is how many there are: I match one with any other of the same class and size, in the order of the memory.
"
Class {
	#name : 'HeapMatcher',
	#superclass : 'Object',
	#instVars : [
		'before',
		'after',
		'matches',
		'reverseMatches',
		'heads',
		'links',
		'unhashed'
	],
	#category : 'Heap-Growth',
	#package : 'Heap',
	#tag : 'Growth'
}

{ #category : 'initialization' }
HeapMatcher >> before: aSnapshot after: anotherSnapshot [

	before := aSnapshot.
	after := anotherSnapshot
]

{ #category : 'matching' }
HeapMatcher >> fillTable [

	| mask hashes |
	hashes := before hashes.
	mask := (hashes size asLargerPowerOfTwo min: 1 << 22) - 1.
	heads := WordArray new: mask + 1.
	links := WordArray new: hashes size.
	unhashed := Dictionary new.
	hashes size to: 1 by: -1 do: [ :node |
			(hashes at: node) = 0
				ifTrue: [ (before graph unitsOf: node) > 0 ifTrue: [ self link: node ] ]
				ifFalse: [
						| bucket |
						bucket := ((hashes at: node) bitAnd: mask) + 1.
						links at: node put: (heads at: bucket).
						heads at: bucket put: node ] ]
]

{ #category : 'testing' }
HeapMatcher >> is: old sameAs: node [
	"Two living objects are compared by identity. An object that lives cannot be the same as one that is dead."

	| first second |
	first := before livingAt: old.
	second := after livingAt: node.
	(before isLiving and: [ after isLiving and: [ first ~~ nil or: [ second ~~ nil ] ] ]) ifTrue: [ ^ first == second ].
	((before graph unitsOf: old) = (after graph unitsOf: node) and: [ (before graph unitsOf: old) > 0 ]) ifFalse: [ ^ false ].
	^ (before classOf: old) name = (after classOf: node) name
]

{ #category : 'matching' }
HeapMatcher >> link: node [
	"Put the node before the others of its class and size."

	| nodes size |
	nodes := unhashed at: (before classOf: node) name ifAbsentPut: [ Dictionary new ].
	size := before graph unitsOf: node.
	links at: node put: (nodes at: size ifAbsent: [ 0 ]).
	nodes at: size put: node
]

{ #category : 'matching' }
HeapMatcher >> match [

	self fillTable.
	matches := WordArray new: after graph size.
	reverseMatches := WordArray new: before graph size.
	1 to: after graph size do: [ :node |
			| old |
			old := self oldNodeOf: node.
			old > 0 ifTrue: [
					matches at: node put: old.
					reverseMatches at: old put: node ] ].
	heads := links := nil
]

{ #category : 'accessing' }
HeapMatcher >> matches [

	^ matches
]

{ #category : 'matching' }
HeapMatcher >> oldNodeOf: node [

	| hash old |
	hash := after hashes at: node.
	old := hash = 0
		       ifTrue: [ 0 ]
		       ifFalse: [ heads at: (hash bitAnd: heads size - 1) + 1 ].
	[ old = 0 ] whileFalse: [
			((before hashes at: old) = hash and: [ (reverseMatches at: old) = 0 and: [ self is: old sameAs: node ] ]) ifTrue: [ ^ old ].
			old := links at: old ].
	^ unhashed isEmpty
		  ifTrue: [ 0 ]
		  ifFalse: [ self unhashedNodeFor: node ]
]

{ #category : 'accessing' }
HeapMatcher >> reverseMatches [

	^ reverseMatches
]

{ #category : 'matching' }
HeapMatcher >> unhashedNodeFor: node [
	"Take the first one of the same class and size out of the list."

	| nodes size old |
	(after graph unitsOf: node) = 0 ifTrue: [ ^ 0 ].
	nodes := unhashed at: (after classOf: node) name ifAbsent: [ ^ 0 ].
	size := after graph unitsOf: node.
	old := nodes at: size ifAbsent: [ ^ 0 ].
	old > 0 ifTrue: [ nodes at: size put: (links at: old) ].
	^ old
]
