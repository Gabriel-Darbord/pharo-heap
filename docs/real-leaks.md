# Two real leaks

These leaks are in Pharo itself. Other people found and reported them. We use
them to test this tool, and we did not repair them. `HeapKnownLeaks`, in the
group `Checks`, does again what is described here:

```smalltalk
HeapKnownLeaks new runOn: Stdio stdout
```

The results are from December 2026, with Pharo 13, Pharo 14 and the development
version of Pharo 15.

## A breakpoint that stays

[Issue 11779](https://github.com/pharo-project/pharo/issues/11779): you set a
breakpoint in a method that the browser shows, and remove it. You close the
browser. A `BreakDebugPoint` is still in memory.

It still happens in Pharo 13, 14 and 15.

### Step 1: is it still there?

```smalltalk
heap := HeapSnapshot take.
heap instancesOf: BreakDebugPoint
```

There is one, and no breakpoint is set in the image.

### Step 2: why is it alive?

In Pharo 14:

```smalltalk
(heap instancesOf: BreakDebugPoint) first whyAlive
```

```
Smalltalk globals -> a SystemEnvironment
at: #ClyNavigationEnvironment -> the class ClyNavigationEnvironment
defaultGlobalEnvironments -> a Dictionary
at: a ClySystemEnvironment -> a ClyNavigationEnvironment
queryCache -> a WeakValueDictionary
element -> a WeakValueAssociation
key -> a ClyAsyncQuery
scope -> a ClyMethodScope
basisObjects -> an IdentitySet
method -> a CompiledMethod HeapExampleClass>>#answer
literal 1 -> a BreakDebugPoint
```

Read it from the end. The breakpoint is a literal of a method. This method is not
in its class any more: it is the version that had the breakpoint. The browser
asked a question about this method, a `ClyMethodScope` in a `ClyAsyncQuery`. The
question is a key in the cache `queryCache` of the browser.

The cache is a `WeakValueDictionary`. Only its *values* are weak. The keys are
not, so the dictionary keeps the question, and the question keeps the method.

### Step 3: is this all?

```smalltalk
(heap instancesOf: BreakDebugPoint) first allWays
```

In Pharo 13 and 14 there is a second way:

```
Smalltalk globals -> a SystemEnvironment
at: #UITheme -> the class UITheme
class variables at: #Current -> a DarkBlueTheme
focusIndicator -> an Association a CheckboxMorph
key -> a CheckboxMorph
owner -> a ClyBrowserModeSwitchMorph
activator -> a CmdCommandActivator
command -> a ClySwitchToPackagesCommand
browser -> a ClyFullBrowserMorph
tabManager -> a ClyNotebookManager
tools -> a SortedCollection
at: 4 -> a ClyMethodCodeEditorToolMorph
editingMethod -> a CompiledMethod HeapExampleClass>>#answer
literal 1 -> a BreakDebugPoint
cut: a DarkBlueTheme focusIndicator -> an Association a CheckboxMorph
```

The theme remembers the last morph that had the focus, a checkbox of the browser.
The checkbox keeps the whole browser, which was closed long ago.

So it is not enough to repair the cache. This is why `allWays` is worth its time:
the first way alone would have sent you to one of two places.

### Step 4: is it true?

We cut both ways by hand in an image that we threw away:

1. The cache was emptied. The breakpoint was still there.
2. `focusIndicator` of the theme was set to `nil`. The breakpoint was gone.

In Pharo 15 the theme has no `focusIndicator` any more. Only the cache is left,
now with a `ClyAllBasisCritiqueQuery` as the key. After it was emptied, the
breakpoint was gone.

## Editors that stay

[Issue 19872](https://github.com/pharo-project/pharo/issues/19872): after some
weeks of work in one image of Pharo 13, thousands of instances of
`CoCompletionEngine` and `ClyTextEditor` are in memory. The issue does not say
what makes them stay, so we looked at what one does with an editor.

### When the browser is closed

We open a browser, type into the method until the completion opens, and close the
browser. Then we do it five times more:

```smalltalk
growth := HeapGrowth of: [ self useTextEditor ] times: 5.
```

- In Pharo 13 and 14, one closed browser stays, with two editors and two
  completion engines. The way is the one of step 3 above: the theme keeps the
  checkbox, and the checkbox keeps the browser. It does not add up: the next
  browser takes the place of the last one. When `focusIndicator` is set to `nil`,
  no editor is left.
- In Pharo 15, nothing stays.

So we did *not* see thousands of editors in this way.

### When the browser stays open

People do not close their browser for weeks. So we keep it open, and look at one
method after the other:

```smalltalk
before := HeapSnapshot take.
"visit ten methods"
(HeapSnapshot take growthSince: before) byClass
```

```
+10 ClyMethodCodeEditorToolMorph (+2,000 bytes)
+10 ClyFullBrowserState (+480 bytes)
...
```

Ten visits leave ten tools, one for each. This time the end of the way is:

```
browser -> a ClyFullBrowserMorph
navigationHistory -> a ClyNavigationHistory
undoList -> an OrderedCollection
at: 6 -> a ClyFullBrowserState
selectedTabs -> an Array
[1] -> a ClyMethodCodeEditorToolMorph
cut: an Array [1] -> a ClyMethodCodeEditorToolMorph
```

The browser remembers where you were, for its button "back". Each step has the
tabs that were selected, and a tab is the tool itself, not its name. The list has
no limit. When the history was cleared, all tools but the one on the screen were
gone.

This happens in Pharo 13, 14 and 15. It adds up as long as a browser is open. The
text editors of the tools are gone in our case: what stays is the tool. So this
is a leak of the same place, and it may not be all that the issue saw.
