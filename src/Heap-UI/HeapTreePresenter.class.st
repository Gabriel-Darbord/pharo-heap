"
I show a snapshot as a tree. Below each object are the objects that only it keeps alive, the largest first. What an object holds is its own size and all that is below it.

	HeapTreePresenter new
		model: HeapSnapshot take;
		open

I compute the rows below an object when it is opened, and I show a hundred of them at most, so a large image has no large tree.
"
Class {
	#name : 'HeapTreePresenter',
	#superclass : 'HeapPresenter',
	#instVars : [
		'tree',
		'total',
		'message'
	],
	#category : 'Heap-UI',
	#package : 'Heap-UI'
}

{ #category : 'showing' }
HeapTreePresenter >> clear [

	model := nil.
	tree roots: #(  ).
	self showMessage: ''
]

{ #category : 'initialization' }
HeapTreePresenter >> connectPresenters [

	model ifNotNil: [ self showSnapshot ]
]

{ #category : 'layout' }
HeapTreePresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  spacing: 4;
		  add: tree;
		  add: message expand: false;
		  yourself
]

{ #category : 'initialization' }
HeapTreePresenter >> initializePresenters [

	total := 0.
	message := self newLabel.
	tree := self newTreeTable.
	tree
		beResizable;
		lazilyComputeChildren: true;
		addColumn: (self columnNamed: 'Object' evaluated: [ :row | row description ]);
		addColumn: (self columnNamed: 'Holds (bytes)' width: 110 evaluated: [ :row | row retainedSize asStringWithCommas ]);
		addColumn: (self columnNamed: '%' width: 50 evaluated: [ :row | self shareOf: row ]);
		addColumn: (self columnNamed: 'Own size' width: 90 evaluated: [ :row | row sizeText ]);
		children: [ :row | row rows ]
]

{ #category : 'accessing' }
HeapTreePresenter >> message [

	^ message
]

{ #category : 'accessing' }
HeapTreePresenter >> model: aSnapshot [

	model := aSnapshot.
	self showSnapshot
]

{ #category : 'initialization' }
HeapTreePresenter >> setModelBeforeInitialization: aSnapshot [

	model := aSnapshot
]

{ #category : 'private' }
HeapTreePresenter >> shareOf: aRow [
	"Answer how many hundredths of the memory this row holds."

	total = 0 ifTrue: [ ^ '' ].
	^ (aRow retainedSize * 100 / total) asFloat printShowingDecimalPlaces: 1
]

{ #category : 'showing' }
HeapTreePresenter >> showHeldBy: aHeapObject [
	"Show only this object and what is below it."

	model := aHeapObject snapshot.
	total := model retainedSize.
	self showRows: { aHeapObject }.
	tree expandPath: #( 1 ).
	self showMessage: ''
]

{ #category : 'showing' }
HeapTreePresenter >> showInstancesOf: className [
	"Show the objects of this class that hold most."

	| snapshot |
	snapshot := model ifNil: [ ^ self ].
	self compute: [ (snapshot instancesOf: className) sort: [ :a :b | a retainedSize >= b retainedSize ] ] then: [ :objects |
			self showRows: (objects first: (100 min: objects size)).
			self showMessage: ('{1} objects of the class {2}' format: {
						 objects size asStringWithCommas.
						 className }) ]
]

{ #category : 'showing' }
HeapTreePresenter >> showMessage: aString [

	message label: aString
]

{ #category : 'working' }
HeapTreePresenter >> showProblem: aString [

	self showMessage: aString
]

{ #category : 'showing' }
HeapTreePresenter >> showRows: aCollection [

	tree roots: aCollection
]

{ #category : 'showing' }
HeapTreePresenter >> showSnapshot [
	"Finding the holders is the slow part."

	| snapshot |
	snapshot := model.
	tree roots: #(  ).
	self showMessage: 'Finding who holds what...'.
	self compute: [ snapshot root rows ] then: [ :rows |
			snapshot == model ifTrue: [
					total := snapshot retainedSize.
					self showRows: rows.
					self showMessage: ('{1} objects, {2} bytes' format: {
								 snapshot size asStringWithCommas.
								 total asStringWithCommas }) ] ]
]

{ #category : 'accessing' }
HeapTreePresenter >> tree [

	^ tree
]

{ #category : 'events' }
HeapTreePresenter >> whenObjectSelectedDo: aBlock [
	"The block gets the selected object. The row of the smaller objects is none."

	tree whenSelectionChangedDo: [ :selection |
		selection selectedItem ifNotNil: [ :row | row isObject ifTrue: [ aBlock value: row ] ] ]
]
