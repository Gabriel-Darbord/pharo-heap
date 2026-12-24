Extension { #name : 'HeapSnapshot' }

{ #category : '*Heap-UI' }
HeapSnapshot >> inspectionHolders: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Holders'>
	^ aBuilder instantiate: HeapTreePresenter on: self
]
