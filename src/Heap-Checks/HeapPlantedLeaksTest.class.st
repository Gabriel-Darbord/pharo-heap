"
I plant a hundred leaks of the kinds of `HeapPlantedLeak`, behind up to six other objects, and look for them in one snapshot.
"
Class {
	#name : 'HeapPlantedLeaksTest',
	#superclass : 'HeapTestCase',
	#instVars : [
		'leaks'
	],
	#category : 'Heap-Checks',
	#package : 'Heap-Checks'
}

{ #category : 'running' }
HeapPlantedLeaksTest >> setUp [

	super setUp.
	leaks := (1 to: 100) collect: [ :number | HeapPlantedLeak kind: (HeapPlantedLeak kinds atWrap: number) depth: number \\ 7 ].
	leaks do: [ :leak | leak plant ]
]

{ #category : 'running' }
HeapPlantedLeaksTest >> tearDown [

	leaks do: [ :leak | leak undo ].
	super tearDown
]

{ #category : 'tests' }
HeapPlantedLeaksTest >> testLeaksAreFound [
	"The planted holder is on a way, each way is true in the living objects, and the object goes away where the ways are cut."

	| heap scissors |
	heap := HeapSnapshot take.
	scissors := HeapScissors new.
	leaks do: [ :leak |
			| ways |
			ways := heap allWaysTo: leak leaked.
			self assert: (ways anySatisfy: [ :way | way goesThrough: leak holder ]).
			ways do: [ :way | self assert: way isTrueNow ].
			ways do: [ :way | scissors cut: way cut ].
			Smalltalk garbageCollect.
			self assert: leak leaked isNil ]
]
