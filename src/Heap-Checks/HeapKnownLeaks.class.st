"
I do again what two issues of Pharo describe, and write what stays in memory and why. I only look: I repair nothing.

- https://github.com/pharo-project/pharo/issues/11779: a breakpoint stays when it was set and removed while a browser showed its method.
- https://github.com/pharo-project/pharo/issues/19872: editors and completion engines stay after the text editor was used. The issue does not say what was done before. So I look at two cases: browsers that are closed, and one browser that stays open while methods are visited.

	HeapKnownLeaks new runOn: Stdio stdout

I make a class of my own for this, and remove it at the end. `docs/real-leaks.md` tells what I found in each version of Pharo.
"
Class {
	#name : 'HeapKnownLeaks',
	#superclass : 'Object',
	#instVars : [
		'stream'
	],
	#category : 'Heap-Checks',
	#package : 'Heap-Checks'
}

{ #category : 'breakpoint' }
HeapKnownLeaks >> checkBreakpoint [

	self useBreakpoint.
	self waitForUI.
	self reportInstancesOf: 'BreakDebugPoint' title: 'A breakpoint was set and removed, and the browser was closed'
]

{ #category : 'open browser' }
HeapKnownLeaks >> checkOpenBrowser [

	| browser before |
	browser := self openBrowser.
	self waitForUI.
	before := HeapSnapshot take.
	5 timesRepeat: [
			#( #question #answer ) do: [ :selector |
					browser selectMethod: self exampleClass >> selector.
					self waitForUI ] ].
	self reportGrowthSince: before title: 'Ten methods were visited in one browser, and it is still open'.
	self reportInstancesOf: 'ClyMethodCodeEditorToolMorph' title: 'What stays'.
	browser close
]

{ #category : 'text editor' }
HeapKnownLeaks >> checkTextEditor [

	| before |
	self useTextEditor.
	self waitForUI.
	before := HeapSnapshot take.
	5 timesRepeat: [ self useTextEditor ].
	self waitForUI.
	self reportGrowthSince: before title: 'The text editor was used 5 times more, and each browser was closed'.
	#( 'CoCompletionEngine' 'ClyTextEditor' ) do: [ :name | self reportInstancesOf: name title: 'What stays' ]
]

{ #category : 'text editor' }
HeapKnownLeaks >> eventFor: aCharacter [

	^ KeyboardEvent new
		  setType: #keystroke
		  buttons: 0
		  position: 0 @ 0
		  keyValue: aCharacter asInteger
		  charCode: aCharacter asInteger
		  hand: self currentHand
		  stamp: Time millisecondClockValue
]

{ #category : 'private' }
HeapKnownLeaks >> exampleClass [

	^ self class environment at: #HeapExampleClass
]

{ #category : 'private' }
HeapKnownLeaks >> makeClass [

	| class |
	class := (Object << #HeapExampleClass)
		         package: 'HeapExample';
		         install.
	class compile: 'answer ^ 42'.
	class compile: 'question ^ ''6 * 9'''
]

{ #category : 'private' }
HeapKnownLeaks >> openBrowser [

	^ ClyFullBrowserMorph openOnMethod: self exampleClass >> #answer
]

{ #category : 'reporting' }
HeapKnownLeaks >> reportGrowthSince: aSnapshot title: aString [
	"The stream can be `Stdio stdout`, which does not understand all that a printOn: sends. So give it strings."

	| classes |
	classes := (HeapSnapshot take growthSince: aSnapshot) byClass.
	(stream << aString)
		<< '. What grew:';
		lf.
	(classes first: (classes size min: 20)) do: [ :each |
			stream
				<< each printString;
				lf ].
	stream lf
]

{ #category : 'reporting' }
HeapKnownLeaks >> reportInstancesOf: className title: aString [
	"Write the ways to one of them only: they are much alike."

	| found |
	found := HeapSnapshot take instancesOf: className.
	(stream << aString << ': ' << found size printString << ' ')
		<< className;
		lf.
	found ifEmpty: [ ^ self ].
	(found at: found size + 1 // 2) allWays do: [ :way |
			stream
				<< (way printString withLineEndings: String lf);
				lf;
				lf ]
]

{ #category : 'running' }
HeapKnownLeaks >> runOn: aStream [

	stream := aStream.
	self makeClass.
	[
		self checkBreakpoint.
		self checkTextEditor.
		self checkOpenBrowser ] ensure: [ self exampleClass removeFromSystem ]
]

{ #category : 'breakpoint' }
HeapKnownLeaks >> useBreakpoint [

	| browser breakpoint |
	browser := self openBrowser.
	self waitForUI.
	breakpoint := DebugPointManager installNew: BreakDebugPoint on: (self exampleClass >> #answer) ast.
	self waitForUI.
	breakpoint remove.
	self waitForUI.
	browser close
]

{ #category : 'text editor' }
HeapKnownLeaks >> useTextEditor [
	"Type a word in the method of the browser, so that the completion opens, and close all. The browser asks before it closes with a changed text, so the change is forgotten first."

	| browser area |
	browser := self openBrowser.
	self waitForUI.
	area := browser allMorphs detect: [ :morph | (morph isKindOf: RubEditingArea) and: [ morph editor isKindOf: ClyTextEditor ] ].
	area takeKeyboardFocus.
	' self pri' do: [ :character |
			area editor keystroke: (self eventFor: character).
			self currentWorld doOneCycle ].
	self waitForUI.
	(area ownerThatIsA: RubScrolledTextMorph) hasUnacceptedEdits: false.
	browser close
]

{ #category : 'private' }
HeapKnownLeaks >> waitForUI [

	60 timesRepeat: [
			self currentWorld doOneCycle.
			(Delay forMilliseconds: 50) wait ]
]
