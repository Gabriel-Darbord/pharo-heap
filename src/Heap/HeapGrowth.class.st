"
I compare two snapshots of an image, and say what is new, what is gone and what holds more.

	| before |
	before := HeapSnapshot take.
	MyWindow new open; close.
	HeapSnapshot take growthSince: before

An action that is done ten times shows what grows ten times, and the noise of the rest of the image goes away:

	(HeapGrowth of: [ MyWindow new open; close ] times: 10) repeated

- `byClass` answers how the number and the memory of the instances of each class changed.
- `byHolder` answers which old object holds the new objects. This is where a leak shows.
- `newObjects`, `goneObjects` and `largerObjects` answer the objects.

I know an object again by its identity when both snapshots are of this image. In files, and for objects that died since, I compare the class, the size and the identity hash. The VM gives the same hash to several objects, so a few new objects can then be taken for old ones that are gone.

`matches at: node` is the number that a node of the new snapshot had in the old one, or 0.

New links of a list hang on old links, and new nodes of a tree on old nodes. There the holder is what holds the whole list or tree. `wholes` has it for each old link that I looked at, because a list can be very long.
"
Class {
	#name : 'HeapGrowth',
	#superclass : 'Object',
	#instVars : [
		'before',
		'after',
		'matches',
		'gone',
		'times',
		'wholes'
	],
	#category : 'Heap-Growth',
	#package : 'Heap',
	#tag : 'Growth'
}

