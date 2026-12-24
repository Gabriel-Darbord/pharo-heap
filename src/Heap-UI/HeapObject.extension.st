Extension { #name : 'HeapObject' }

{ #category : '*Heap-UI' }
HeapObject >> inspectionWays: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Memory'>
	^ aBuilder instantiate: HeapObjectPresenter on: self
]

{ #category : '*Heap-UI' }
HeapObject >> isObject [
	"See HeapRest>>#isObject."

	^ self isRoot not
]

{ #category : '*Heap-UI' }
HeapObject >> rows [
	"Answer what a tree shows below this object: the hundred objects that hold most, and one row for the others."

	| shown |
	shown := self heldObjectsAtMost: 100.
	shown size = self numberOfHeldObjects ifTrue: [ ^ shown ].
	^ shown copyWith: (HeapRest
			   count: self numberOfHeldObjects - shown size
			   retainedSize: self retainedSize - self size - (shown sumNumbers: [ :each | each retainedSize ]))
]

{ #category : '*Heap-UI' }
HeapObject >> sizeText [

	^ self size asStringWithCommas
]
