"
I test what a growth finds between two snapshots of this image. My examples are kept by `HeapSampleNode class>>#kept:`.
"
Class {
	#name : 'HeapGrowthTest',
	#superclass : 'HeapTestCase',
	#category : 'Heap-Tests-Tests',
	#package : 'Heap-Tests',
	#tag : 'Tests'
}

{ #category : 'running' }
HeapGrowthTest >> tearDown [

	HeapSampleNode kept: nil.
	super tearDown
]

{ #category : 'tests' }
HeapGrowthTest >> testActionDoneTenTimes [

	| growth found |
	HeapSampleNode kept: OrderedCollection new.
	growth := HeapGrowth of: [ HeapSampleNode kept add: (HeapSampleNode first: 'text' copy second: nil) ] times: 10.
	found := growth repeated detect: [ :each | each className = 'HeapSampleNode' ].
	self assert: found count equals: 10.
	self assert: found holder object identicalTo: HeapSampleNode kept.
	self assert: found bytes equals: 10 * (24 + 16).
	self assert: (growth byClass detect: [ :each | each className = 'HeapSampleNode' ]) count equals: 10
]

{ #category : 'tests' }
HeapGrowthTest >> testActionThatLeavesOneMore [
	"Something else in the image can add an object of the same class."

	| growth count |
	count := 0.
	HeapSampleNode kept: OrderedCollection new.
	growth := HeapGrowth
		          of: [
				          count := count + 1.
				          HeapSampleNode kept add: HeapSampleNode new.
				          count = 5 ifTrue: [ HeapSampleNode kept add: HeapSampleNode new ] ]
		          times: 10.
	self assert: (growth repeated detect: [ :each | each className = 'HeapSampleNode' ]) count equals: 11
]

{ #category : 'tests' }
HeapGrowthTest >> testArrayInArrayIsTheHolder [
	"An array in another one is no link: the inner one is what grows."

	| growth inner |
	inner := Array new: 11.
	HeapSampleNode kept: (Array with: inner).
	inner := nil.
	growth := HeapGrowth of: [ HeapSampleNode kept first at: (HeapSampleNode kept first indexOf: nil) put: (Array new: 3) ] times: 10.
	self assert: (growth repeated anySatisfy: [ :each | each holder object == HeapSampleNode kept first and: [ each count = 10 ] ])
]

{ #category : 'tests' }
HeapGrowthTest >> testHarmlessActionIsNotRepeated [

	| growth |
	HeapSampleNode kept: OrderedCollection new.
	growth := HeapGrowth
		          of: [
				          HeapSampleNode kept add: HeapSampleNode new.
				          HeapSampleNode kept removeFirst ]
		          times: 10.
	self assertEmpty: (growth repeated select: [ :each | each className = 'HeapSampleNode' ])
]

{ #category : 'tests' }
HeapGrowthTest >> testLargerObjects [
	"The node grew, and so did what holds it, up to its class. Only the outermost is shown."

	| before after larger |
	HeapSampleNode kept: HeapSampleNode new.
	before := HeapSnapshot take.
	HeapSampleNode kept first: (ByteArray new: 1000).
	after := HeapSnapshot take.
	larger := (after growthSince: before) largerObjects select: [ :each |
		          after dominators is: (after objectFor: HeapSampleNode kept) node heldBy: each key node ].
	self assert: larger size equals: 1.
	self assert: larger first value equals: 1000 + 8
]

{ #category : 'tests' }
HeapGrowthTest >> testLinkedListGrows [
	"Each link holds the one before, so the list holds only one new link itself. The eleventh one is the link that was there before."

	| growth found |
	HeapSampleNode kept: (Array new: 1).
	growth := HeapGrowth
		          of: [ HeapSampleNode kept at: 1 put: (HeapSampleNode first: HeapSampleNode kept first second: nil) ]
		          times: 10.
	found := growth repeated detect: [ :each | each className = 'HeapSampleNode' ].
	self assert: found count equals: 1.
	self assert: found behind equals: 9.
	self assert: found total equals: 10.
	self assert: found holder object identicalTo: HeapSampleNode kept.
	self assert: found printString equals: 'an Array holds 1 new HeapSampleNode with 9 more behind (264 bytes)'
]

{ #category : 'tests' }
HeapGrowthTest >> testListGrowsAtItsBeginning [

	| growth found |
	HeapSampleNode kept: LinkedList new.
	growth := HeapGrowth of: [ HeapSampleNode kept addFirst: Link new ] times: 10.
	found := growth repeated detect: [ :each | each className = 'Link' ].
	self assert: found total equals: 10.
	self assert: found holder object identicalTo: HeapSampleNode kept
]

{ #category : 'tests' }
HeapGrowthTest >> testListGrowsAtItsEnd [
	"The list points to its last link, and the old last link to the nine others. All ten belong to the list."

	| growth found |
	HeapSampleNode kept: LinkedList new.
	growth := HeapGrowth of: [ HeapSampleNode kept addLast: Link new ] times: 10.
	found := growth repeated detect: [ :each | each className = 'Link' ].
	self assert: found total equals: 10.
	self assert: found holder object identicalTo: HeapSampleNode kept.
	self assert: (growth byHolder count: [ :each | each className = 'Link' ]) equals: 1
]

{ #category : 'tests' }
HeapGrowthTest >> testNewAndGone [

	| before growth old new |
	old := HeapSampleNode new.
	HeapSampleNode kept: {
			old.
			nil }.
	before := HeapSnapshot take.
	new := HeapSampleNode new.
	HeapSampleNode kept at: 1 put: new.
	old := nil.
	growth := HeapSnapshot take growthSince: before.
	self assert: (growth newObjects anySatisfy: [ :each | each object == new ]).
	self assert: (growth goneObjects count: [ :each | each className = 'HeapSampleNode' ]) equals: 1.
	self assertEmpty: (growth byClass select: [ :each | each className = 'HeapSampleNode' ])
]

{ #category : 'tests' }
HeapGrowthTest >> testTreeGrows [
	"The old tree has 16 leaves. Each new node goes below another one."

	| growth found path |
	HeapSampleNode kept: (Array with: (self treeWithDepth: 5)).
	path := 0.
	growth := HeapGrowth
		          of: [
				          | leaf |
				          leaf := HeapSampleNode kept first.
				          1 to: 4 do: [ :bit |
						          leaf := (path bitAt: bit) = 0
							                  ifTrue: [ leaf first ]
							                  ifFalse: [ leaf second ] ].
				          leaf first: HeapSampleNode new.
				          path := path + 1 ]
		          times: 10.
	found := growth repeated detect: [ :each | each className = 'HeapSampleNode' ].
	self assert: found count equals: 10.
	self assert: found holder object identicalTo: HeapSampleNode kept
]

{ #category : 'examples' }
HeapGrowthTest >> treeWithDepth: anInteger [

	^ anInteger = 1
		  ifTrue: [ HeapSampleNode new ]
		  ifFalse: [ HeapSampleNode first: (self treeWithDepth: anInteger - 1) second: (self treeWithDepth: anInteger - 1) ]
]
