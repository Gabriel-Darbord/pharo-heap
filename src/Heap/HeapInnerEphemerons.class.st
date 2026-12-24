"
I remove the pointers from a key to a value that holds the ephemeron itself.

Each `WeakKeyAssociation` of a `WeakKeyDictionary` has the dictionary in its variable `container`. So the dictionary is a value of all its ephemerons, and in the graph all keys would point to it. But an ephemeron keeps its values only while it is alive. This one is alive only while the dictionary is, so it is never the reason why the dictionary is there. With the pointer, the owner of a dictionary would not hold it.

	HeapInnerEphemerons new removeFrom: aGraph ephemerons: nodes

An ephemeron is inside a value when each node on the way up from it has one holder only, and the way comes to the value. This is so for a dictionary: it alone has its array, and the array alone has the associations. When something else points to one of these, I leave the pointer in the graph. So I do nothing for a `FinalizationRegistry`: the links of its list point to each other.

`holders` has the only holder of each node, see `HeapGraph>>#onlyHolders`.
"
Class {
	#name : 'HeapInnerEphemerons',
	#superclass : 'Object',
	#instVars : [
		'graph',
		'holders'
	],
	#category : 'Heap-Graph',
	#package : 'Heap',
	#tag : 'Graph'
}

{ #category : 'finding' }
HeapInnerEphemerons >> addValuesOf: ephemeron to: found [
	"The first slot has the key, or 0 when the key was left out of the graph. The values that the key keeps in the graph are weak here. A key can have the same value from another ephemeron, and that pointer must stay. So count them."

	| key |
	key := graph targetAt: (graph firstPointerOf: ephemeron) + 1.
	key = 0 ifTrue: [ ^ self ].
	(graph firstPointerOf: ephemeron) + 2 to: (graph lastPointerOf: ephemeron) do: [ :position |
			| value |
			value := graph targetAt: position.
			((graph isWeakAt: position) and: [ value > 0 and: [ self is: ephemeron inside: value ] ]) ifTrue: [
				(found at: key ifAbsentPut: [ Bag new ]) add: value ] ]
]

{ #category : 'testing' }
HeapInnerEphemerons >> is: ephemeron inside: value [
	"The way up is short in each collection of Pharo. The limit ends a circle that nothing else points to."

	| node |
	node := ephemeron.
	10 timesRepeat: [
			node := holders at: node.
			node = value ifTrue: [ ^ true ].
			(node = 0 or: [ node >= graph root ]) ifTrue: [ ^ false ] ].
	^ false
]

{ #category : 'removing' }
HeapInnerEphemerons >> removeFrom: aGraph ephemerons: nodes [

	| found |
	nodes isEmpty ifTrue: [ ^ self ].
	graph := aGraph.
	holders := graph onlyHolders.
	found := Dictionary new.
	nodes do: [ :node | self addValuesOf: node to: found ].
	found keysAndValuesDo: [ :key :values | self removeFromKey: key values: values ]
]

{ #category : 'removing' }
HeapInnerEphemerons >> removeFromKey: key values: aBag [

	(graph firstPointerOf: key) to: (graph lastPointerOf: key) do: [ :position |
			| value |
			value := graph targetAt: position.
			((graph isEphemeronAt: position) and: [ aBag includes: value ]) ifTrue: [
					aBag remove: value.
					graph removePointerAt: position ] ]
]
