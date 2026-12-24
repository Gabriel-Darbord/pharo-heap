"
I take one snapshot for many tests, because it takes a second or more. `objects` is a dictionary with the objects that the tests look at. It is the only holder of them, except where the name says something else.
"
Class {
	#name : 'HeapSampleResource',
	#superclass : 'TestResource',
	#instVars : [
		'objects',
		'heap'
	],
	#category : 'Heap-Tests-Samples',
	#package : 'Heap-Tests',
	#tag : 'Samples'
}

{ #category : 'private' }
HeapSampleResource >> blockWith: outsideNode [

	^ [ outsideNode first ]
]

{ #category : 'accessing' }
HeapSampleResource >> heap [

	^ heap
]

{ #category : 'running' }
HeapSampleResource >> makeObjects [

	| shared inner hub |
	inner := HeapSampleNode new.
	shared := HeapSampleNode new.
	hub := HeapSampleNode first: HeapSampleNode new second: nil.
	objects
		at: #chain put: (HeapSampleNode first: (HeapSampleNode first: inner second: 'abc' copy) second: nil);
		at: #left put: (HeapSampleNode first: shared second: 3);
		at: #right put: (HeapSampleNode first: nil second: shared);
		at: #hubLeft put: (HeapSampleNode first: hub second: nil);
		at: #hubRight put: (HeapSampleNode first: nil second: hub);
		at: #ordered put: (OrderedCollection withAll: {
						 1.
						 2.
						 HeapSampleNode new });
		at: #large put: (Array new: 300);
		at: #weak put: (WeakArray with: inner with: 7);
		at: #key put: HeapSampleNode new;
		at: #proxy put: { (HeapSampleProxy on: HeapSampleNode new) };
		at: #block put: (self blockWith: HeapSampleNode new);
		at: #method put: HeapSampleNode >> #first;
		at: #secret put: self makeSecrets.
	objects
		at: #ephemeron put: (WeakKeyAssociation key: (objects at: #key) value: HeapSampleNode new);
		at: #ephemeronWithoutKey put: (WeakKeyAssociation key: nil value: HeapSampleNode new)
]

{ #category : 'running' }
HeapSampleResource >> makeSecrets [
	"Answer a string and a symbol that no source has."

	^ {
		  ('secret' , 1000000000 atRandom printString).
		  ('hidden' , 1000000000 atRandom printString) asSymbol }
]

{ #category : 'accessing' }
HeapSampleResource >> objects [

	^ objects
]

{ #category : 'running' }
HeapSampleResource >> setUp [
	"The objects are made in another method, so that no frame points to them."

	super setUp.
	HeapSampleProxy received removeAll.
	objects := Dictionary new.
	HeapSampleNode kept: objects.
	self makeObjects.
	heap := HeapSnapshot take
]

{ #category : 'running' }
HeapSampleResource >> tearDown [

	HeapSampleNode kept: nil.
	objects := heap := nil.
	super tearDown
]
