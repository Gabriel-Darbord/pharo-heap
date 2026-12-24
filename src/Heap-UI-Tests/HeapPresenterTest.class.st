"
I test the views of a snapshot. Most of my tests open no window: they look at what the tables and the labels would show. Their work is done in the foreground.
"
Class {
	#name : 'HeapPresenterTest',
	#superclass : 'HeapTestCase',
	#instVars : [
		'heap',
		'objects',
		'presenter'
	],
	#category : 'Heap-UI-Tests',
	#package : 'Heap-UI-Tests'
}

{ #category : 'accessing' }
HeapPresenterTest class >> resources [

	^ { HeapSampleResource }
]

{ #category : 'running' }
HeapPresenterTest >> setUp [

	super setUp.
	heap := HeapSampleResource current heap.
	objects := HeapSampleResource current objects
]

{ #category : 'private' }
HeapPresenterTest >> show: aPresenter on: aModel [

	presenter := aPresenter.
	presenter
		workInForeground;
		model: aModel
]

{ #category : 'running' }
HeapPresenterTest >> tearDown [

	presenter ifNotNil: [ :any | any isBuilt ifTrue: [ any window close ] ].
	presenter := nil.
	super tearDown
]

{ #category : 'tests - browser' }
HeapPresenterTest >> testBrowserFindsInstances [

	self show: HeapBrowserPresenter new on: heap.
	presenter showInstancesOf: ' HeapSampleNode '.
	self assert: presenter tree tree roots first className equals: 'HeapSampleNode'.
	presenter showInstancesOf: ''.
	self assert: presenter tree tree roots size equals: 101
]

{ #category : 'tests - browser' }
HeapPresenterTest >> testBrowserIsEmptyAtFirst [

	self show: HeapBrowserPresenter new on: nil.
	self assertEmpty: presenter tree tree roots.
	self assert: presenter tree message label equals: 'Take a snapshot of this image, or open a file.'
]

{ #category : 'tests - browser' }
HeapPresenterTest >> testBrowserShowsProblem [

	| file |
	file := FileSystem memory / 'broken.heap'.
	file writeStreamDo: [ :stream | stream << 'This is no snapshot at all, and it is long enough to have a header.' ].
	self show: HeapBrowserPresenter new on: nil.
	presenter readFile: file.
	self assert: presenter model isNil.
	self denyEmpty: presenter tree message label
]

{ #category : 'tests - browser' }
HeapPresenterTest >> testBrowserShowsSelectedObject [

	self show: HeapBrowserPresenter new on: heap.
	presenter tree tree selectPath: #( 1 ).
	self assert: presenter details model equals: presenter tree tree roots first
]

{ #category : 'tests - browser' }
HeapPresenterTest >> testBrowserWritesAndReadsFile [

	| file |
	file := FileSystem memory / 'image.heap'.
	self show: HeapBrowserPresenter new on: heap.
	presenter writeFile: file.
	self assert: presenter tree message label equals: 'image.heap is written.'.
	presenter readFile: file.
	self assert: presenter model size equals: heap size
]

{ #category : 'tests - object' }
HeapPresenterTest >> testFollowTheWay [

	| chain first |
	chain := heap objectFor: (objects at: #chain).
	self show: HeapObjectPresenter new on: chain.
	self deny: presenter backButton isEnabled.
	first := presenter steps items first object.
	presenter steps doActivateAtIndex: 1.
	self assert: presenter model equals: first.
	presenter backButton performAction.
	self assert: presenter model equals: chain.
	self deny: presenter backButton isEnabled
]

{ #category : 'tests - inspector' }
HeapPresenterTest >> testInspectorShowsReason [

	presenter := HeapMemoryPresenter on: (objects at: #chain).
	presenter workInForeground.
	presenter open.
	presenter takeSnapshot.
	self assert: presenter details steps items last object object identicalTo: (objects at: #chain).
	self assert: presenter takeButton isEnabled
]

{ #category : 'tests - tree' }
HeapPresenterTest >> testInstancesOfClass [

	self show: HeapTreePresenter new on: heap.
	presenter showInstancesOf: 'HeapSampleNode'.
	self assertCollection: presenter tree roots hasSameElements: (heap instancesOf: HeapSampleNode).
	presenter showInstancesOf: 'NoSuchClass'.
	self assertEmpty: presenter tree roots.
	self assert: presenter message label equals: '0 objects of the class NoSuchClass'
]

{ #category : 'tests - object' }
HeapPresenterTest >> testObjectShowsItsWay [

	| chain steps |
	chain := heap objectFor: (objects at: #chain).
	self show: HeapObjectPresenter new on: chain.
	steps := presenter steps items.
	self assert: steps last object equals: chain.
	self assert: (steps count: [ :step | step isCut ]) equals: 1.
	self assert: presenter held tree roots equals: { chain }.
	self assert: presenter inspectButton isEnabled
]

{ #category : 'tests - object' }
HeapPresenterTest >> testObjectWithoutWay [

	| garbage |
	heap nodesDo: [ :node :class | (heap dominators reaches: node) ifFalse: [ garbage := heap objectAt: node ] ].
	self show: HeapObjectPresenter new on: garbage.
	self assertEmpty: presenter steps items.
	self assert: presenter wayLabel label equals: 'Only weak pointers lead to this object, or none. It is garbage.'
]

{ #category : 'tests - inspector' }
HeapPresenterTest >> testPaneOnlyForObjectsInMemory [

	| context |
	context := StInspectionContext new.
	3 inspectionHeapMemoryContext: context.
	self deny: context isActive.
	Object new inspectionHeapMemoryContext: context.
	self assert: context isActive
]

{ #category : 'tests - inspector' }
HeapPresenterTest >> testPanes [
	"Each pane can be made. The inspector shows an error in place of one that cannot."

	| builder path |
	builder := SpPresenterBuilder newApplication: StPharoApplication current.
	path := heap whyAlive: (objects at: #chain).
	self assert: (heap inspectionHolders: builder) model identicalTo: heap.
	self assert: ((heap objectFor: (objects at: #chain)) inspectionWays: builder) model className equals: 'HeapSampleNode'.
	self assert: (path inspectionSteps: builder) items size equals: path steps size.
	self assertEmpty: ((heap growthSince: heap) inspectionHolders: builder) items.
	self assertEmpty: ((heap growthSince: heap) inspectionClasses: builder) items.
	self assert: ((objects at: #chain) inspectionHeapMemory: builder) model identicalTo: (objects at: #chain)
]

{ #category : 'tests - tree' }
HeapPresenterTest >> testRowsOfSmallObject [

	| chain |
	chain := heap objectFor: (objects at: #chain).
	self assert: chain rows equals: chain heldObjects
]

{ #category : 'tests - object' }
HeapPresenterTest >> testSeveralWays [

	| shared |
	shared := heap objectFor: (objects at: #left) first.
	self show: HeapObjectPresenter new on: shared.
	self assert: presenter wayLabel label equals: 'Way 1 of 2'.
	self deny: presenter previousButton isEnabled.
	presenter nextButton performAction.
	self assert: presenter wayLabel label equals: 'Way 2 of 2'.
	self deny: presenter nextButton isEnabled.
	presenter previousButton performAction.
	self assert: presenter wayLabel label equals: 'Way 1 of 2'
]

{ #category : 'tests - tree' }
HeapPresenterTest >> testShares [

	self show: HeapTreePresenter new on: heap.
	self assert: (presenter shareOf: heap root) equals: '100.0'
]

{ #category : 'tests - tree' }
HeapPresenterTest >> testSmallerObjectsHaveOneRow [
	"The rows show all that the object holds, and nothing twice."

	| rows rest |
	rows := heap root rows.
	rest := rows last.
	self deny: rest isObject.
	self assertEmpty: rest rows.
	self assert: rest count + 100 equals: heap root numberOfHeldObjects.
	self assert: (rows sumNumbers: [ :row | row retainedSize ]) equals: heap retainedSize
]

{ #category : 'tests - tree' }
HeapPresenterTest >> testTreeShowsHoldersLargestFirst [

	| roots sizes |
	self show: HeapTreePresenter new on: heap.
	roots := presenter tree roots.
	self assert: roots size equals: 101.
	sizes := roots allButLast collect: [ :row | row retainedSize ].
	self assert: sizes equals: (sizes sorted: [ :a :b | a >= b ]).
	self assert: roots first holder isRoot
]

{ #category : 'tests - inspector' }
HeapPresenterTest >> testWindowIsNoReason [
	"The window has the object, and nothing else has it."

	presenter := HeapMemoryPresenter on: Object new.
	presenter workInForeground.
	presenter open.
	presenter takeSnapshot.
	self assertEmpty: presenter details steps items.
	self assert: (presenter details wayLabel label beginsWith: 'Only this window keeps the object')
]
