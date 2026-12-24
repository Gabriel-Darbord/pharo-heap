"
I give an ephemeron, and what holds it, their share of the values.

A value lives as long as the key and the ephemeron both live. A graph has no such pointers. In it only the key points to the value, so the tree of the holders puts the value below the key. But the value goes away with a dictionary of ephemerons too, and its size must count there. I add it.

A value has its *anchor*: the nearest node that holds all ephemerons with this value. When the anchor goes away, so does the value. I add the size of the value to the anchor and to the nodes above it, up to the first one that holds the value in the tree already. A value that is held by another one is not counted twice.

I leave a value out when something else than its keys points to it. So the sizes are never too large. They can be too small, when a value goes away only together with the value of another key.

- `holders` has the ephemerons of each value, and `anchors` the anchor of each value.
- `steps` counts the steps in the tree. In a graph with very long lists there would be too many, so I `giveUp` when there are more than ten for each object, and the values that are left have no share.
"
Class {
	#name : 'HeapEphemeronShare',
	#superclass : 'Object',
	#instVars : [
		'graph',
		'tree',
		'builder',
		'holders',
		'anchors',
		'steps',
		'giveUp'
	],
	#category : 'Heap-Graph',
	#package : 'Heap',
	#tag : 'Graph'
}

{ #category : 'building' }
HeapEphemeronShare >> addValuesOf: ephemeron [
	"The first slot has the key. The values that the key keeps in the graph are weak here. No way leads to them when none leads to the key."

	(tree reaches: ephemeron) ifFalse: [ ^ self ].
	(graph firstPointerOf: ephemeron) + 2 to: (graph lastPointerOf: ephemeron) do: [ :position |
			| value |
			value := graph targetAt: position.
			((graph isWeakAt: position) and: [ tree reaches: value ]) ifTrue: [
				(holders at: value ifAbsentPut: [ OrderedCollection new ]) add: ephemeron ] ]
]

{ #category : 'finding' }
HeapEphemeronShare >> anchorOf: value [
	"Answer the anchor, or nil when the value has none. Each pointer to the value must come from the key of one of the ephemerons, or from what the value holds itself."

	| waiting anchor |
	waiting := Dictionary new.
	(holders at: value) do: [ :ephemeron |
		(waiting at: (self keyOf: ephemeron) ifAbsentPut: [ OrderedCollection new ]) add: ephemeron ].
	builder predecessorsOf: value do: [ :node |
			| ephemerons |
			steps := steps + 1.
			ephemerons := waiting at: node ifAbsent: [ #(  ) ].
			ephemerons isEmpty
				ifTrue: [ (self is: node inside: value) ifFalse: [ ^ nil ] ]
				ifFalse: [
						| ephemeron |
						ephemeron := ephemerons removeLast.
						anchor := anchor ifNil: [ ephemeron ] ifNotNil: [ self commonHolderOf: anchor and: ephemeron ] ] ].
	anchor ifNil: [ ^ nil ].
	^ (self is: anchor inside: value) ifFalse: [ anchor ]
]

{ #category : 'building' }
HeapEphemeronShare >> collectSharesIn: shares [

	steps := 0.
	giveUp := [ ^ self ].
	anchors keysAndValuesDo: [ :value :anchor |
			| end units |
			end := self endFor: value from: anchor.
			units := tree retainedUnitsOf: value.
			end = anchor ifFalse: [
					shares add: [
							tree
								addValue: value
								units: units
								from: anchor
								to: end ] ] ]
]

{ #category : 'finding' }
HeapEphemeronShare >> commonHolderOf: node and: anotherNode [
	"A holder has a lower number than what it holds. A node is its own common holder with what is below it."

	| one other |
	one := node.
	other := anotherNode.
	[ one = other ] whileFalse: [
			(builder numberOf: one) > (builder numberOf: other)
				ifTrue: [ one := self holderOf: one ]
				ifFalse: [ other := self holderOf: other ] ].
	^ one
]

{ #category : 'finding' }
HeapEphemeronShare >> endFor: value from: anchor [
	"Answer the first node above the anchor that must not get the size: it holds the value already, or a value that holds this one."

	| end node |
	end := self commonHolderOf: anchor and: value.
	node := self holderOf: value.
	[ node = graph root ] whileFalse: [
			anchors at: node ifPresent: [ :other |
					| common |
					common := self commonHolderOf: anchor and: other.
					(builder numberOf: common) > (builder numberOf: end) ifTrue: [ end := common ] ].
			node := self holderOf: node ].
	^ end
]

{ #category : 'building' }
HeapEphemeronShare >> findAnchors [

	steps := 0.
	giveUp := [ ^ self ].
	holders keysDo: [ :value | (self anchorOf: value) ifNotNil: [ :anchor | anchors at: value put: anchor ] ]
]

{ #category : 'finding' }
HeapEphemeronShare >> holderOf: node [

	steps := steps + 1.
	steps > (graph root * 10) ifTrue: [ giveUp value ].
	^ tree dominatorOf: node
]

{ #category : 'initialization' }
HeapEphemeronShare >> initialize [

	super initialize.
	holders := Dictionary new.
	anchors := Dictionary new
]

{ #category : 'testing' }
HeapEphemeronShare >> is: node inside: value [
	"Tell whether the value holds the node, or is the node."

	| current number |
	current := node.
	number := builder numberOf: value.
	[ (builder numberOf: current) > number ] whileTrue: [ current := self holderOf: current ].
	^ current = value
]

{ #category : 'finding' }
HeapEphemeronShare >> keyOf: ephemeron [

	^ graph targetAt: (graph firstPointerOf: ephemeron) + 1
]

{ #category : 'building' }
HeapEphemeronShare >> shareAll: ephemerons [
	"Read all sizes before the first one changes."

	| shares |
	ephemerons do: [ :each | self addValuesOf: each ].
	self findAnchors.
	shares := OrderedCollection new.
	self collectSharesIn: shares.
	shares do: [ :share | share value ]
]

{ #category : 'initialization' }
HeapEphemeronShare >> tree: aDominatorTree graph: aGraph builder: aBuilder [

	tree := aDominatorTree.
	graph := aGraph.
	builder := aBuilder
]
