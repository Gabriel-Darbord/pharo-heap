Extension { #name : 'Object' }

{ #category : '*Heap-UI' }
Object >> inspectionHeapMemory: aBuilder [

	<inspectorPresentationOrder: 990 title: 'Memory'>
	^ aBuilder instantiate: HeapMemoryPresenter on: self
]

{ #category : '*Heap-UI' }
Object >> inspectionHeapMemoryContext: aContext [
	"Numbers and characters that are their own pointer take no memory."

	aContext active: (HeapMirror isImmediate: self) not
]
