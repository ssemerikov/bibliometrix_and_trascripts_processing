# Cross-model agreement (round 1)

Models analysed: **10**

Informants present: **7**

Pairwise observations: **222**


## Per-informant mean Jaccard agreement

| Informant | quote-set Jaccard | theme-set Jaccard | n pairs |
|---|---:|---:|---:|
| T1 | 0.202 | 0.001 | 45 |
| T2 | 0.151 | 0.001 | 21 |
| T3 | 0.124 | 0.000 | 36 |
| T4 | 0.211 | 0.000 | 28 |
| T5 | 0.044 | 0.001 | 36 |
| T6 | 0.121 | 0.000 | 28 |
| T7 | 0.110 | 0.000 | 28 |

## Code consensus per informant

How many distinct quotes were selected by at least k models.

| Informant | k=1 | k=2 | k=3 | k≥4 |
|---|---:|---:|---:|---:|
| T1 | 93 | 35 | 23 | 16 |
| T2 | 130 | 32 | 19 | 13 |
| T3 | 135 | 57 | 34 | 18 |
| T4 | 62 | 27 | 20 | 11 |
| T5 | 186 | 39 | 10 | 4 |
| T6 | 100 | 42 | 16 | 10 |
| T7 | 132 | 42 | 21 | 9 |

## Top model pairs by mean quote-Jaccard (across all informants)

| Model A | Model B | mean quote-Jaccard | n informants |
|---|---|---:|---:|
| `ollama/qwen3-coder-next_cloud` | `openrouter/minimax_minimax-m2.5_free` | 0.314 | 4 |
| `ollama/minimax-m2.7_cloud` | `openrouter/minimax_minimax-m2.5_free` | 0.308 | 4 |
| `claude/opus-4.7` | `openrouter/minimax_minimax-m2.5_free` | 0.288 | 4 |
| `openrouter/minimax_minimax-m2.5_free` | `openrouter/openai_gpt-oss-20b_free` | 0.269 | 2 |
| `ollama/minimax-m2.7_cloud` | `ollama/qwen3-coder-next_cloud` | 0.244 | 7 |
| `claude/opus-4.7` | `ollama/minimax-m2.7_cloud` | 0.229 | 7 |
| `claude/opus-4.7` | `ollama/qwen3-coder-next_cloud` | 0.218 | 7 |
| `ollama/qwen3-coder-next_cloud` | `openrouter/openai_gpt-oss-20b_free` | 0.214 | 4 |
| `claude/opus-4.7` | `openrouter/openai_gpt-oss-20b_free` | 0.200 | 4 |
| `claude/opus-4.7` | `claude/sonnet-4.6` | 0.191 | 7 |
| `ollama/minimax-m2.7_cloud` | `openrouter/openai_gpt-oss-20b_free` | 0.180 | 4 |
| `claude/sonnet-4.6` | `ollama/minimax-m2.7_cloud` | 0.173 | 7 |
| `claude/sonnet-4.6` | `ollama/qwen3-coder-next_cloud` | 0.159 | 7 |
| `openrouter/openai_gpt-oss-120b_free` | `openrouter/openai_gpt-oss-20b_free` | 0.157 | 4 |
| `claude/opus-4.7` | `openrouter/openai_gpt-oss-120b_free` | 0.155 | 7 |

