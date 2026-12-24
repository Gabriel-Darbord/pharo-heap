"
I am the superclass of the tests that take snapshots. A snapshot takes a second or more, and more on a slow machine, so my tests have more time than others.
"
Class {
	#name : 'HeapTestCase',
	#superclass : 'TestCase',
	#category : 'Heap-Tests-Tests',
	#package : 'Heap-Tests',
	#tag : 'Tests'
}

{ #category : 'testing' }
HeapTestCase class >> isAbstract [

	^ self == HeapTestCase
]

{ #category : 'running' }
HeapTestCase >> defaultTimeLimit [

	^ 10 minutes
]
