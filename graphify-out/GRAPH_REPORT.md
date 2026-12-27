# Graph Report - game-gully-getaway  (2026-12-27)

## Corpus Check
- 60 files · ~34,512 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 279 file(s) not represented in the graph (top: .import 149, .glb 43, .uid 27)
- WARNING: 279 of 456 files seen (61%) have no supported extractor and are missing from this graph entirely. It may look complete while representing only part of the codebase.

## Summary
- 474 nodes · 760 edges · 43 communities (26 shown, 17 thin omitted)
- Extraction: 97% EXTRACTED · 3% INFERRED · 0% AMBIGUOUS · INFERRED: 22 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `eb2e7e52`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- make_models.py
- README.md
- make_media.py
- steps
- pr.yml
- Changelog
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
- Roadmap and to-dos
- Game design
- Releasing
- Architecture
- Gully Getaway
- Gully Getaway
- 0002. Godot 4.8 with generated assets
- 0003. Trimmed Android engine
- 0004. In-app update
- Development strategy
- Security
- repository-settings.md
- TODO.md

## God Nodes (most connected - your core abstractions)
1. `mat()` - 25 edges
2. `tube()` - 18 edges
3. `box()` - 16 edges
4. `sounds()` - 15 edges
5. `cyl()` - 15 edges
6. `hatch()` - 15 edges
7. `shell()` - 14 edges
8. `lathe()` - 14 edges
9. `t()` - 12 edges
10. `rickshaw()` - 12 edges

## Surprising Connections (you probably didn't know these)
- `main()` --calls--> `rickshaw()`  [EXTRACTED]
  tools/make_logo.py → tools/vehicle_models.py
- `slab()` --calls--> `add_mesh()`  [EXTRACTED]
  tools/make_models.py → tools/modelkit.py
- `pine()` --calls--> `add_mesh()`  [EXTRACTED]
  tools/make_models.py → tools/modelkit.py
- `pothole()` --calls--> `add_mesh()`  [EXTRACTED]
  tools/make_models.py → tools/modelkit.py
- `pothole()` --calls--> `tube()`  [EXTRACTED]
  tools/make_models.py → tools/modelkit.py

## Import Cycles
- None detected.

## Communities (43 total, 17 thin omitted)

### Community 0 - "make_models.py"
Cohesion: 0.13
Nodes (36): arc(), arch(), ball(), barricade(), billboard(), bolt_shape(), box(), coin() (+28 more)

### Community 1 - "README.md"
Cohesion: 0.22
Nodes (3): Git, Contributing, Terms and privacy

### Community 2 - "make_media.py"
Cohesion: 0.12
Nodes (25): art(), backdrop(), bike_engine(), car_engine(), emblem(), engine(), fbm(), hero() (+17 more)

### Community 3 - "steps"
Cohesion: 0.15
Nodes (16): needs, runs-on, steps, timeout-minutes, runs-on, steps, timeout-minutes, jobs (+8 more)

### Community 4 - "pr.yml"
Cohesion: 0.09
Nodes (21): runs-on, steps, timeout-minutes, PR_AUTHOR, PR_BODY, PR_TITLE, jobs, conventions (+13 more)

### Community 5 - "Changelog"
Cohesion: 0.07
Nodes (29): [0.1.0], [0.2.0] - 2026-12-24, [0.3.0] - 2026-12-24, [0.4.0] - 2026-12-25, [0.5.0] - 2026-12-25, [0.6.0] - 2026-12-25, [0.6.1] - 2026-12-25, [0.7.0] - 2026-12-26 (+21 more)

### Community 6 - "NNNN. Short title"
Cohesion: 0.18
Nodes (7): Alternatives considered, Consequences, Context, Decision, NNNN. Short title, 0001. Record decisions, Architecture decisions

### Community 7 - "modelkit.py"
Cohesion: 0.10
Nodes (34): export(), add_mesh(), assemble(), bake_ao(), lathe(), mark(), panel(), round_off() (+26 more)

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
Cohesion: 0.05
Nodes (35): concurrency, cancel-in-progress, group, name, on, pull_request, push, permissions (+27 more)

### Community 26 - "scenery_models.py"
Cohesion: 0.13
Nodes (13): light(), main(), box(), broadleaf(), building(), cylinder(), gulmohar(), leaf() (+5 more)

### Community 27 - "steps"
Cohesion: 0.11
Nodes (16): description, name, runs, steps, using, run, shell, uses (+8 more)

### Community 29 - "steps"
Cohesion: 0.20
Nodes (10): GH_TOKEN, steps, env, if, name, run, uses, with (+2 more)

### Community 30 - "Roadmap and to-dos"
Cohesion: 0.13
Nodes (15): Day and night, Left open, Not doing, Owner decisions, Roadmap and to-dos, Screens (first priority), Sources, Speed and fairness (+7 more)

### Community 31 - "Game design"
Cohesion: 0.18
Nodes (11): A run, Coins and boosters, Controls, Game design, Hits, Principles, Progression, Score (+3 more)

### Community 32 - "Releasing"
Cohesion: 0.25
Nodes (8): Automatic, Engine, GitHub release, itch.io, Limits CI checks, Only you can do, Releasing, Signing key

### Community 33 - "Architecture"
Cohesion: 0.29
Nodes (7): Architecture, Domain model, Folder tree layout, Graphics, High-level design, Low-level design, Sequences

### Community 34 - "Gully Getaway"
Cohesion: 0.33
Nodes (6): Build, Gully Getaway, Play, Where things are, Why it is built this way, Work on it

### Community 35 - "Gully Getaway"
Cohesion: 0.40
Nodes (4): Before you finish, Code map, Gully Getaway, Rules

### Community 36 - "0002. Godot 4.8 with generated assets"
Cohesion: 0.40
Nodes (5): 0002. Godot 4.8 with generated assets, Alternatives considered, Consequences, Context, Decision

### Community 37 - "0003. Trimmed Android engine"
Cohesion: 0.40
Nodes (5): 0003. Trimmed Android engine, Alternatives considered, Consequences, Context, Decision

### Community 38 - "0004. In-app update"
Cohesion: 0.40
Nodes (5): 0004. In-app update, Alternatives considered, Consequences, Context, Decision

### Community 39 - "Development strategy"
Cohesion: 0.40
Nodes (5): Branches, Commits, Development strategy, Releases and versioning, Review and merge

### Community 40 - "Security"
Cohesion: 0.50
Nodes (3): Report a vulnerability, Rules, Security

## Knowledge Gaps
- **1 isolated node(s):** `XDG_CONFIG_HOME`
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 239 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **17 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Changelog` connect `Changelog` to `README.md`?**
  _High betweenness centrality (0.053) - this node is a cross-community bridge._
- **What connects `XDG_CONFIG_HOME` to the rest of the system?**
  _1 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `make_models.py` be split into smaller, more focused modules?**
  _Cohesion score 0.13107822410147993 - nodes in this community are weakly interconnected._
- **Should `make_media.py` be split into smaller, more focused modules?**
  _Cohesion score 0.11614401858304298 - nodes in this community are weakly interconnected._
- **Should `pr.yml` be split into smaller, more focused modules?**
  _Cohesion score 0.09090909090909091 - nodes in this community are weakly interconnected._
- **Should `Changelog` be split into smaller, more focused modules?**
  _Cohesion score 0.06896551724137931 - nodes in this community are weakly interconnected._
- **Should `modelkit.py` be split into smaller, more focused modules?**
  _Cohesion score 0.09993011879804332 - nodes in this community are weakly interconnected._