"
I read an image file, as `Smalltalk snapshot: true andQuit: false` writes it, and answer a `HeapSnapshot`. The image is not started, so it can be one that no longer opens, or one of another version of Pharo.

	HeapSnapshot readFrom: 'broken.image'

I know the format of the VM with 64 bits, where all is in one file. The signature of such a file is 68021.

- The file has a header of 128 bytes, and then the segments: pieces of memory, with the address that they had. The last 16 bytes of a segment say where the next one begins, and how long it is. `HeapImageSegment` is one of them.
- `words` has all segments, in numbers of 32 bits. A pointer has two of them, the lower half first.
- An object is a header of 8 bytes, and its slots. The header has the number of the class in a table (22 bits), the format of the object (5 bits, at 24), its identity hash (22 bits, at 32) and the number of its slots (8 bits, at 56). When this number is 255, the 8 bytes before the header have the right one.
- The first five objects are nil, false, true, the free lists of the VM, and an array with the pages of the class table.

An object is known by its *place*, the index in `words` where its header begins. When I have numbered the objects, I write the number of each one over the lower half of its header: so a pointer leads to the number in one step. `places` has the way back, and shows whether a pointer leads to the beginning of an object.

The names of classes and variables come from the file too. I find them through the layouts of the classes, so they are right when the classes of the file differ from those of this image.

In a damaged file any number can be wrong. I check those that would make me read for ever, ask for too much memory or read a wrong object. When another error comes from the numbers of the file, I signal a `HeapFileError` in its place.
"
Class {
	#name : 'HeapImageReader',
	#superclass : 'HeapGraphMaker',
	#instVars : [
		'stream',
		'withStrings',
		'words',
		'segments',
		'segment',
		'places',
		'hashes',
		'classesByIndex',
		'classes',
		'specialObjects',
		'strings',
		'headers',
		'classTable',
		'fileSize'
	],
	#category : 'Heap-Files',
	#package : 'Heap',
	#tag : 'Files'
}

