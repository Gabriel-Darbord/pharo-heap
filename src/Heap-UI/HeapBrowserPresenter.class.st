"
I am the window that shows a whole snapshot. On the left is the tree of the holders, the largest first. On the right is the selected object: why it is alive, and what it holds.

	HeapBrowserPresenter new open.
	HeapBrowserPresenter openOn: (HeapSnapshot readFrom: 'old.image')

I take a snapshot when the button is pressed, and never by myself, because the image stops while it is read. My own window holds nothing in this snapshot. The field for a class shows its instances instead of the whole tree, and an empty field shows the tree again.
"
Class {
	#name : 'HeapBrowserPresenter',
	#superclass : 'HeapPresenter',
	#instVars : [
		'takeButton',
		'openButton',
		'saveButton',
		'classInput',
		'tree',
		'details'
	],
	#category : 'Heap-UI',
	#package : 'Heap-UI'
}

{ #category : 'world menu' }
HeapBrowserPresenter class >> menuCommandOn: aBuilder [

	<worldMenu>
	(aBuilder item: #HeapBrowser)
		parent: #Profiling;
		order: 30;
		label: 'Heap browser';
		help: 'Show what holds the memory of this image, or of a file.';
		iconName: #glamorousSpotter;
		action: [ self new open ]
]

{ #category : 'instance creation' }
HeapBrowserPresenter class >> openOn: aSnapshot [

	^ (self on: aSnapshot) open
]

{ #category : 'actions' }
HeapBrowserPresenter >> chooseFileToRead [

	| dialog |
	dialog := self application newOpenFile.
	dialog title: 'Read a snapshot or an image'.
	dialog openModal ifNotNil: [ :file | self readFile: file asFileReference ]
]

{ #category : 'actions' }
HeapBrowserPresenter >> chooseFileToWrite [

	| dialog |
	dialog := self application newOpenFile.
	dialog
		beSaveFile;
		title: 'Write the snapshot'.
	dialog openModal ifNotNil: [ :file | self writeFile: file asFileReference ]
]

{ #category : 'showing' }
HeapBrowserPresenter >> clear [

	model := nil.
	saveButton disable.
	details showNothing.
	tree clear
]

{ #category : 'initialization' }
HeapBrowserPresenter >> connectPresenters [

	tree whenObjectSelectedDo: [ :object | details object: object ].
	self showSnapshot
]

{ #category : 'layout' }
HeapBrowserPresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  spacing: 4;
		  borderWidth: 6;
		  add: self toolbarLayout expand: false;
		  add: (SpPanedLayout newLeftToRight
				   add: tree;
				   add: details;
				   yourself);
		  yourself
]

{ #category : 'accessing' }
HeapBrowserPresenter >> details [

	^ details
]

{ #category : 'initialization' }
HeapBrowserPresenter >> initializePresenters [

	takeButton := self newButton.
	takeButton
		label: 'Snapshot';
		icon: (self iconNamed: #smallUpdate);
		help: 'Read all objects of this image. The image stops while they are read.';
		action: [ self takeSnapshot ].
	openButton := self newButton.
	openButton
		label: 'Open...';
		icon: (self iconNamed: #smallOpen);
		help: 'Read a snapshot from a file, or an image that was saved';
		action: [ self chooseFileToRead ].
	saveButton := self newButton.
	saveButton
		label: 'Save...';
		icon: (self iconNamed: #smallSave);
		help: 'Write the snapshot to a file, without what the strings say';
		action: [ self chooseFileToWrite ].
	classInput := self newTextInput.
	classInput
		placeholder: 'Name of a class';
		help: 'Press return to see the instances of this class';
		whenSubmitDo: [ :text | self showInstancesOf: text ].
	tree := self instantiate: HeapTreePresenter.
	details := self instantiate: HeapObjectPresenter
]

{ #category : 'initialization' }
HeapBrowserPresenter >> initializeWindow: aWindowPresenter [
	"A closed window can stay in memory for a while. The snapshot is large, so I let it go."

	super initializeWindow: aWindowPresenter.
	aWindowPresenter
		title: 'Heap browser';
		initialExtent: 1100 @ 600;
		whenClosedDo: [ self clear ]
]

{ #category : 'accessing' }
HeapBrowserPresenter >> model: aSnapshot [

	model := aSnapshot.
	self showSnapshot
]

{ #category : 'actions' }
HeapBrowserPresenter >> readFile: aFileReference [

	self clear.
	tree showMessage: ('Reading {1}...' format: { aFileReference basename }).
	self compute: [ HeapSnapshot readFrom: aFileReference ] then: [ :snapshot | self model: snapshot ]
]

{ #category : 'initialization' }
HeapBrowserPresenter >> setModelBeforeInitialization: aSnapshot [

	model := aSnapshot
]

{ #category : 'showing' }
HeapBrowserPresenter >> showInstancesOf: aString [

	model ifNil: [ ^ self ].
	details showNothing.
	aString trimBoth ifEmpty: [ tree model: model ] ifNotEmpty: [ :name | tree showInstancesOf: name ]
]

{ #category : 'working' }
HeapBrowserPresenter >> showProblem: aString [

	takeButton enable.
	tree showMessage: aString
]

{ #category : 'showing' }
HeapBrowserPresenter >> showSnapshot [

	details showNothing.
	saveButton enabled: model isNotNil.
	model ifNil: [ tree showMessage: 'Take a snapshot of this image, or open a file.' ] ifNotNil: [ tree model: model ]
]

{ #category : 'actions' }
HeapBrowserPresenter >> takeSnapshot [

	| own |
	own := self objectsOfWindow.
	self clear.
	tree showMessage: 'Reading all objects...'.
	takeButton disable.
	self compute: [ HeapSnapshot takeWithoutPointersOf: own ] then: [ :snapshot |
			takeButton enable.
			self model: snapshot ]
]

{ #category : 'layout' }
HeapBrowserPresenter >> toolbarLayout [

	^ SpBoxLayout newLeftToRight
		  spacing: 4;
		  add: takeButton expand: false;
		  add: openButton expand: false;
		  add: saveButton expand: false;
		  add: classInput;
		  yourself
]

{ #category : 'accessing' }
HeapBrowserPresenter >> tree [

	^ tree
]

{ #category : 'working' }
HeapBrowserPresenter >> workInForeground [

	super workInForeground.
	tree workInForeground.
	details workInForeground
]

{ #category : 'actions' }
HeapBrowserPresenter >> writeFile: aFileReference [

	| snapshot |
	snapshot := model.
	tree showMessage: ('Writing {1}...' format: { aFileReference basename }).
	self
		compute: [ snapshot writeTo: aFileReference ]
		then: [ :ignored | tree showMessage: ('{1} is written.' format: { aFileReference basename }) ]
]
