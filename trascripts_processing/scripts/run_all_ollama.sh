#!/bin/bash
# Round-1 open coding over T1-T7 across the 9 Ollama Cloud models,
# with up to N retry passes using --skip-existing.
#
# Runs independently of the OpenRouter sweep — uses separate rate-limit pool.

set +e

MODELS=(
    "gemma4:31b-cloud"
    "qwen3.5:397b-cloud"
    "kimi-k2.6:cloud"
    "minimax-m2.7:cloud"
    "glm-5.1:cloud"
    "glm-4.7:cloud"
    "deepseek-v4-flash:cloud"
    "deepseek-v4-pro:cloud"
    "qwen3-coder-next:cloud"
)

cd "$(dirname "$0")/.."
mkdir -p data/coding/logs

PASSES=${PASSES:-3}

for pass in $(seq 1 "$PASSES"); do
    echo ""
    echo "#################################################################"
    echo "## OLLAMA PASS $pass / $PASSES at $(date -u +%H:%M:%SZ)"
    echo "#################################################################"

    for model in "${MODELS[@]}"; do
        safe="${model//:/_}"
        safe="${safe//\//_}"
        log="data/coding/logs/ollama_${safe}_pass${pass}.log"

        echo ""
        echo "================================================================="
        echo "== OLLAMA pass $pass / $model  ($(date -u +%H:%M:%SZ))"
        echo "================================================================="

        python3 scripts/run_coding_round1.py \
            --provider ollama --model "$model" --skip-existing 2>&1 | tee "$log"
        sleep 5
    done
done

echo ""
echo "All OLLAMA passes done at $(date -u +%H:%M:%SZ)"
