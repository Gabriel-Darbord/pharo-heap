"
I am the pane ""Memory"" that the inspector shows for any object. When its button is pressed, I take a snapshot and show why the object is alive and what it holds.

The inspector keeps the object that it shows, and that is never the answer that is looked for. So the snapshot is taken as if this window held nothing. When nothing else keeps the object, I say so.

I send no message to the object.
"
Class {
	#name : 'HeapMemoryPresenter',
	#superclass : 'HeapPresenter',
	#instVars : [
		'takeButton',
		'message',
		'details'
	],
	#category : 'Heap-UI',
	#package : 'Heap-UI'
}

{ #category : 'layout' }
HeapMemoryPresenter >> defaultLayout [

	^ SpBoxLayout newTopToBottom
		  spacing: 4;
		  add: (SpBoxLayout newLeftToRight
				   spacing: 4;
				   vAlignCenter;
				   add: takeButton expand: false;
				   add: message;
				   yourself)
		  expand: false;
		  add: details;
		  yourself
]

{ #category : 'accessing' }
HeapMemoryPresenter >> details [

	^ details
]

{ #category : 'initialization' }
HeapMemoryPresenter >> initializePresenters [

	takeButton := self newButton.
	takeButton
		label: 'Why is it alive?';
		icon: (self iconNamed: #smallUpdate);
		help: 'Take a snapshot of the image, and look for what keeps this object';
		action: [ self takeSnapshot ].
	message := self newLabel.
	message label: 'The image stops while its objects are read, for about a second.'.
	details := self instantiate: HeapObjectPresenter.
	details nothingText: 'Only this window keeps the object, or weak pointers do. It goes away when the window is closed.'
]

{ #category : 'accessing' }
HeapMemoryPresenter >> message [

	^ message
]

{ #category : 'working' }
HeapMemoryPresenter >> showProblem: aString [

	takeButton enable.
	message label: aString
]

{ #category : 'accessing' }
HeapMemoryPresenter >> takeButton [

	^ takeButton
]

{ #category : 'actions' }
HeapMemoryPresenter >> takeSnapshot [

	| own |
	own := self objectsOfWindow.
	details showNothing.
	takeButton disable.
	message label: 'Reading all objects...'.
	self compute: [ (HeapSnapshot takeWithoutPointersOf: own) objectFor: model ] then: [ :object |
			takeButton enable.
			message label: 'As it was at ' , Time now print24.
			object ifNotNil: [ details object: object ] ]
]

{ #category : 'working' }
HeapMemoryPresenter >> workInForeground [

	super workInForeground.
	details workInForeground
]
