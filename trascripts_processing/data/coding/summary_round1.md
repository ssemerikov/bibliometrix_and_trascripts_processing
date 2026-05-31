# Coding round 1 — cross-model summary

## Per-model overview

| Provider | Model | OK/Err/Miss | Σ codes | Σ latency (s) | Σ tokens |
|---|---|---|---|---|---|
| claude | `haiku-4.5` | 7/0/0 | 150 | 0.0 | 0 |
| claude | `opus-4.7` | 7/0/0 | 223 | 0.0 | 0 |
| claude | `sonnet-4.6` | 7/0/0 | 132 | 0.0 | 0 |
| ollama | `deepseek-v4-flash_cloud` | 0/7/0 | 0 | 0.0 | 0 |
| ollama | `deepseek-v4-pro_cloud` | 0/7/0 | 0 | 0.0 | 0 |
| ollama | `gemma4_31b-cloud` | 7/0/0 | 154 | 58.4 | 20088 |
| ollama | `glm-4.7_cloud` | 0/7/0 | 0 | 0.0 | 0 |
| ollama | `glm-5.1_cloud` | 0/7/0 | 0 | 0.0 | 0 |
| ollama | `kimi-k2.6_cloud` | 0/7/0 | 0 | 0.0 | 0 |
| ollama | `minimax-m2.7_cloud` | 7/0/0 | 174 | 86.9 | 16158 |
| ollama | `qwen3-coder-next_cloud` | 7/0/0 | 178 | 34.7 | 8808 |
| ollama | `qwen3.5_397b-cloud` | 0/7/0 | 0 | 0.0 | 0 |
| openrouter | `google_gemma-4-26b-a4b-it_free` | 0/7/0 | 0 | 0.0 | 0 |
| openrouter | `google_gemma-4-31b-it_free` | 0/7/0 | 0 | 0.0 | 0 |
| openrouter | `minimax_minimax-m2.5_free` | 4/3/0 | 100 | 116.2 | 5570 |
| openrouter | `nvidia_nemotron-3-super-120b-a12b_free` | 0/7/0 | 0 | 0.0 | 0 |
| openrouter | `openai_gpt-oss-120b_free` | 7/0/0 | 152 | 825.1 | 36586 |
| openrouter | `openai_gpt-oss-20b_free` | 4/3/0 | 88 | 106.0 | 9296 |
| openrouter | `z-ai_glm-4.5-air_free` | 2/5/0 | 63 | 0.0 | 0 |

## Codes per informant per model

| Model | T1 | T2 | T3 | T4 | T5 | T6 | T7 | Σ |
|---|---|---|---|---|---|---|---|---|
| `haiku-4.5` | 16 | 22 | 20 | 13 | 22 | 24 | 33 | **150** |
| `opus-4.7` | 22 | 37 | 40 | 23 | 37 | 28 | 36 | **223** |
| `sonnet-4.6` | 17 | 23 | 22 | 12 | 21 | 17 | 20 | **132** |
| `deepseek-v4-flash_cloud` | err | err | err | err | err | err | err | **0** |
| `deepseek-v4-pro_cloud` | err | err | err | err | err | err | err | **0** |
| `gemma4_31b-cloud` | 18 | 22 | 21 | 17 | 29 | 25 | 22 | **154** |
| `glm-4.7_cloud` | err | err | err | err | err | err | err | **0** |
| `glm-5.1_cloud` | err | err | err | err | err | err | err | **0** |
| `kimi-k2.6_cloud` | err | err | err | err | err | err | err | **0** |
| `minimax-m2.7_cloud` | 16 | 33 | 35 | 18 | 29 | 19 | 24 | **174** |
| `qwen3-coder-next_cloud` | 18 | 37 | 27 | 15 | 28 | 24 | 29 | **178** |
| `qwen3.5_397b-cloud` | err | err | err | err | err | err | err | **0** |
| `google_gemma-4-26b-a4b-it_free` | err | err | err | err | err | err | err | **0** |
| `google_gemma-4-31b-it_free` | err | err | err | err | err | err | err | **0** |
| `minimax_minimax-m2.5_free` | 18 | err | 45 | 16 | err | 21 | err | **100** |
| `nvidia_nemotron-3-super-120b-a12b_free` | err | err | err | err | err | err | err | **0** |
| `openai_gpt-oss-120b_free` | 17 | 32 | 26 | 18 | 22 | 15 | 22 | **152** |
| `openai_gpt-oss-20b_free` | 20 | err | 22 | err | 21 | err | 25 | **88** |
| `z-ai_glm-4.5-air_free` | 31 | err | err | err | 32 | err | err | **63** |
