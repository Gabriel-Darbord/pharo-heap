# Changelog

## Unreleased

### Added

- `HeapSnapshot take` reads all objects of the image, with their sizes and
  their pointers.
- `largest:`, `retainedSize`, `holder` and `heldObjects` say how much memory an
  object holds.
- `whyAlive:` and `allWaysTo:` show the ways from a root to an object, and the
  pointer to cut on each one.
- `growthSince:` and `HeapGrowth of:times:` show what is new, gone and larger,
  by class and by holder.
- `assertReleased:` and `assert:leavesNoInstanceOf:` check in a test that
  objects go away.
- `writeTo:` and `readFrom:` keep a snapshot in a file. `readFrom:` reads a
  saved image too, without starting it.
- The heap browser, and the page "Memory" in the inspector of any object.
