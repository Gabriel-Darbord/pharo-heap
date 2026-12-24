# Files

## Keep a snapshot

```smalltalk
HeapSnapshot take writeTo: 'before.heap'.
heap := HeapSnapshot readFrom: 'before.heap'
```

A snapshot from a file answers the same questions, in the same image or in
another one, also in another version of Pharo. `object` answers `nil`, because
the objects are not there.

You can compare a file with another one, or with the running image:

```smalltalk
HeapSnapshot take growthSince: (HeapSnapshot readFrom: 'before.heap')
```

## Read an image

`readFrom:` also reads an `.image` file. The image is not started, so it can be
one that no longer opens:

```smalltalk
heap := HeapSnapshot readFrom: 'broken.image'.
heap largest: 20
```

It can be an image of another version of Pharo than yours, as long as it has 64
bits and is one file.

## What a file says

Images are often secret. **A file that `writeTo:` made does not have the content
of strings and symbols.** It does have:

- the names of classes, of their variables, of globals, of class variables, and
  of methods;
- the class, the size and the pointers of each object, and its identity hash;
- no numbers, no bytes, and no characters of the objects.

The size of a string and the shape of the data are in the file. If they are
secret too, do not give the file away.

To write the content of strings and symbols too:

```smalltalk
HeapSnapshot take writeWithStringsTo: 'before.heap'
```

An image has all strings, and `readFrom:` leaves them out as well. So you can
make a file without them from an image. `readWithStringsFrom:` keeps them:

```smalltalk
(HeapSnapshot readFrom: 'secret.image') writeTo: 'public.heap'.
HeapSnapshot readWithStringsFrom: 'secret.image'
```

## What is different in a file

- The names of temporary variables are missing. A line shows the number of the
  slot in the frame.
- An object is found again by its class, its size and its identity hash. The VM
  gives an object its hash when somebody asks for it, and most objects of an
  image have none. Of those we only know how many there are, so `newObjects`
  can name a wrong one among objects of the same class and size. The numbers of
  `byClass` are right. A snapshot gives every object a hash. So take a snapshot
  before you save an image that you want to compare.
- A damaged file, or a file of another kind, gives a `HeapFileError`. This is
  true for an `.image` too. But damage that only changes a number or a pointer
  into another possible one cannot be seen, and the answers are then wrong there.

The comments of `HeapFileWriter` and `HeapImageReader` describe the formats.
