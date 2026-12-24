Extension { #name : 'HeapPath' }

{ #category : '*Heap-UI' }
HeapPath >> inspectionSteps: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Way'>
	^ aBuilder newTable
		  beResizable;
		  addColumn: (SpStringTableColumn title: 'By' evaluated: [ :step | step name ]);
		  addColumn: (SpStringTableColumn title: 'To the object' evaluated: [ :step | step object description ]);
		  addColumn: (SpStringTableColumn title: '' evaluated: [ :step | step cutText ]);
		  items: (HeapStep allOf: self);
		  yourself
]
