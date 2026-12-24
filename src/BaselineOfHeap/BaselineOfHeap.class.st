"
I load Heap, which shows what an image holds in memory and why.

- `Core` is the snapshot, everything that can be asked from it, and the assertions for tests.
- `UI` adds the browser and the panes of the inspector.
- `Tests` adds the tests.
- `Checks` adds the slow checks, which compare the results with other programs and with the garbage collector.

The default group is `Core` and `UI`.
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
				package: 'Heap-Tests' with: [ spec requires: #( 'Heap-SUnit' ) ];
				package: 'Heap-Checks' with: [ spec requires: #( 'Heap-Tests' ) ].
			spec
				group: 'default' with: #( 'Core' );
				group: 'Core' with: #( 'Heap' 'Heap-SUnit' );
				group: 'Tests' with: #( 'Core' 'Heap-Tests' );
				group: 'Checks' with: #( 'Tests' 'Heap-Checks' ) ]
]
