"
I am an object with two variables, for small graphs in tests. `Kept` is a class variable to leak into.
"
Class {
	#name : 'HeapSampleNode',
	#superclass : 'Object',
	#instVars : [
		'first',
		'second'
	],
	#classVars : [
		'Kept'
	],
	#category : 'Heap-Tests-Samples',
	#package : 'Heap-Tests',
	#tag : 'Samples'
}

{ #category : 'accessing' }
HeapSampleNode class >> first: anObject second: anotherObject [

	^ self new
		  first: anObject;
		  second: anotherObject;
		  yourself
]

{ #category : 'accessing' }
HeapSampleNode class >> kept [

	^ Kept
]

{ #category : 'accessing' }
HeapSampleNode class >> kept: anObject [

	Kept := anObject
]

{ #category : 'accessing' }
HeapSampleNode >> first [

	^ first
]

{ #category : 'accessing' }
HeapSampleNode >> first: anObject [

	first := anObject
]

{ #category : 'accessing' }
HeapSampleNode >> second [

	^ second
]

{ #category : 'accessing' }
HeapSampleNode >> second: anObject [

	second := anObject
]
