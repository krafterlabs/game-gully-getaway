# Graph Report - game-pothole-escaper  (2026-12-24)

## Corpus Check
- 41 files · ~16,731 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 170 file(s) not represented in the graph (top: .import 73, .glb 36, .uid 15)
- WARNING: 170 of 249 files seen (68%) have no supported extractor and are missing from this graph entirely. It may look complete while representing only part of the codebase.

## Summary
- 266 nodes · 423 edges · 26 communities (12 shown, 14 thin omitted)
- Extraction: 94% EXTRACTED · 6% INFERRED · 0% AMBIGUOUS · INFERRED: 27 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `59cbc222`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- make_models.py
- README.md
- make_media.py
- ci.yml
- pr.yml
- android.yml
- NNNN. Short title
- with
- updates
- Architecture documents
- pull_request_template.md
- Architecture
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

## God Nodes (most connected - your core abstractions)
1. `mat()` - 32 edges
2. `box()` - 27 edges
3. `cyl()` - 26 edges
4. `ball()` - 14 edges
5. `sounds()` - 11 edges
6. `ring()` - 10 edges
7. `wheel()` - 9 edges
8. `t()` - 8 edges
9. `music()` - 8 edges
10. `suv()` - 8 edges

## Surprising Connections (you probably didn't know these)
- None detected - all connections are within the same source files.

## Import Cycles
- None detected.

## Communities (26 total, 14 thin omitted)

### Community 0 - "make_models.py"
Cohesion: 0.14
Nodes (44): arch(), ball(), barricade(), bike(), billboard(), bolt_shape(), bouncer(), box() (+36 more)

### Community 1 - "README.md"
Cohesion: 0.07
Nodes (22): Git, Contributing, Branches, Commits, Development strategy, Releases and versioning, Review and merge, Gaddha Rush privacy policy (draft) (+14 more)

### Community 2 - "make_media.py"
Cohesion: 0.22
Nodes (17): art(), engine(), fbm(), horn(), house_ad(), mix(), music(), noise() (+9 more)

### Community 3 - "ci.yml"
Cohesion: 0.09
Nodes (21): runs-on, steps, timeout-minutes, concurrency, cancel-in-progress, group, jobs, ci (+13 more)

### Community 4 - "pr.yml"
Cohesion: 0.09
Nodes (21): runs-on, steps, timeout-minutes, PR_AUTHOR, PR_BODY, PR_TITLE, jobs, conventions (+13 more)

### Community 5 - "android.yml"
Cohesion: 0.11
Nodes (16): concurrency, cancel-in-progress, group, env, GODOT_VERSION, name, on, pull_request (+8 more)

### Community 6 - "NNNN. Short title"
Cohesion: 0.12
Nodes (12): Alternatives considered, Consequences, Context, Decision, NNNN. Short title, 0001. Record decisions, 0002. Godot 4.8 with generated assets, Alternatives considered (+4 more)

### Community 7 - "with"
Cohesion: 0.13
Nodes (15): runs-on, steps, timeout-minutes, jobs, apk, name, run, uses (+7 more)

### Community 8 - "updates"
Cohesion: 0.22
Nodes (8): prefix, interval, updates, commit-message, directory, package-ecosystem, schedule, version

### Community 9 - "Architecture documents"
Cohesion: 0.33
Nodes (5): Architecture documents, Diagrams, Read first, Review, What a design must answer

### Community 10 - "pull_request_template.md"
Cohesion: 0.40
Nodes (4): Impact, Release notes, What, Why

### Community 12 - "Architecture"
Cohesion: 0.17
Nodes (10): Before you finish, Code map, Gaddha Rush, Rules, Architecture, Domain model, Folder tree layout, High-level design (+2 more)

## Knowledge Gaps
- **1 isolated node(s):** `XDG_CONFIG_HOME`
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 129 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **14 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `jobs` connect `with` to `android.yml`?**
  _High betweenness centrality (0.008) - this node is a cross-community bridge._
- **What connects `XDG_CONFIG_HOME` to the rest of the system?**
  _1 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `make_models.py` be split into smaller, more focused modules?**
  _Cohesion score 0.14352941176470588 - nodes in this community are weakly interconnected._
- **Should `README.md` be split into smaller, more focused modules?**
  _Cohesion score 0.06881720430107527 - nodes in this community are weakly interconnected._
- **Should `ci.yml` be split into smaller, more focused modules?**
  _Cohesion score 0.08695652173913043 - nodes in this community are weakly interconnected._
- **Should `pr.yml` be split into smaller, more focused modules?**
  _Cohesion score 0.09090909090909091 - nodes in this community are weakly interconnected._
- **Should `android.yml` be split into smaller, more focused modules?**
  _Cohesion score 0.10526315789473684 - nodes in this community are weakly interconnected._