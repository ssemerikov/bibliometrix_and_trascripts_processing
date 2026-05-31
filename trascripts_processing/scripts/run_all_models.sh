#!/bin/bash
# Round-1 open coding over T1-T7 across multiple OpenRouter free models,
# with up to N retry passes using --skip-existing so transient 429s from
# upstream providers (Venice, etc.) self-heal across attempts.
#
# OpenRouter free tier ≈ 50 req/day total. Each pass = up to 7×N_MODELS req.
# We do 3 passes so transient rate-limits get filled on the second/third.

set +e

# 7 diverse free models with text output and ≥130k context window.
# Excluded the heavily-loaded ones (qwen3-next-80b, llama-3.3-70b)
# that returned 429 during the probe.
MODELS=(
    "minimax/minimax-m2.5:free"
    "openai/gpt-oss-20b:free"
    "openai/gpt-oss-120b:free"
    "z-ai/glm-4.5-air:free"
    "google/gemma-4-31b-it:free"
    "google/gemma-4-26b-a4b-it:free"
    "nvidia/nemotron-3-super-120b-a12b:free"
)

cd "$(dirname "$0")/.."
mkdir -p data/coding/logs

PASSES=${PASSES:-3}

for pass in $(seq 1 "$PASSES"); do
    echo ""
    echo "#################################################################"
    echo "## PASS $pass / $PASSES at $(date -u +%H:%M:%SZ)"
    echo "#################################################################"

    for model in "${MODELS[@]}"; do
        safe="${model//:/_}"
        safe="${safe//\//_}"
        log="data/coding/logs/${safe}_pass${pass}.log"

        echo ""
        echo "================================================================="
        echo "== pass $pass / $model  ($(date -u +%H:%M:%SZ))"
        echo "================================================================="

        python3 scripts/run_coding_round1.py \
            --provider openrouter --model "$model" --skip-existing 2>&1 | tee "$log"
        # Inter-model pause to avoid back-to-back upstream rate limits.
        sleep 5
    done
done

echo ""
echo "All passes done at $(date -u +%H:%M:%SZ)"
echo "Run: python3 scripts/summarize_round1.py to view coverage matrix"
