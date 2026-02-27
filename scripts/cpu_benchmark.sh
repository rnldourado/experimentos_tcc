#!/bin/bash

THREADS=2
TIME=60
MAX_PRIME=20000
ITERATIONS=30
SLEEP_INTERVAL=30
OUTPUT_FILE="cpu_results_$(date +%Y%m%d_%H%M%S).csv"

echo "iteration,events_per_second,total_time,total_events" > "$OUTPUT_FILE"

echo "Resultados serão salvos em $OUTPUT_FILE"

for ((i=1; i<=ITERATIONS; i++))
do
    echo "Rodando iteração $i"

    RESULT=$(sysbench cpu \
        --cpu-max-prime=$MAX_PRIME \
        --threads=$THREADS \
        --time=$TIME run)

    EVENTS_PER_SEC=$(echo "$RESULT" | grep "events per second" | awk '{print $4}')
    TOTAL_TIME=$(echo "$RESULT" | grep "total time:" | awk '{print $3}' | sed 's/s//')
    TOTAL_EVENTS=$(echo "$RESULT" | grep "total number of events:" | awk '{print $5}')

    echo "$i,$EVENTS_PER_SEC,$TOTAL_TIME,$TOTAL_EVENTS" >> "$OUTPUT_FILE"

    echo "Iteração $i concluída."
    
    if [ "$i" -lt "$ITERATIONS" ]; then
        echo "Aguardando $SLEEP_INTERVAL segundos..."
        sleep $SLEEP_INTERVAL
    fi

done

echo "Arquivo gerado: $OUTPUT_FILE"