{ #category : 'constants' }
HeapImageReader class >> signature [
	"The number 68021, the lowest byte first."

	^ #[ 16rB5 16r09 16r01 16r00 ]
]

{ #category : 'reading' }
HeapImageReader >> addSegment: address size: size [

	| place |
	place := segments isEmpty
		         ifTrue: [ 1 ]
		         ifFalse: [ segments last end + 4 ].
	(size < 16 or: [ place + (size // 4) - 1 > words size ]) ifTrue: [ self signalDamaged ].
	segment := HeapImageSegment new
		           address: address size: size place: place;
		           yourself.
	segments add: segment
]

{ #category : 'memory' }
HeapImageReader >> addressInSlot: index of: place [

	^ self numberAt: place + (index * 2) in: words
]

{ #category : 'reading' }
HeapImageReader >> bytesToNextSegment [
	"The bridge has the form of an object that fills the memory between the segments. When there is none, its first half is 0."

	| high |
	high := words at: segment end + 1.
	high >> 24 = 0 ifTrue: [ ^ 0 ].
	^ ((high bitAnd: 16rFFFFFF) bitShift: 32) + (words at: segment end) * 8
]

{ #category : 'texts' }
HeapImageReader >> characters: place [
	"Answer the text of a string or of a symbol. The format of the object says how many bytes at the end are not used. A string with characters of 32 bits has the formats 10 and 11, and one with bytes has 16 to 23."

	| format count |
	format := (headers at: (words at: place)) >> 24 bitAnd: 16r1F.
	count := self slotCountOf: place.
	(format between: 10 and: 11) ifTrue: [
			^ ((1 to: count * 2 - (format bitAnd: 1)) collect: [ :index | Character value: (words at: place + 1 + index) ] as: WideString)
				  asString ].
	(format between: 16 and: 23) ifFalse: [ ^ '' ].
	^ (0 to: count * 8 - (format bitAnd: 7) - 1)
		  collect: [ :index | Character value: (((words at: place + 2 + (index // 4)) bitShift: index \\ 4 * -8) bitAnd: 16rFF) ]
		  as: String
]

{ #category : 'memory' }
HeapImageReader >> checkSlot: index of: place [

	index > (self slotCountOf: place) ifTrue: [ self signalDamaged ]
]

{ #category : 'classes' }
HeapImageReader >> classAt: place [
	"The variables of a class begin with superclass, methodDict, format and layout. The VM relies on the first three. A class object that nobody has initialized has no format. The names of the variables come first: the name of the class is one of its variables, so other classes are read before this one is ready."

	| node class format |
	node := self nodeAt: place.
	node = 0 ifTrue: [ self signalDamaged ].
	classes at: node ifPresent: [ :known | ^ known ].
	format := (self integerInSlot: 3 of: place) ifNil: [ 0 ].
	class := HeapClass new
		         node: node;
		         kind: ((format bitShift: -16) bitAnd: 16r1F);
		         fixedSize: (format bitAnd: 16rFFFF);
		         yourself.
	classes at: node put: class.
	class variableNames: (self variableNamesIn: (self placeInSlot: 4 of: place) size: class fixedSize).
	class name: (self nameOfClassAt: place).
	class isContext: class name = 'Context'.
	class isBehavior: (self isBehaviorAt: place).
	^ class
]

{ #category : 'classes' }
HeapImageReader >> classOf: node [
	"The class table is an array of pages with 1024 classes each. A class that has instances has a format."

	| index |
	index := (headers at: node) bitAnd: 16r3FFFFF.
	index > classesByIndex size ifTrue: [ classesByIndex := classesByIndex , (Array new: index) ].
	^ (classesByIndex at: index) ifNil: [
			  | page place |
			  page := self placeInSlot: (index bitShift: -10) + 1 of: classTable.
			  place := self placeInSlot: (index bitAnd: 1023) + 1 of: page.
			  (self integerInSlot: 3 of: place) ifNil: [ self signalDamaged ].
			  classesByIndex at: index put: (self classAt: place) ]
]

{ #category : 'counting' }
HeapImageReader >> collectGlobalClasses [
	"The variable `array` of the system dictionary has the bindings."

	| array |
	array := self placeInSlot: #array named: self globalsPlace.
	array = 0 ifTrue: [ ^ self ].
	1 to: (self slotCountOf: array) do: [ :index |
			| node |
			node := self nodeAt: (self placeInSlot: #value named: (self placeInSlot: index of: array)).
			(classes includesKey: node) ifTrue: [ globalClasses add: node ] ]
]

{ #category : 'roots' }
HeapImageReader >> collectRoots [
	"The same ones as in HeapCapture. The array of the special objects has the binding of `Processor` as its fourth element."

	| scheduler |
	self addRootNode: (self nodeAt: self globalsPlace) named: 'Smalltalk globals'.
	scheduler := self placeInSlot: #value named: (self placeInSlot: 4 of: specialObjects).
	self addRootNode: (self nodeAt: (self placeInSlot: #activeProcess named: scheduler)) named: 'active process'.
	self collectRunnableProcesses: (self placeInSlot: #quiescentProcessLists named: scheduler).
	self addRootNode: (self nodeAt: specialObjects) named: 'special objects of the VM'
]

{ #category : 'roots' }
HeapImageReader >> collectRunnableProcesses: lists [

	lists = 0 ifTrue: [ ^ self ].
	1 to: (self slotCountOf: lists) do: [ :priority |
			self
				placesFrom: (self placeInSlot: #firstLink named: (self placeInSlot: priority of: lists))
				by: [ :process | self placeInSlot: #nextLink named: process ]
				do: [ :process | self addRootNode: (self nodeAt: process) named: 'runnable process' ] ]
]

{ #category : 'counting' }
HeapImageReader >> countEphemeronValues [

	ephemerons do: [ :node |
			| place key |
			place := places at: node.
			key := self nodeInSlot: 1 of: place.
			(self keepsValues: key) ifTrue: [
				2 to: (self slotCountOf: place) do: [ :index | self addValue: (self nodeInSlot: index of: place) ofKey: key ] ] ]
]

{ #category : 'counting' }
HeapImageReader >> countPointers [
	"The pointer to the class counts as one."

	1 to: places size do: [ :node |
			| place class slots |
			place := places at: node.
			class := self classOf: node.
			class isBehavior ifTrue: [ self classAt: place ].
			class isEphemeron ifTrue: [ ephemerons add: node ].
			slots := self slotCountOf: place.
			sizes at: node put: (slots max: 1) + (slots < 255
					 ifTrue: [ 1 ]
					 ifFalse: [ 2 ]).
			offsets at: node + 1 put: (self pointerCountOf: place in: class) + 1 ]
]

{ #category : 'roots' }
HeapImageReader >> globalsPlace [
	"The array of the special objects has the object `Smalltalk` as its ninth element."

	^ self placeInSlot: #globals named: (self placeInSlot: 9 of: specialObjects)
]

{ #category : 'memory' }
HeapImageReader >> hashOf: place [

	^ (words at: place + 1) bitAnd: 16r3FFFFF
]

{ #category : 'initialization' }
HeapImageReader >> initialize [

	super initialize.
	withStrings := false.
	segments := OrderedCollection new.
	classesByIndex := Array new: 32768.
	classes := Dictionary new.
	strings := Dictionary new
]

{ #category : 'memory' }
HeapImageReader >> integerInSlot: index of: place [
	"Answer the small integer in this slot, or nil when there is none. Only positive ones are of interest here."

	| value |
	self checkSlot: index of: place.
	value := self addressInSlot: index of: place.
	^ (value bitAnd: 7) = 1 ifTrue: [ value bitShift: -3 ]
]

{ #category : 'classes' }
HeapImageReader >> isBehaviorAt: place [
	"Tell whether the instances of this class are classes."

	self
		placesFrom: place
		by: [ :class | self placeInSlot: 1 of: class ]
		do: [ :class | (self nameOfClassAt: class) = 'Behavior' ifTrue: [ ^ true ] ].
	^ false
]

{ #category : 'numbering' }
HeapImageReader >> isObjectAt: place [
	"The first 32 numbers of the class table are for immediate objects, free memory and tables of the VM."

	^ ((words at: place) bitAnd: 16r3FFFFF) >= 32
]

{ #category : 'counting' }
HeapImageReader >> literalCountOf: place [

	^ ((self integerInSlot: 1 of: place) ifNil: [ self signalDamaged ]) bitAnd: 16r7FFF
]

{ #category : 'classes' }
HeapImageReader >> nameOfClassAt: place [
	"Only the class of a class has the variable `thisClass`."

	| own |
	own := self placeInSlot: #thisClass named: place.
	^ own > 0
		  ifTrue: [ (self ownNameOfClassAt: own) , ' class' ]
		  ifFalse: [ self ownNameOfClassAt: place ]
]

{ #category : 'texts' }
HeapImageReader >> nameOfMethodAt: place [
	"The last literal of a method is the binding of its class, and the one before is its selector, or an object that has the selector. For a block, answer the name of the method around it."

	| method count class selector |
	self placesFrom: place by: [ :code | self outerCodeOf: code ] do: [ :code | method := code ].
	count := self literalCountOf: method.
	count < 2 ifTrue: [ ^ nil ].
	class := self placeInSlot: #value named: (self placeInSlot: count + 1 of: method).
	selector := self placeInSlot: count of: method.
	(class = 0 or: [ selector = 0 or: [ (classes includesKey: (words at: class)) not ] ]) ifTrue: [ ^ nil ].
	(self placeInSlot: #selector named: selector) in: [ :inside | inside > 0 ifTrue: [ selector := inside ] ].
	^ (classes at: (words at: class)) name , '>>' , (self characters: selector) asSymbol printString
]

{ #category : 'memory' }
HeapImageReader >> nodeAt: place [
	"The place 1 is nil, and its number is 0, as the one of the tables of the VM."

	| node |
	place = 0 ifTrue: [ ^ 0 ].
	node := words at: place.
	(node = 0 or: [ (places at: node) = place ]) ifFalse: [ self signalDamaged ].
	^ node
]

{ #category : 'memory' }
HeapImageReader >> nodeInSlot: index of: place [

	((words at: place + (index * 2)) bitAnd: 7) = 0 ifFalse: [ ^ 0 ].
	^ self nodeAt: (self placeOf: (self addressInSlot: index of: place))
]

{ #category : 'memory' }
HeapImageReader >> numberAt: index in: aWordArray [

	^ ((aWordArray at: index + 1) bitShift: 32) + (aWordArray at: index)
]

{ #category : 'numbering' }
HeapImageReader >> numberObjects [
	"The fifth piece is the array with the pages of the class table."

	| count node index |
	count := 0.
	self placesDo: [ :place | (self isObjectAt: place) ifTrue: [ count := count + 1 ] ].
	memory require: count * 20 during: [
			self prepareFor: count.
			places := WordArray new: count.
			headers := WordArray new: count.
			hashes := WordArray new: count ].
	node := index := 0.
	self placesDo: [ :place |
			index := index + 1.
			index = 5 ifTrue: [ classTable := place ].
			(self isObjectAt: place)
				ifTrue: [
						node := node + 1.
						places at: node put: place.
						headers at: node put: (words at: place).
						hashes at: node put: (self hashOf: place).
						words at: place put: node ]
				ifFalse: [ words at: place put: 0 ] ].
	words at: 1 put: 0
]

{ #category : 'texts' }
HeapImageReader >> outerCodeOf: place [
	"The last literal of a block is the method, or the block, around it. Answer its place, or 0."

	| count last |
	count := self literalCountOf: place.
	count < 2 ifTrue: [ ^ 0 ].
	last := self placeInSlot: count + 1 of: place.
	^ (last > 0 and: [ (self classOf: (self nodeAt: last)) isCompiledCode ])
		  ifTrue: [ last ]
		  ifFalse: [ 0 ]
]

{ #category : 'classes' }
HeapImageReader >> outerScopeOf: scope [

	^ (self slotCountOf: scope) > 0
		  ifTrue: [ self placeInSlot: 1 of: scope ]
		  ifFalse: [ 0 ]
]

{ #category : 'classes' }
HeapImageReader >> ownNameOfClassAt: place [

	| name text |
	name := self placeInSlot: #name named: place.
	text := name > 0
		        ifTrue: [ self characters: name ]
		        ifFalse: [ '' ].
	^ text ifEmpty: [ 'a class without name' ]
]

{ #category : 'classes' }
HeapImageReader >> placeInSlot: aString named: place [
	"Answer the place of the object in the variable with this name, or 0."

	| index |
	place = 0 ifTrue: [ ^ 0 ].
	index := (self classOf: (words at: place)) variableNames indexOf: aString asString.
	^ index > 0
		  ifTrue: [ self placeInSlot: index of: place ]
		  ifFalse: [ 0 ]
]

{ #category : 'memory' }
HeapImageReader >> placeInSlot: index of: place [
	"Answer the place of the object that this slot points to, or 0 for nil and for an immediate object."

	| target |
	self checkSlot: index of: place.
	((words at: place + (index * 2)) bitAnd: 7) = 0 ifFalse: [ ^ 0 ].
	target := self placeOf: (self addressInSlot: index of: place).
	self nodeAt: target.
	^ target = 1
		  ifTrue: [ 0 ]
		  ifFalse: [ target ]
]

{ #category : 'memory' }
HeapImageReader >> placeOf: address [
	"Most pointers go to an object of the same segment as the one before."

	(segment includes: address) ifTrue: [ ^ segment placeOf: address ].
	segment := segments detect: [ :each | each includes: address ] ifNone: [ self signalDamaged ].
	^ segment placeOf: address
]

{ #category : 'numbering' }
HeapImageReader >> placesDo: aBlock [
	"Evaluate the block with the place of each piece of memory: objects, tables of the VM and free pieces."

	segments do: [ :each |
			| place |
			place := each place.
			[ place < each end ] whileTrue: [
					(words at: place + 1) >> 24 = 255 ifTrue: [ place := place + 2 ].
					aBlock value: place.
					place := place + 2 + (((self slotCountOf: place) max: 1) * 2) ].
			place = each end ifFalse: [ self signalDamaged ] ]
]

{ #category : 'memory' }
HeapImageReader >> placesFrom: start by: nextBlock do: aBlock [
	"Evaluate the second block with each place of a chain. The first block answers the next one, or 0. In a damaged file the chain can be a circle."

	| place seen |
	place := start.
	seen := Set new.
	[ place = 0 ] whileFalse: [
			(seen includes: place) ifTrue: [ self signalDamaged ].
			seen add: place.
			aBlock value: place.
			place := nextBlock value: place ]
]

{ #category : 'counting' }
HeapImageReader >> pointerCountIn: aHeapClass of: place slots: slots [

	aHeapClass isContext ifTrue: [ ^ aHeapClass fixedSize + ((self integerInSlot: 3 of: place) ifNil: [ 0 ]) ].
	aHeapClass hasPointers ifTrue: [ ^ slots ].
	aHeapClass isCompiledCode ifTrue: [ ^ (self literalCountOf: place) + 1 ].
	^ 0
]

{ #category : 'counting' }
HeapImageReader >> pointerCountOf: place in: aHeapClass [
	"The slots of a context behind the top of its stack have no meaning: `stackp`, the third variable, says how many are in use. The header of compiled code counts its literals, and is one more slot."

	| slots count |
	slots := self slotCountOf: place.
	count := self pointerCountIn: aHeapClass of: place slots: slots.
	(count > slots or: [ aHeapClass hasPointers and: [ slots < aHeapClass fixedSize ] ]) ifTrue: [ self signalDamaged ].
	^ count
]

{ #category : 'reading' }
HeapImageReader >> read [
	"Answer the snapshot. A wrong number of a damaged file can lead to any error."

	^ [ self readSnapshot ]
		  on: Error - HeapFileError - HeapNotEnoughMemory
		  do: [ :error | self signalDamagedBy: error ]
]

{ #category : 'reading' }
HeapImageReader >> readFile [

	| header address size bytes start |
	header := self readWords: 32.
	start := header at: 2.
	bytes := self numberAt: 3 in: header.
	address := self numberAt: 5 in: header.
	specialObjects := self numberAt: 7 in: header.
	size := self numberAt: 19 in: header.
	start + bytes > fileSize ifTrue: [ self signalDamaged ].
	stream position: start.
	memory require: bytes during: [ words := self readWords: bytes // 4 ].
	[ size = 0 ] whileFalse: [
			self addSegment: address size: size.
			address := address + size + self bytesToNextSegment.
			size := self numberAt: segment end + 2 in: words ].
	specialObjects := self placeOf: specialObjects
]

{ #category : 'classes' }
HeapImageReader >> readNameOfSlot: slot into: names [

	| index name |
	(slot = 0 or: [ (self slotCountOf: slot) < 4 ]) ifTrue: [ ^ self ].
	index := (self integerInSlot: 4 of: slot) ifNil: [ ^ self ].
	name := self placeInSlot: 1 of: slot.
	(name = 0 or: [ (index between: 1 and: names size) not ]) ifTrue: [ ^ self ].
	names at: index put: (strings at: name ifAbsentPut: [ self characters: name ])
]

{ #category : 'reading' }
HeapImageReader >> readSnapshot [

	self readFile.
	self numberObjects.
	self countPointers.
	self collectGlobalClasses.
	self countEphemeronValues.
	self collectRoots.
	self computeOffsets.
	self makeEdges.
	self writePointers.
	^ self snapshot
]

{ #category : 'reading' }
HeapImageReader >> readWords: count [
	"See HeapFileWriter>>#writeNumbers:."

	| result chunk |
	result := WordArray new: count.
	chunk := HeapFileWriter chunkSize.
	1 to: count by: chunk do: [ :start |
			| stop part |
			stop := start + chunk - 1 min: count.
			part := stream next: stop - start + 1 * 4.
			part size < (stop - start + 1 * 4) ifTrue: [ self signalDamaged ].
			WordArray adoptInstance: part.
			result
				replaceFrom: start
				to: stop
				with: part
				startingAt: 1 ].
	^ result
]

{ #category : 'reading' }
HeapImageReader >> signalDamaged [

	^ HeapFileError new signal: 'The image is damaged, or a part of it is missing.'
]

{ #category : 'reading' }
HeapImageReader >> signalDamagedBy: anError [
	"The text of the error can be very long, because it can show an array of the image."

	^ HeapFileError new signal: 'The image is damaged, or a part of it is missing (' , anError class name , ').'
]

{ #category : 'memory' }
HeapImageReader >> slotCountOf: place [

	| count |
	count := (words at: place + 1) bitShift: -24.
	count < 255 ifTrue: [ ^ count ].
	^ (((words at: place - 1) bitAnd: 16rFFFFFF) bitShift: 32) + (words at: place - 2)
]

{ #category : 'reading' }
HeapImageReader >> snapshot [

	| snapshot texts |
	snapshot := HeapSnapshot new
		            graph: self graph;
		            classes: classes;
		            rootNames: rootNames asArray;
		            hashes: hashes;
		            yourself.
	texts := Dictionary new.
	(snapshot textNodesWithStrings: withStrings) do: [ :node |
		(self textAt: (places at: node) of: (self classOf: node)) ifNotNil: [ :text | texts at: node put: text ] ].
	^ snapshot
		  texts: texts;
		  yourself
]

{ #category : 'initialization' }
HeapImageReader >> stream: aBinaryStream size: bytes [

	stream := aBinaryStream.
	fileSize := bytes
]

{ #category : 'texts' }
HeapImageReader >> textAt: place of: aHeapClass [
	"As HeapSnapshot>>#textOf: answers it for a living object, or nil."

	aHeapClass isCompiledCode ifFalse: [ ^ self characters: place ].
	^ aHeapClass name = 'CompiledBlock'
		  ifTrue: [ (self nameOfMethodAt: place) ifNotNil: [ :name | 'in ' , name ] ]
		  ifFalse: [ self nameOfMethodAt: place ]
]

{ #category : 'classes' }
HeapImageReader >> variableNamesIn: layout size: size [
	"The variables of a layout are `host` and `slotScope`. A scope has the scope of the superclass in its first variable, and then the slots of the class. A slot begins with `name`, `owningClass`, `definingClass` and `index`. A name that is not found stays nil, and the index of the variable is shown."

	| names |
	names := Array new: size.
	(size = 0 or: [ layout = 0 or: [ (self slotCountOf: layout) < 2 ] ]) ifTrue: [ ^ names ].
	self
		placesFrom: (self placeInSlot: 2 of: layout)
		by: [ :scope | self outerScopeOf: scope ]
		do: [ :scope |
		2 to: (self slotCountOf: scope) do: [ :index | self readNameOfSlot: (self placeInSlot: index of: scope) into: names ] ].
	^ names
]

{ #category : 'initialization' }
HeapImageReader >> withStrings: aBoolean [

	withStrings := aBoolean
]

{ #category : 'writing' }
HeapImageReader >> writePointersOf: node [
	"The first slot of an ephemeron has the key. See HeapGraphMaker."

	| place class count strong |
	place := places at: node.
	class := self classOf: node.
	count := self pointerCountOf: place in: class.
	self write: class node.
	class isEphemeron ifTrue: [ ^ self writePointersOfEphemeron: place size: count ].
	strong := class isWeak
		          ifTrue: [ class fixedSize ]
		          ifFalse: [ count ].
	1 to: strong do: [ :index | self write: (self nodeInSlot: index of: place) ].
	strong + 1 to: count do: [ :index | self writeWeak: (self nodeInSlot: index of: place) ]
]

{ #category : 'writing' }
HeapImageReader >> writePointersOfEphemeron: place size: count [

	| key byKey |
	key := self nodeInSlot: 1 of: place.
	byKey := self keepsValues: key.
	self writeWeak: key.
	2 to: count do: [ :index |
			| target |
			target := self nodeInSlot: index of: place.
			byKey
				ifTrue: [ self writeWeak: target ]
				ifFalse: [ self write: target ] ]
]
