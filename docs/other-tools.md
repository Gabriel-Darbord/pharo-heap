# Other tools

Heap answers why an object is still there. Other questions have better tools.

| Question | Tool |
| --- | --- |
| How much memory does each class use, in numbers? | `SpaceTally new printSpaceAnalysis`, which is in Pharo. It counts one class after the other and needs little memory. It does not know who holds the objects. |
| Which objects point to this one, just now? | `anObject pointersTo`, which is in Pharo. It answers one step, and the weak pointers too. |
| What is one way to this object? | `ReferenceFinder findPathTo: anObject`, which is in Pharo. For one object that you have in your hand, there is nothing to load. |
| Where are objects made, how many, and how long do they live? | A profiler of allocations, such as [Illimani](https://github.com/jordanmontt/illimani-memory-profiler). Use it when the image works a lot for the garbage collector, and the memory does not grow. |
| Which objects does this one reach? | [ObjectTravel](https://github.com/pharo-ide/ObjectTravel) walks over them in a program. |

Use Heap when

- the memory grows and you do not know why;
- an object must go away and does not, and one way is not the whole answer;
- you want to know what a cache or a window really holds, without what it shares
  with others;
- a test has to check that objects go away;
- the image no longer opens, or is on another machine.
