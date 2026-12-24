"""Compare the holders that Heap finds with the dominators of networkx.

    python3 dominators.py DIRECTORY

The directory has the files that the class HeapTreeCheck writes. Its comment
describes them. `image.bin` may be missing. The program ends with status 1
when a holder differs, or when one side reaches an object that the other
does not.
"""

import array
import sys
import time
from pathlib import Path

import networkx

EPHEMERON = 1 << 31
WEAK = 1 << 30


def dominators(graph, root):
    found = dict(networkx.immediate_dominators(graph, root))
    found.pop(root, None)
    return found


def compare(name, expected, answered):
    wrong = [n for n in expected.keys() | answered.keys()
             if expected.get(n) != answered.get(n)]
    for node in wrong[:5]:
        print(f"{name}: the holder of {node} is {expected.get(node)} for "
              f"networkx and {answered.get(node)} for Heap")
    return len(wrong)


def check_random(path):
    graphs = []
    with open(path) as lines:
        for line in lines:
            kind, *numbers = line.split()
            numbers = [int(number) for number in numbers]
            if kind == "graph":
                graphs.append((networkx.DiGraph(), {}))
                graphs[-1][0].add_node(1)
            elif kind == "p":
                graphs[-1][0].add_edges_from(
                    (numbers[0], target) for target in numbers[1:])
            else:
                graphs[-1][1][numbers[0]] = numbers[1]
    wrong = objects = 0
    for number, (graph, answered) in enumerate(graphs, 1):
        expected = dominators(graph, 1)
        objects += len(expected) + 1
        wrong += compare(f"graph {number}", expected, answered)
    print(f"{len(graphs)} random graphs, {objects} objects reached, "
          f"{wrong} holders differ")
    return wrong + (not graphs)


def words(file, count):
    found = array.array("I")
    found.frombytes(file.read(4 * count))
    if sys.byteorder == "big":
        found.byteswap()
    return found


def check_image(path):
    with open(path, "rb") as file:
        size, pointers, root = words(file, 3)
        offsets = words(file, size + 2)
        edges = words(file, pointers)
        holders = words(file, size)
    graph = networkx.DiGraph()
    graph.add_node(root)
    for node in range(1, size + 2):
        for edge in edges[offsets[node - 1] - 1:offsets[node] - 1]:
            if edge >= EPHEMERON:
                edge -= EPHEMERON
            elif edge >= WEAK:
                continue
            if edge:
                graph.add_edge(node, edge)
    start = time.time()
    expected = dominators(graph, root)
    answered = {node: holder for node, holder in enumerate(holders, 1)
                if holder}
    wrong = compare("image", expected, answered)
    print(f"image: {size} objects, {pointers} pointers, {len(expected)} "
          f"objects reached, {wrong} holders differ, networkx took "
          f"{time.time() - start:.0f} s")
    return wrong


def main(directory):
    wrong = check_random(directory / "random.txt")
    if (directory / "image.bin").exists():
        wrong += check_image(directory / "image.bin")
    return 1 if wrong else 0


if __name__ == "__main__":
    sys.exit(main(Path(sys.argv[1])))
