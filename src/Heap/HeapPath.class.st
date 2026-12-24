"
I am a way from a root to an object, and I say why the object is alive. No pointer of mine is weak.

I print one line for each step, with the names a programmer knows. The inner array of a collection gets no line of its own:

	(HeapSnapshot take whyAlive: SystemAnnouncer uniqueInstance) printString

	Smalltalk globals -> a SystemDictionary
	at: #SystemAnnouncer -> the class SystemAnnouncer
	...

`pointers` answers every pointer, inner arrays included. `cut` is the pointer to cut to make this way go away, where I was found among several.
"
Class {
	#name : 'HeapPath',
	#superclass : 'Object',
	#instVars : [
		'snapshot',
		'positions',
		'cutPosition'
	],
	#category : 'Heap-Model',
	#package : 'Heap',
	#tag : 'Model'
}

{ #category : 'instance creation' }
HeapPath class >> snapshot: aSnapshot positions: anArray [

	^ self new
		  setSnapshot: aSnapshot positions: anArray;
		  yourself
]

{ #category : 'accessing' }
HeapPath >> cut [
	"Answer the pointer to cut to make this way go away, or nil when the way was found alone."

	^ cutPosition ifNotNil: [ HeapPointer snapshot: snapshot position: cutPosition ]
]

{ #category : 'accessing' }
HeapPath >> cutPosition: anInteger [

	cutPosition := anInteger
]

{ #category : 'testing' }
HeapPath >> goesThrough: anObject [
	"Tell whether this living object is on the way."

	^ self objects anySatisfy: [ :each | each object == anObject ]
]

{ #category : 'testing' }
HeapPath >> isTrueNow [
	"Tell whether each pointer is still there in the living objects."

	^ self pointers allSatisfy: [ :pointer | pointer isTrueNow ]
]

{ #category : 'accessing' }
HeapPath >> numberOfCutStep [
	"Answer which one of the steps has the pointer to cut, or 0 when the way was found alone."

	^ cutPosition
		  ifNil: [ 0 ]
		  ifNotNil: [ (HeapPathWriter on: self pointers) numberOfStepWithPointer: (positions indexOf: cutPosition) ]
]

{ #category : 'accessing' }
HeapPath >> object [
	"Answer the object that this way keeps alive."

	^ self pointers last target
]

{ #category : 'accessing' }
HeapPath >> objects [
	"Answer the objects on the way, from the one that is a root to the one that is kept."

	^ self pointers collect: [ :pointer | pointer target ]
]

{ #category : 'accessing' }
HeapPath >> pointers [
	"Answer all pointers of the way. The first one comes from the roots."

	^ positions collect: [ :position | HeapPointer snapshot: snapshot position: position ]
]

{ #category : 'accessing' }
HeapPath >> positions [
	"The places of the pointers in the graph of the snapshot."

	^ positions
]

{ #category : 'printing' }
HeapPath >> printOn: aStream [

	self steps
		do: [ :step |
				aStream
					nextPutAll: step key;
					nextPutAll: ' -> ';
					nextPutAll: step value description ]
		separatedBy: [ aStream cr ].
	cutPosition ifNil: [ ^ self ].
	aStream
		cr;
		nextPutAll: 'cut: ';
		print: self cut
]

{ #category : 'initialization' }
HeapPath >> setSnapshot: aSnapshot positions: anArray [

	snapshot := aSnapshot.
	positions := anArray
]

{ #category : 'accessing' }
HeapPath >> size [
	"Answer the number of pointers."

	^ positions size
]

{ #category : 'accessing' }
HeapPath >> steps [
	"Answer associations from a name to the object that it leads to. The inner objects of a collection have no step."

	^ (HeapPathWriter on: self pointers) steps
]
