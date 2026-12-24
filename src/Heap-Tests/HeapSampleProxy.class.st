"
I write down every message that I receive, to show that a snapshot sends me none.
"
Class {
	#name : 'HeapSampleProxy',
	#superclass : 'ProtoObject',
	#instVars : [
		'target'
	],
	#classInstVars : [
		'received'
	],
	#category : 'Heap-Tests-Samples',
	#package : 'Heap-Tests',
	#tag : 'Samples'
}

{ #category : 'instance creation' }
HeapSampleProxy class >> on: anObject [

	| proxy |
	proxy := self basicNew.
	self slotOf: proxy at: 1 put: anObject.
	^ proxy
]

{ #category : 'accessing' }
HeapSampleProxy class >> received [

	^ received ifNil: [ received := OrderedCollection new ]
]

{ #category : 'private' }
HeapSampleProxy class >> slotOf: anObject at: index put: value [
	"Write the variable without a message to the object."

	MirrorPrimitives fixedFieldOf: anObject at: index put: value
]

{ #category : 'comparing' }
HeapSampleProxy >> = anObject [

	HeapSampleProxy received add: #=.
	^ true
]

{ #category : 'comparing' }
HeapSampleProxy >> class [

	HeapSampleProxy received add: #class.
	^ Object
]

{ #category : 'reflective operations' }
HeapSampleProxy >> doesNotUnderstand: aMessage [

	HeapSampleProxy received add: aMessage selector.
	^ aMessage sendTo: target
]

{ #category : 'comparing' }
HeapSampleProxy >> identityHash [

	HeapSampleProxy received add: #identityHash.
	^ 1
]
