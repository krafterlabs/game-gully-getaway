# Graph Report - game-pothole-escaper  (2026-12-24)

## Corpus Check
- 52 files · ~24,144 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 224 file(s) not represented in the graph (top: .import 128, .glb 36, .uid 15)
- WARNING: 224 of 378 files seen (59%) have no supported extractor and are missing from this graph entirely. It may look complete while representing only part of the codebase.

## Summary
- 374 nodes · 576 edges · 30 communities (15 shown, 15 thin omitted)
- Extraction: 97% EXTRACTED · 3% INFERRED · 0% AMBIGUOUS · INFERRED: 16 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `f0292c27`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- make_models.py
- README.md
- make_media.py
- steps
- pr.yml
- Releasing
- NNNN. Short title
- modelkit.py
- updates
- Architecture documents
- pull_request_template.md
- fetch_textures.py
- ci.yml
- 00-base.sh
- diagrams.md
- documentation.md
- engineering.md
- game.md
- pull-requests.md
- security.md
- work-tracking.md
- writing.md
- CREDITS.md
- apply-repo-settings.sh
- scenery_models.py
- steps
- 10-changelog.sh
- steps

## God Nodes (most connected - your core abstractions)
1. `mat()` - 18 edges
2. `box()` - 16 edges
3. `tube()` - 16 edges
4. `cyl()` - 15 edges
5. `hatch()` - 15 edges
6. `lathe()` - 14 edges
7. `shell()` - 12 edges
8. `sounds()` - 11 edges
9. `rickshaw()` - 11 edges
10. `erickshaw()` - 11 edges

## Surprising Connections (you probably didn't know these)
- `pothole()` --calls--> `add_mesh()`  [EXTRACTED]
  tools/make_models.py → tools/modelkit.py
- `pothole()` --calls--> `tube()`  [EXTRACTED]
  tools/make_models.py → tools/modelkit.py
- `box()` --calls--> `shell()`  [EXTRACTED]
  tools/scenery_models.py → tools/modelkit.py
- `tree()` --calls--> `add_mesh()`  [EXTRACTED]
  tools/scenery_models.py → tools/modelkit.py
- `tree()` --calls--> `tube()`  [EXTRACTED]
  tools/scenery_models.py → tools/modelkit.py

## Import Cycles
- None detected.

## Communities (30 total, 15 thin omitted)

### Community 0 - "make_models.py"
Cohesion: 0.18
Nodes (28): arch(), ball(), barricade(), billboard(), bolt_shape(), box(), coin(), cone() (+20 more)

### Community 1 - "README.md"
Cohesion: 0.05
Nodes (36): Before you finish, Code map, Gully Getaway, Rules, Git, Contributing, Architecture, Domain model (+28 more)

### Community 2 - "make_media.py"
Cohesion: 0.16
Nodes (17): art(), emblem(), engine(), fbm(), horn(), mix(), music(), noise() (+9 more)

### Community 3 - "steps"
Cohesion: 0.15
Nodes (16): needs, runs-on, steps, timeout-minutes, runs-on, steps, timeout-minutes, jobs (+8 more)

### Community 4 - "pr.yml"
Cohesion: 0.09
Nodes (21): runs-on, steps, timeout-minutes, PR_AUTHOR, PR_BODY, PR_TITLE, jobs, conventions (+13 more)

### Community 5 - "Releasing"
Cohesion: 0.10
Nodes (17): [0.1.0], [0.2.0] - 2026-12-24, [0.3.0] - 2026-12-24, Added, Added, Changed, Changed, Changelog (+9 more)

### Community 6 - "NNNN. Short title"
Cohesion: 0.12
Nodes (12): Alternatives considered, Consequences, Context, Decision, NNNN. Short title, 0001. Record decisions, 0002. Godot 4.8 with generated assets, Alternatives considered (+4 more)

### Community 7 - "modelkit.py"
Cohesion: 0.11
Nodes (32): export(), add_mesh(), assemble(), bake_ao(), lathe(), mark(), panel(), _select() (+24 more)

### Community 8 - "updates"
Cohesion: 0.22
Nodes (8): prefix, interval, updates, commit-message, directory, package-ecosystem, schedule, version

### Community 9 - "Architecture documents"
Cohesion: 0.33
Nodes (5): Architecture documents, Diagrams, Read first, Review, What a design must answer

### Community 10 - "pull_request_template.md"
Cohesion: 0.40
Nodes (4): Impact, Release notes, What, Why

### Community 12 - "ci.yml"
Cohesion: 0.06
Nodes (32): concurrency, cancel-in-progress, group, name, on, pull_request, push, permissions (+24 more)

### Community 26 - "scenery_models.py"
Cohesion: 0.15
Nodes (8): box(), cylinder(), flesh(), leaf(), round_tower(), slab_tower(), stepped_tower(), tree()

### Community 27 - "steps"
Cohesion: 0.12
Nodes (14): description, name, runs, steps, using, run, shell, uses (+6 more)

### Community 29 - "steps"
Cohesion: 0.22
Nodes (9): GH_TOKEN, steps, env, name, run, uses, with, persist-credentials (+1 more)

## Knowledge Gaps
- **1 isolated node(s):** `XDG_CONFIG_HOME`
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 183 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **15 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `release` connect `ci.yml` to `steps`?**
  _High betweenness centrality (0.011) - this node is a cross-community bridge._
- **What connects `XDG_CONFIG_HOME` to the rest of the system?**
  _1 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `README.md` be split into smaller, more focused modules?**
  _Cohesion score 0.0463768115942029 - nodes in this community are weakly interconnected._
- **Why does `jobs` connect `steps` to `ci.yml`?**
  _High betweenness centrality (0.010) - this node is a cross-community bridge._
- **Should `pr.yml` be split into smaller, more focused modules?**
  _Cohesion score 0.09090909090909091 - nodes in this community are weakly interconnected._
- **Should `Releasing` be split into smaller, more focused modules?**
  _Cohesion score 0.1 - nodes in this community are weakly interconnected._
- **Should `NNNN. Short title` be split into smaller, more focused modules?**
  _Cohesion score 0.125 - nodes in this community are weakly interconnected._