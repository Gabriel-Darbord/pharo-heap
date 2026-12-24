# Browser and inspector

## The heap browser

Open it with **Debug > Profiling > Heap browser** in the menu of Pharo, or with
code:

```smalltalk
HeapBrowserPresenter new open.
HeapBrowserPresenter openOn: (HeapSnapshot readFrom: 'before.heap')
```

![The heap browser](browser.png)

- **Snapshot** reads the image. The image stops while it is read. The browser
  itself holds nothing in this snapshot.
- **Open...** reads a file: a snapshot, or a saved image. **Save...** writes the
  snapshot, without what the strings say. See [Files](files.md).
- The field takes the name of a class, and shows its instances. An empty field
  shows the whole tree again.

The tree on the left starts with the objects that hold most. Below an object are
the objects that only it keeps alive. Only the first hundred are shown, and the
last line says how much the others have together. So a large image is no problem.

On the right is the selected object:

- **Why it is alive** shows a way from a root, one line for each step. "cut here"
  marks the pointer to cut. **Next way** shows what else keeps the object.
- **What it holds** is a tree again.
- A double click on a line goes to its object, and **Back** returns.
- **Inspect** opens the object itself, if it is still alive.

## The inspector

The inspector of every object has the page **Memory**. Its button takes a
snapshot, and shows the same as the right side of the browser.

An inspector keeps the object that it shows. That is never the answer that you
look for, so the snapshot is taken as if this window held nothing. When nothing
else keeps the object, the page says so.

Snapshots, ways and growths have pages of their own in the inspector.
