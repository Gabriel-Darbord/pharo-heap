Extension { #name : 'HeapGrowth' }

{ #category : '*Heap-UI' }
HeapGrowth >> inspectionClasses: aBuilder [

	<inspectorPresentationOrder: 1 title: 'Classes'>
	^ aBuilder newTable
		  beResizable;
		  addColumn: (SpStringTableColumn title: 'Class' evaluated: [ :growth | growth className ]);
		  addColumn: (SpStringTableColumn title: 'More objects' evaluated: [ :growth | growth count asStringWithCommas ]);
		  addColumn: (SpStringTableColumn title: 'More bytes' evaluated: [ :growth | growth bytes asStringWithCommas ]);
		  items: self byClass;
		  yourself
]

{ #category : '*Heap-UI' }
HeapGrowth >> inspectionHolders: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Holders'>
	^ aBuilder newTable
		  beResizable;
		  addColumn: (SpStringTableColumn title: 'Holder' evaluated: [ :growth | growth holder description ]);
		  addColumn: (SpStringTableColumn title: 'New objects' evaluated: [ :growth | growth count asStringWithCommas ]);
		  addColumn: (SpStringTableColumn title: 'Class' evaluated: [ :growth | growth className ]);
		  addColumn: (SpStringTableColumn title: 'Bytes' evaluated: [ :growth | growth bytes asStringWithCommas ]);
		  items: self byHolder;
		  yourself
]
