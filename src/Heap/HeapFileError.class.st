"
I am signaled when a file is no snapshot and no image that this tool can read, or when a part of the file is missing.

	HeapSnapshot readFrom: 'notes.txt'
"
Class {
	#name : 'HeapFileError',
	#superclass : 'Error',
	#category : 'Heap-Files',
	#package : 'Heap',
	#tag : 'Files'
}
