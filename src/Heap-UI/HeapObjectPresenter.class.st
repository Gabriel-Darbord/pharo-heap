"
I show one object of a snapshot: why it is alive, and what it holds.

The first page is a way from a root, one line for each step. When there are several ways, the buttons show the others. The line with ""cut here"" is the pointer to cut to make the way go away. A double click on a line goes to the object of this line, and the button Back returns.

	HeapObjectPresenter new
		object: (heap instancesOf: SystemWindow) first;
		open

The second page is the tree of the objects that this one holds. The button Inspect opens the object itself, when it is still alive in this image.
"
Class {
	#name : 'HeapObjectPresenter',
	#superclass : 'HeapPresenter',
	#instVars : [
		'title',
		'backButton',
		'inspectButton',
		'previousButton',
		'nextButton',
		'wayLabel',
		'steps',
		'held',
		'ways',
		'wayNumber',
		'history',
		'nothingText'
	],
	#category : 'Heap-UI',
	#package : 'Heap-UI'
}

{ #category : 'accessing' }
HeapObjectPresenter >> backButton [

	^ backButton
]

{ #category : 'initialization' }
HeapObjectPresenter >> connectPresenters [

	model ifNil: [ self showNothing ] ifNotNil: [ self showObject ]
]

{ #category : 'layout' }
HeapObjectPresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  spacing: 4;
		  add: self titleLayout expand: false;
		  add: self newPages;
		  yourself
]

{ #category : 'actions' }
HeapObjectPresenter >> goBack [

	history ifEmpty: [ ^ self ].
	model := history removeLast.
	self showObject
]

{ #category : 'actions' }
HeapObjectPresenter >> goTo: aHeapObject [

	history add: model.
	model := aHeapObject.
	self showObject
]

{ #category : 'accessing' }
HeapObjectPresenter >> held [

	^ held
]

{ #category : 'initialization' }
HeapObjectPresenter >> initialize [

	history := OrderedCollection new.
	ways := #(  ).
	wayNumber := 0.
	nothingText := 'Only weak pointers lead to this object, or none. It is garbage.'.
	super initialize
]

{ #category : 'initialization' }
HeapObjectPresenter >> initializePresenters [

	title := self newLabel.
	backButton := self newButton.
	backButton
		label: 'Back';
		icon: (self iconNamed: #smallBack);
		help: 'Show the object before this one';
		action: [ self goBack ].
	inspectButton := self newButton.
	inspectButton
		label: 'Inspect';
		icon: (self iconNamed: #smallInspectIt);
		help: 'Inspect the object itself, when it is still alive in this image';
		action: [ self inspectObject ].
	wayLabel := self newLabel.
	previousButton := self newButton.
	previousButton
		label: 'Previous way';
		action: [ self showWayNumber: wayNumber - 1 ].
	nextButton := self newButton.
	nextButton
		label: 'Next way';
		action: [ self showWayNumber: wayNumber + 1 ].
	self initializeSteps.
	held := self instantiate: HeapTreePresenter
]

{ #category : 'initialization' }
HeapObjectPresenter >> initializeSteps [

	steps := self newTable.
	steps
		beResizable;
		addColumn: (self columnNamed: 'From the root by' width: 200 evaluated: [ :step | step name ]);
		addColumn: (self columnNamed: 'To the object' evaluated: [ :step | step object description ]);
		addColumn: (self columnNamed: 'Holds (bytes)' width: 110 evaluated: [ :step | step object retainedSize asStringWithCommas ]);
		addColumn: (self columnNamed: '' width: 70 evaluated: [ :step | step cutText ]);
		whenActivatedDo: [ :selection | selection selectedItem ifNotNil: [ :step | self goTo: step object ] ]
]

{ #category : 'accessing' }
HeapObjectPresenter >> inspectButton [

	^ inspectButton
]

{ #category : 'actions' }
HeapObjectPresenter >> inspectObject [
	"The object may answer `inspect` in its own way, so the tool is asked."

	self livingObject ifNotNil: [ :holder | (Smalltalk tools toolNamed: #inspector) inspect: holder first ]
]

{ #category : 'accessing' }
HeapObjectPresenter >> livingObject [
	"Answer an array with the object, because the object itself may answer any message in its own way. Answer nil when there is none."

	| object |
	model ifNil: [ ^ nil ].
	object := model object.
	^ object == nil
		  ifTrue: [ nil ]
		  ifFalse: [ { object } ]
]

{ #category : 'accessing' }
HeapObjectPresenter >> model: aHeapObject [

	self object: aHeapObject
]

{ #category : 'layout' }
HeapObjectPresenter >> newPages [

	^ self newNotebook
		  addPage: (SpNotebookPage title: 'Why it is alive' provider: [
						   self newPresenter
							   layout: self waysLayout;
							   yourself ]);
		  addPage: (SpNotebookPage title: 'What it holds' provider: [ held ]);
		  yourself
]

{ #category : 'accessing' }
HeapObjectPresenter >> nextButton [

	^ nextButton
]

{ #category : 'accessing' }
HeapObjectPresenter >> nothingText: aString [
	"What to say when no way leads to the object."

	nothingText := aString
]

{ #category : 'accessing' }
HeapObjectPresenter >> object: aHeapObject [
	"Show this object, and forget those that were shown before."

	history removeAll.
	model := aHeapObject.
	self showObject
]

{ #category : 'accessing' }
HeapObjectPresenter >> previousButton [

	^ previousButton
]

{ #category : 'initialization' }
HeapObjectPresenter >> setModelBeforeInitialization: aHeapObject [

	model := aHeapObject
]

{ #category : 'showing' }
HeapObjectPresenter >> showNothing [

	model := nil.
	history removeAll.
	title label: 'Select an object to see why it is alive.'.
	self showWays: #(  ).
	wayLabel label: ''.
	held clear.
	self updateButtons
]

{ #category : 'showing' }
HeapObjectPresenter >> showObject [

	| object |
	object := model.
	title label: object printString.
	self showWays: #(  ).
	wayLabel label: 'Looking for the ways...'.
	self updateButtons.
	held showHeldBy: object.
	self compute: [ object allWays ] then: [ :found | object == model ifTrue: [ self showWays: found ] ]
]

{ #category : 'working' }
HeapObjectPresenter >> showProblem: aString [

	wayLabel label: aString
]

{ #category : 'showing' }
HeapObjectPresenter >> showWayNumber: anInteger [

	wayNumber := anInteger.
	previousButton enabled: wayNumber > 1.
	nextButton enabled: wayNumber < ways size.
	wayNumber = 0 ifTrue: [
			wayLabel label: nothingText.
			^ steps items: #(  ) ].
	wayLabel label: ('Way {1} of {2}' format: {
				 wayNumber.
				 ways size }).
	steps items: (HeapStep allOf: (ways at: wayNumber))
]

{ #category : 'showing' }
HeapObjectPresenter >> showWays: aCollection [

	ways := aCollection.
	self showWayNumber: (1 min: ways size)
]

{ #category : 'accessing' }
HeapObjectPresenter >> steps [

	^ steps
]

{ #category : 'layout' }
HeapObjectPresenter >> titleLayout [

	^ SpBoxLayout newLeftToRight
		  spacing: 4;
		  vAlignCenter;
		  add: backButton expand: false;
		  add: title;
		  add: inspectButton expand: false;
		  yourself
]

{ #category : 'showing' }
HeapObjectPresenter >> updateButtons [

	backButton enabled: history isNotEmpty.
	inspectButton enabled: self livingObject isNotNil
]

{ #category : 'accessing' }
HeapObjectPresenter >> wayLabel [

	^ wayLabel
]

{ #category : 'layout' }
HeapObjectPresenter >> waysLayout [

	^ SpBoxLayout newTopToBottom
		  spacing: 4;
		  add: steps;
		  add: (SpBoxLayout newLeftToRight
				   spacing: 4;
				   vAlignCenter;
				   add: wayLabel;
				   add: previousButton expand: false;
				   add: nextButton expand: false;
				   yourself)
		  expand: false;
		  yourself
]

{ #category : 'working' }
HeapObjectPresenter >> workInForeground [

	super workInForeground.
	held workInForeground
]