{ #category : 'instance creation' }
HeapGrowth class >> from: anOldSnapshot to: aSnapshot [

	^ self new
		  setBefore: anOldSnapshot after: aSnapshot;
		  yourself
]

{ #category : 'instance creation' }
HeapGrowth class >> of: aBlock times: anInteger [
	"Do an action once, so that what it only sets up the first time is there. Then answer what doing it so many times more leaves behind. A closed window may live a little longer, so wait before each snapshot."

	| before |
	aBlock value.
	HeapPause new untilWindowsAreGone.
	before := HeapSnapshot take.
	anInteger timesRepeat: aBlock.
	HeapPause new untilWindowsAreGone.
	^ (self from: before to: HeapSnapshot take)
		  times: anInteger;
		  yourself
]

{ #category : 'accessing' }
HeapGrowth >> after [

	^ after
]

{ #category : 'accessing' }
HeapGrowth >> before [

	^ before
]

{ #category : 'accessing' }
HeapGrowth >> byClass [
	"Answer a HeapClassGrowth for each class with more or fewer instances, or with larger or smaller ones. The one that grew most is the first."

	| growths |
	growths := Dictionary new.
	self count: before with: -1 in: growths.
	self count: after with: 1 in: growths.
	^ (growths values reject: [ :growth | growth isEmpty ]) asArray sort: [ :a :b |
		  a bytes > b bytes or: [ a bytes = b bytes and: [ a className <= b className ] ] ]
]

{ #category : 'accessing' }
HeapGrowth >> byHolder [
	"Answer a HeapHolderGrowth for each old object that holds new ones, and for each class of these. The new objects that the old one holds directly are listed, and those of the same class behind them are counted. The one that holds most bytes is the first."

	| growths |
	growths := Dictionary new.
	self newNodesDo: [ :node |
			| holder |
			holder := self oldHolderOf: node.
			(holder > 0 and: [ (self isStorage: node) not ]) ifTrue: [
					| object |
					object := after objectAt: node.
					(growths
						 at: holder -> object className
						 ifAbsentPut: [ HeapHolderGrowth holder: (after objectAt: holder) className: object className ])
						add: object
						behind: (self numberOfNewBehind: node) ] ].
	^ growths values asArray sort: [ :a :b | a bytes >= b bytes ]
]

{ #category : 'accessing' }
HeapGrowth >> bytes [
	"Answer how many bytes more the new snapshot has."

	^ after retainedSize - before retainedSize
]

{ #category : 'private' }
HeapGrowth >> count: aSnapshot with: factor in: aDictionary [
	"Count by the node of the class first, in arrays of numbers. With millions of objects, a lookup by name for each one makes much garbage."

	| graph counts units |
	graph := aSnapshot graph.
	counts := WordArray new: graph size.
	units := WordArray new: graph size.
	aSnapshot dominators reachedNodesDo: [ :node |
			| class |
			class := graph targetAt: (graph firstPointerOf: node).
			counts at: class put: (counts at: class) + 1.
			units at: class put: (units at: class) + (graph unitsOf: node) ].
	aSnapshot classes do: [ :class |
			(aDictionary at: class name ifAbsentPut: [ HeapClassGrowth className: class name ])
				addCount: (counts at: class node) * factor
				bytes: (units at: class node) * 8 * factor ]
]

{ #category : 'enumerating' }
HeapGrowth >> goneNodesDo: aBlock [

	before dominators reachedNodesDo: [ :node |
			| match |
			match := gone at: node.
			(match = 0 or: [ (after dominators reaches: match) not ]) ifTrue: [ aBlock value: node ] ]
]

{ #category : 'accessing' }
HeapGrowth >> goneObjects [
	"Answer the objects of the old snapshot that no way leads to in the new one."

	| found |
	found := OrderedCollection new.
	self goneNodesDo: [ :node | found add: (before objectAt: node) ].
	^ found asArray
]

{ #category : 'private' }
HeapGrowth >> holderOf: node [
	"The inner array of a collection stands for the collection."

	| holder |
	holder := after dominators dominatorOf: node.
	^ (holder ~= after graph root and: [ self isStorage: holder ])
		  ifTrue: [ after dominators dominatorOf: holder ]
		  ifFalse: [ holder ]
]

{ #category : 'initialization' }
HeapGrowth >> initialize [

	super initialize.
	times := 1.
	wholes := Dictionary new
]

{ #category : 'testing' }
HeapGrowth >> is: node insideWith: difference [
	"Tell whether the holder of this node grew by nearly the same number of bytes, because the node is a part of it."

	| holder old |
	holder := after dominators dominatorOf: node.
	(holder = after graph root or: [ self isNew: holder ]) ifTrue: [ ^ false ].
	old := matches at: holder.
	^ difference * 10 > ((after dominators retainedSizeOf: holder) - (before dominators retainedSizeOf: old) * 9)
]

{ #category : 'testing' }
HeapGrowth >> isLinked: node [
	"Tell whether an object of the same class holds this one in a variable with a name, as the links of a list and the nodes of a tree do. An array in an array is something else."

	| holder class |
	holder := after dominators dominatorOf: node.
	holder = after graph root ifTrue: [ ^ false ].
	class := after classOf: node.
	^ class fixedSize > 0 and: [ class == (after classOf: holder) ]
]

{ #category : 'testing' }
HeapGrowth >> isNew: node [
	"What the old snapshot had as garbage, or as a part of the tool, counts as new when a way leads to it now."

	| old |
	node = after graph root ifTrue: [ ^ false ].
	old := matches at: node.
	^ old = 0 or: [ (before dominators reaches: old) not ]
]

{ #category : 'testing' }
HeapGrowth >> isStorage: node [
	"Tell whether the node is the inner array of a collection. When a collection grows, its array is new, but the elements are what matters."

	| holder class |
	holder := after dominators dominatorOf: node.
	holder = after graph root ifTrue: [ ^ false ].
	(#( 'Array' 'WeakArray' ) includes: (after classOf: node) name) ifFalse: [ ^ false ].
	class := after classOf: holder.
	^ class hasPointers and: [ class variableNames includes: 'array' ]
]

{ #category : 'accessing' }
HeapGrowth >> largerObjects [
	"Answer associations from an old object to the number of bytes that it holds more. The one that grew most is the first. As in HeapSnapshot>>#largest:, the inside of an object is left out."

	| found |
	found := OrderedCollection new.
	after dominators reachedNodesDo: [ :node |
			| old difference |
			old := matches at: node.
			old > 0 ifTrue: [
					difference := (after dominators retainedSizeOf: node) - (before dominators retainedSizeOf: old).
					(difference > 0 and: [ (self is: node insideWith: difference) not ]) ifTrue: [
						found add: (after objectAt: node) -> difference ] ] ].
	^ found asArray sort: [ :a :b | a value >= b value ]
]

{ #category : 'enumerating' }
HeapGrowth >> newNodesDo: aBlock [

	after dominators reachedNodesDo: [ :node | (self isNew: node) ifTrue: [ aBlock value: node ] ]
]

{ #category : 'accessing' }
HeapGrowth >> newObjects [
	"Answer the objects that no way led to in the old snapshot, or that did not exist."

	| found |
	found := OrderedCollection new.
	self newNodesDo: [ :node | found add: (after objectAt: node) ].
	^ found asArray
]

{ #category : 'private' }
HeapGrowth >> numberOfNewBehind: node [
	"Answer how many new objects of the same class this one holds, directly or not."

	| graph class pending count |
	graph := after graph.
	class := graph targetAt: (graph firstPointerOf: node).
	count := 0.
	pending := OrderedCollection withAll: (after dominators childrenOf: node).
	[ pending isEmpty ] whileFalse: [
			| each |
			each := pending removeLast.
			((graph targetAt: (graph firstPointerOf: each)) = class and: [ self isNew: each ]) ifTrue: [ count := count + 1 ].
			pending addAll: (after dominators childrenOf: each) ].
	^ count
]

{ #category : 'private' }
HeapGrowth >> oldHolderOf: node [
	"Answer the holder of a new node when it is old, and 0 when it is new too. When it is a link of a list, answer what holds the list."

	| holder |
	holder := self holderOf: node.
	(self isNew: holder) ifTrue: [ ^ 0 ].
	^ (self isLinked: node)
		  ifTrue: [ self wholeOf: holder ]
		  ifFalse: [ holder ]
]

{ #category : 'printing' }
HeapGrowth >> printOn: aStream [
	"Show the holders first: they say where a leak is."

	aStream
		nextPutAll: self bytes asStringWithCommas;
		nextPutAll: ' bytes more'.
	self byHolder , self byClass do: [ :growth |
			aStream
				cr;
				print: growth ]
]

{ #category : 'accessing' }
HeapGrowth >> repeated [
	"Answer the parts of `byHolder` where the action can have left an object each time that it was done: there are at least as many new ones as times. An action can also leave more, and the rest of the image can add some."

	^ self byHolder select: [ :growth | growth total >= times ]
]

{ #category : 'initialization' }
HeapGrowth >> setBefore: anOldSnapshot after: aSnapshot [

	| matcher |
	before := anOldSnapshot.
	after := aSnapshot.
	matcher := HeapMatcher new.
	matcher
		before: before after: after;
		match.
	matches := matcher matches.
	gone := matcher reverseMatches
]

{ #category : 'accessing' }
HeapGrowth >> times: anInteger [
	"Say how many times the action was done between the snapshots."

	times := anInteger
]

{ #category : 'private' }
HeapGrowth >> wholeAt: link [
	"Answer what holds the list when this is its first link, or when it is known already, and 0 otherwise. When several objects hold the list, or a new one does, the first link stands for it."

	^ wholes at: link ifAbsent: [
			  | holder |
			  holder := self holderOf: link.
			  (holder = after graph root or: [ self isNew: holder ])
				  ifTrue: [ link ]
				  ifFalse: [
						  (self isLinked: link)
							  ifTrue: [ 0 ]
							  ifFalse: [ holder ] ] ]
]

{ #category : 'private' }
HeapGrowth >> wholeOf: link [
	"Answer what holds the whole list, or the whole tree, that this old link is in."

	| links whole |
	links := OrderedCollection with: link.
	[
		whole := self wholeAt: links last.
		whole = 0 ] whileTrue: [ links add: (self holderOf: links last) ].
	links do: [ :each | wholes at: each put: whole ].
	^ whole
]
