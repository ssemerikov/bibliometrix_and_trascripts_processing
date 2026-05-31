"""Benchmark harness for chapter 3.2--3.3.

Modules:
  - auto_metrics.py — Jaccard agreement metrics for multi-model thematic coding
  - expert_form.py — 5-point rubric form for expert evaluators (implemented)
  - arena.py — pairwise comparison + Bradley-Terry / Elo aggregation (implemented)

auto_metrics is the primary tool for the accessibility/performance benchmark.
arena.py and expert_form.py provide the infrastructure for the full expert
arena evaluation planned post-defence; a proxy analysis using inter-model
Jaccard from round-1 coding serves as the preliminary substitute.
"""
