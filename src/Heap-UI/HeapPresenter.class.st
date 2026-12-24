"
I am the superclass of the views of a snapshot. Each of us can be a pane of the inspector.

A snapshot of a large image takes seconds, and so do its holders and a way in it. So my subclasses give this work to `compute:then:`, which does it in a process with a low priority. The rest of the image stays usable, except while the snapshot itself is read.

A test sends me `workInForeground`, and has the result when the message returns.

	view := HeapObjectPresenter new.
	view workInForeground.
	view object: heap root heldObjects first
"
Class {
	#name : 'HeapPresenter',
	#superclass : 'StInspectionPresenter',
	#instVars : [
		'worksInBackground'
	],
	#category : 'Heap-UI',
	#package : 'Heap-UI'
}

{ #category : 'testing' }
HeapPresenter class >> isAbstract [

	^ self == HeapPresenter
]

{ #category : 'working' }
HeapPresenter >> addObjectsOf: aPresenter to: aCollection [

	aCollection add: aPresenter.
	aPresenter adapter ifNotNil: [ :adapter |
			aCollection add: adapter.
			adapter widget ifNotNil: [ :widget | aCollection addAll: widget allMorphs ] ]
]

{ #category : 'initialization' }
HeapPresenter >> columnNamed: aString evaluated: aBlock [
	"The rows have an order that means something, and numbers are shown as text, so a click on the title sorts nothing."

	^ SpStringTableColumn new
		  title: aString;
		  evaluated: aBlock;
		  beNotSortable;
		  yourself
]

{ #category : 'initialization' }
HeapPresenter >> columnNamed: aString width: anInteger evaluated: aBlock [

	^ (self columnNamed: aString evaluated: aBlock)
		  width: anInteger;
		  yourself
]

{ #category : 'working' }
HeapPresenter >> compute: aBlock then: anotherBlock [
	"Evaluate the first block away from the process of the UI, and then the second one in it, with the result of the first."

	worksInBackground ifFalse: [ ^ self evaluate: aBlock then: anotherBlock inUIDo: [ :block | block value ] ].
	[ self evaluate: aBlock then: anotherBlock inUIDo: [ :block | self defer: block ] ]
		forkAt: Processor userBackgroundPriority
		named: 'Heap view'
]

{ #category : 'private' }
HeapPresenter >> evaluate: aBlock then: anotherBlock inUIDo: showBlock [

	| result |
	result := [ aBlock value ]
		          on: Error
		          do: [ :error |
				          | text |
				          text := error messageText ifNil: [ error description ].
				          ^ showBlock value: [ self showProblem: text ] ].
	showBlock value: [ anotherBlock value: result ]
]

{ #category : 'initialization' }
HeapPresenter >> initialize [

	worksInBackground := true.
	super initialize
]

{ #category : 'working' }
HeapPresenter >> objectsOfWindow [
	"Answer the presenters and the morphs of the window that I am in. A snapshot is taken as if they held nothing, so that the window that shows an object is never the reason why it is alive."

	| top objects |
	top := self.
	[ top owner isNil ] whileFalse: [ top := top owner ].
	objects := OrderedCollection new.
	top allPresenters do: [ :presenter | self addObjectsOf: presenter to: objects ].
	self addObjectsOf: top to: objects.
	^ objects
]

{ #category : 'working' }
HeapPresenter >> showProblem: aString [
	"Tell the user that some work failed."

	self subclassResponsibility
]

{ #category : 'working' }
HeapPresenter >> workInForeground [
	"Do each work at once. For tests."

	worksInBackground := false
]
