"
I run a hundred actions that leak nothing, ten times in a row, and `assertReleased:` must accept each of them. An action answers the object that has to go away.

`HeapNoFalseAlarmTest new actions` lists them.
"
Class {
	#name : 'HeapNoFalseAlarmTest',
	#superclass : 'HeapTestCase',
	#category : 'Heap-Checks',
	#package : 'Heap-Checks'
}

{ #category : 'actions' }
HeapNoFalseAlarmTest >> actions [
	"Each action is done as it is, in a process of its own, and below an exception that is handled."

	| actions |
	actions := self collectionActions , self languageActions , self systemActions , self morphActions , self windowActions.
	^ actions , (actions collect: [ :action | [ self inProcess: action ] ])
	  , (actions collect: [ :action | [ self afterError: action ] ])
]

{ #category : 'actions' }
HeapNoFalseAlarmTest >> afterError: aBlock [

	^ [ self error: 'on purpose' ]
		  on: Error
		  do: [ :error | error return: aBlock value ]
]

{ #category : 'actions' }
HeapNoFalseAlarmTest >> collectionActions [

	^ {
		  [ Array new: 1000 ].
		  [ OrderedCollection withAll: (1 to: 100) ].
		  [ (1 to: 100) asBag ].
		  [ Dictionary with: #key -> Object new ].
		  [
			  IdentitySet withAll: {
					  Object new.
					  Object new } ].
		  [ (1 to: 50) collect: [ :each | each -> Object new ] ].
		  [ String new: 100000 withAll: $x ].
		  [ 'one two three' substrings ].
		  [ WeakSet with: Object new ].
		  [
			  | cycle |
			  cycle := Array new: 2.
			  cycle at: 1 put: cycle.
			  cycle ].
		  [
			  | list |
			  1 to: 10000 do: [ :each |
					  list := {
						          each.
						          list } ].
			  list ] }
]

{ #category : 'actions' }
HeapNoFalseAlarmTest >> inProcess: aBlock [

	| result done |
	done := Semaphore new.
	[
		result := aBlock value.
		done signal ] fork.
	done wait.
	^ result
]

{ #category : 'actions' }
HeapNoFalseAlarmTest >> languageActions [
	"A block that uses nothing from outside is a literal of its method, and stays. So each block here uses something."

	^ {
		  [ [ self yourself ] ].
		  [
			  | outside |
			  outside := Object new.
			  [ outside ] ].
		  [ thisContext copy ].
		  [
			  [ self error: 'on purpose' ]
				  on: Error
				  do: [ :error | error ] ].
		  [ [ Object new ] ensure: [ Object new ] ].
		  [ 100 factorial / 98 factorial + (1 / 3) ].
		  [ 1000 factorial ].
		  [ MessageSend receiver: Object new selector: #yourself ].
		  [ Object << #HeapUnusedName ] }
]

{ #category : 'actions' }
HeapNoFalseAlarmTest >> morphActions [

	^ {
		  [ Morph new ].
		  [
			  (StringMorph contents: 'text')
				  openInWorld;
				  delete;
				  yourself ].
		  [
			  | parent |
			  parent := Morph new.
			  10 timesRepeat: [ parent addMorph: Morph new ].
			  parent openInWorld.
			  parent delete.
			  parent ].
		  [ Form extent: 100 @ 100 depth: 32 ] }
]

{ #category : 'actions' }
HeapNoFalseAlarmTest >> systemActions [

	^ {
		  [
			  | announcer |
			  announcer := Announcer new.
			  announcer when: Announcement do: [ :event | announcer ] for: self.
			  announcer announce: Announcement new.
			  announcer ].
		  [
			  | subscriber |
			  subscriber := Object new.
			  SystemAnnouncer uniqueInstance when: ClassAdded do: [ :event | subscriber ] for: subscriber.
			  SystemAnnouncer uniqueInstance unsubscribe: subscriber.
			  subscriber ].
		  [
			  | process |
			  process := [ ] fork.
			  Processor yield.
			  process ].
		  [
			  | process |
			  process := [ 1 hour wait ] fork.
			  Processor yield.
			  process terminate.
			  process ].
		  [
			  (Delay forMilliseconds: 1)
				  wait;
				  yourself ].
		  [
			  | semaphore |
			  semaphore := Semaphore new.
			  semaphore
				  signal;
				  wait.
			  semaphore ].
		  [
			  | file |
			  file := FileSystem memory / 'file.txt'.
			  file writeStreamDo: [ :stream | stream nextPutAll: 'text' ].
			  file ].
		  [
			  | object |
			  object := Object new.
			  FinalizationRegistry default add: object finalizer: Object new.
			  object ].
		  [ DateAndTime now ].
		  [ OCParser parseExpression: '3 + 4 between: 1 and: 10' ].
		  [ OpalCompiler new evaluate: 'Object new' ] }
]

{ #category : 'tests' }
HeapNoFalseAlarmTest >> testActionsThatLeakNothing [

	10 timesRepeat: [ self actions do: [ :action | self assertReleased: action ] ]
]

{ #category : 'tests' }
HeapNoFalseAlarmTest >> testThereAreAHundredActions [

	self assert: self actions size >= 100
]

{ #category : 'actions' }
HeapNoFalseAlarmTest >> windowActions [
	"The cursor of a text blinks, and its alarm keeps the closed window for a second. In Pharo 13 and 14 the theme keeps the last morph that was drawn with the keyboard focus, and its whole window: that is a leak of Pharo. So `windowWith:` cleans the theme."

	^ {
		  [ self windowWith: [ :presenter | presenter newLabel label: 'text' ] ].
		  [ self windowWith: [ :presenter | presenter newTextInput ] ].
		  [ self windowWith: [ :presenter | presenter newText ] ] }
]

{ #category : 'actions' }
HeapNoFalseAlarmTest >> windowWith: aBlock [
	"Open, draw and close a window with the presenter that the block makes, and answer the window. I draw it myself, because the process of the windows draws it only when it has its turn before the window is closed."

	| presenter window |
	presenter := SpPresenter new.
	presenter layout: (SpBoxLayout newTopToBottom
			 add: (aBlock value: presenter);
			 yourself).
	window := presenter open.
	window adapter widget imageForm.
	window close.
	UITheme cleanUp.
	^ window
]
