"
I load Heap, which shows what an image holds in memory and why.

- `Core` is the snapshot, everything that can be asked from it, and the assertions for tests.
- `UI` adds the browser and the panes of the inspector.
- `Tests` adds the tests.
- `Checks` adds the slow checks, which compare the results with other programs and with the garbage collector.

The default group is `Core` and `UI`.

	Metacello new
		baseline: 'Heap';
		repository: 'github://Gabriel-Darbord/pharo-heap/src';
		load: 'Core'
"
Class {
	#name : 'BaselineOfHeap',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfHeap',
	#package : 'BaselineOfHeap'
}

{ #category : 'baselines' }
BaselineOfHeap >> baseline: spec [

	<baseline>
	spec for: #common do: [
			spec
				package: 'Heap';
				package: 'Heap-SUnit' with: [ spec requires: #( 'Heap' ) ];
				package: 'Heap-UI' with: [ spec requires: #( 'Heap' ) ];
				package: 'Heap-Tests' with: [ spec requires: #( 'Heap-SUnit' ) ];
				package: 'Heap-UI-Tests' with: [ spec requires: #( 'Heap-UI' 'Heap-Tests' ) ];
				package: 'Heap-Checks' with: [ spec requires: #( 'Heap-Tests' ) ].
			spec
				group: 'default' with: #( 'Core' 'UI' );
				group: 'Core' with: #( 'Heap' 'Heap-SUnit' );
				group: 'UI' with: #( 'Core' 'Heap-UI' );
				group: 'Tests' with: #( 'Core' 'UI' 'Heap-Tests' 'Heap-UI-Tests' );
				group: 'Checks' with: #( 'Tests' 'Heap-Checks' ) ]
]
