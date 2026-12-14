import json, sys
from pathlib import Path

def closure(key, rules):
    known = set(key)
    while True:
        extended = known | {rhs for lhs,rhs in rules if set(lhs) <= known}
        if known == extended:
            return known
        known = extended

own = json.loads(Path(__file__).with_name("F.json").read_text())
other = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
passed = True
for label, target, rules in [("F implica G",other,own),("G implica F",own,other)]:
    for lhs,rhs in target:
        reached = closure(lhs,rules)
        print(label,lhs,"->",rhs,sorted(reached),rhs in reached)
        passed &= rhs in reached
print("Equivalentes" if passed else "No equivalentes")
