"
I find the objects of one snapshot in another one. `HeapGrowth` says how I know them again.

- `matches at: node` is the number that a node of the new snapshot had in the old one, or 0.
- `reverseMatches` is the same from the old one to the new one.
- `heads` and `links` are a hash table of the objects of the old snapshot, by their identity hash.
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
		'links'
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
	1 to: hashes size do: [ :node |
			| bucket |
			bucket := ((hashes at: node) bitAnd: mask) + 1.
			links at: node put: (heads at: bucket).
			heads at: bucket put: node ]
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
	old := heads at: (hash bitAnd: heads size - 1) + 1.
	[ old = 0 ] whileFalse: [
			((before hashes at: old) = hash and: [ (reverseMatches at: old) = 0 and: [ self is: old sameAs: node ] ]) ifTrue: [ ^ old ].
			old := links at: old ].
	^ 0
]

{ #category : 'accessing' }
HeapMatcher >> reverseMatches [

	^ reverseMatches
]
