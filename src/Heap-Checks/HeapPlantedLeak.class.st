"
I keep an object alive in one of the ways in which programs do it by mistake. `kind` names the way, and `depth` is the number of other objects between the holder and the object.

	| leak |
	leak := HeapPlantedLeak kind: #announcement depth: 2.
	leak plant.
	leak leaked. ""the object""
	leak holder. ""the object that a programmer has to find""
	leak undo

I hold everything in weak arrays, so that I am no way to the object myself. `helper` is what `undo` needs.
"
Class {
	#name : 'HeapPlantedLeak',
	#superclass : 'Object',
	#instVars : [
		'leaked',
		'holder',
		'kind',
		'depth',
		'helper'
	],
	#classVars : [
		'Cache',
		'Kept'
	],
	#category : 'Heap-Checks',
	#package : 'Heap-Checks'
}

{ #category : 'instance creation' }
HeapPlantedLeak class >> kind: aSymbol depth: anInteger [

	^ self new
		  kind: aSymbol depth: anInteger;
		  yourself
]

{ #category : 'accessing' }
HeapPlantedLeak class >> kinds [

	^ #( #global #classVariable #block #process #announcement #finalizer #cache #cacheByClass #cacheByObject )
]

{ #category : 'leaks' }
HeapPlantedLeak >> announcement: anObject [
	"Somebody subscribes to a global announcer and forgets to unsubscribe."

	| announcer |
	announcer := SystemAnnouncer uniqueInstance.
	helper := WeakArray with: (announcer when: ClassAdded do: [ :event | anObject yourself ] for: anObject).
	^ announcer
]

{ #category : 'leaks' }
HeapPlantedLeak >> block: anObject [
	"A block that somebody keeps has the variables that it uses."

	| block |
	block := [ anObject yourself ].
	self keep: block.
	^ block
]

{ #category : 'leaks' }
HeapPlantedLeak >> cache: anObject [

	Cache ifNil: [ Cache := Dictionary new ].
	Cache at: self identityHash put: anObject.
	^ Cache
]

{ #category : 'leaks' }
HeapPlantedLeak >> cacheByClass: anObject [
	"The key is a class that stays, so the entry of a dictionary with weak keys stays too."

	| cache |
	cache := WeakKeyDictionary new.
	self keep: cache.
	cache at: Morph put: anObject.
	^ cache
]

{ #category : 'leaks' }
HeapPlantedLeak >> cacheByObject: anObject [
	"The key is an object that something else keeps."

	| cache key |
	cache := WeakKeyDictionary new.
	key := Object new.
	self
		keep: key;
		keep: cache.
	cache at: key put: anObject.
	^ cache
]

{ #category : 'leaks' }
HeapPlantedLeak >> classVariable: anObject [

	self keep: anObject.
	^ HeapPlantedLeak
]

{ #category : 'accessing' }
HeapPlantedLeak >> depth [

	^ depth
]

{ #category : 'leaks' }
HeapPlantedLeak >> finalizer: anObject [
	"What a finalizer needs lives as long as the object that it waits for."

	| key |
	key := Object new.
	self keep: key.
	FinalizationRegistry default add: key finalizer: anObject.
	^ key
]

{ #category : 'leaks' }
HeapPlantedLeak >> global: anObject [

	| globals |
	globals := Smalltalk globals.
	globals at: self globalName put: anObject.
	^ globals associationAt: self globalName
]

{ #category : 'private' }
HeapPlantedLeak >> globalName [

	^ ('HeapPlantedLeak' , self identityHash printString) asSymbol
]

{ #category : 'accessing' }
HeapPlantedLeak >> holder [

	^ holder first
]

{ #category : 'private' }
HeapPlantedLeak >> keep: anObject [

	Kept ifNil: [ Kept := OrderedCollection new ].
	Kept add: anObject
]

{ #category : 'accessing' }
HeapPlantedLeak >> kind [

	^ kind
]

{ #category : 'initialization' }
HeapPlantedLeak >> kind: aSymbol depth: anInteger [

	kind := aSymbol.
	depth := anInteger
]

{ #category : 'accessing' }
HeapPlantedLeak >> leaked [

	^ leaked first
]

{ #category : 'planting' }
HeapPlantedLeak >> plant [
	"Each method named after a kind answers the object that a programmer has to find."

	| object |
	object := Object new.
	leaked := WeakArray with: object.
	holder := WeakArray with: (self perform: kind asMutator with: (self wrap: object))
]

{ #category : 'leaks' }
HeapPlantedLeak >> process: anObject [
	"A process that waits for a semaphore which nobody signals."

	| semaphore process |
	semaphore := Semaphore new.
	self keep: semaphore.
	process := [
		           | mine |
		           mine := anObject.
		           semaphore wait.
		           mine yourself ] newProcess.
	process name: 'Planted leak'.
	process priority: Processor activePriority + 1.
	process resume.
	helper := WeakArray with: process.
	^ process
]

{ #category : 'planting' }
HeapPlantedLeak >> undo [

	Kept := nil.
	Cache := nil.
	kind = #global ifTrue: [ Smalltalk globals removeKey: self globalName ifAbsent: [ ] ].
	kind = #process ifTrue: [ helper first ifNotNil: [ :process | process terminate ] ].
	kind = #announcement ifTrue: [
		helper first ifNotNil: [ :subscription | SystemAnnouncer uniqueInstance removeSubscription: subscription ] ]
]

{ #category : 'planting' }
HeapPlantedLeak >> wrap: anObject [
	"Put the object behind others of different kinds."

	| wrapped |
	wrapped := anObject.
	1 to: depth do: [ :level |
			wrapped := level \\ 4 = 0
				           ifTrue: [ OrderedCollection with: 1 with: wrapped ]
				           ifFalse: [
						           level \\ 4 = 1
							           ifTrue: [
									           {
										           nil.
										           wrapped } ]
							           ifFalse: [
									           level \\ 4 = 2
										           ifTrue: [ Dictionary with: #wrapped -> wrapped ]
										           ifFalse: [ level -> wrapped ] ] ] ].
	^ wrapped
]
