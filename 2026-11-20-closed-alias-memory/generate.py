#!/usr/bin/env python3
"""Writes src/Main.gren: a closed record alias, Model, three levels deep
(10 Mid fields, each 10 Inner fields, each 20 Int fields: 2,000 Ints), and
N functions whose signatures each mention Model twice (Model -> Model);
with "plain", the same N functions over Int, as a control."""
import os, sys
n = int(sys.argv[1])
plain = len(sys.argv) > 2 and sys.argv[2] == "plain"
out = ["module Main exposing (main)", "", "import Node", "import Task", ""]
fields = ", ".join(f"a{j} : Int" for j in range(20))
out += ["type alias Inner =", f"    {{ {fields} }}", ""]
fields = ", ".join(f"b{j} : Inner" for j in range(10))
out += ["type alias Mid =", f"    {{ {fields} }}", ""]
fields = ", ".join(f"c{j} : Mid" for j in range(10))
out += ["type alias Model =", f"    {{ {fields}, count : Int }}", ""]
for k in range(n):
    if plain:
        out += [f"step{k} : Int -> Int", f"step{k} m =", f"    m + {k}", ""]
    else:
        out += [f"step{k} : Model -> Model", f"step{k} m =", f"    {{ m | count = m.count + {k} }}", ""]
out += ["main =", "    Node.defineSimpleProgram (\\_ -> Node.endSimpleProgram (Task.succeed {}))", ""]
os.makedirs("src", exist_ok=True)
open("src/Main.gren", "w").write("\n".join(out))
