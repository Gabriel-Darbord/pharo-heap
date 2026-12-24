Extension { #name : 'TestAsserter' }

{ #category : '*Heap-SUnit' }
TestAsserter >> assert: aBlock leavesNoInstanceOf: aClass [
	"Fail when instances of the class that the block made, or let others make, are still alive after the garbage is collected. Instances that were there before do not count.

	self assert: [ MyWindow new open; close ] leavesNoInstanceOf: MyWindow"

	| check |
	check := HeapReleaseCheck new.
	check context: thisContext sender.
	check watchInstancesOf: aClass madeBy: aBlock.
	self assert: check isReleased description: [ check failureText ]
]

{ #category : '*Heap-SUnit' }
TestAsserter >> assertReleased: aBlock [
	"Fail when the value of the block is still alive after the garbage is collected. The message shows what keeps it.

	self assertReleased: [ MyWindow new open; close; yourself ]"

	| check |
	check := HeapReleaseCheck new.
	check context: thisContext sender.
	check watchValueOf: aBlock.
	self assert: check isReleased description: [ check failureText ]
]
