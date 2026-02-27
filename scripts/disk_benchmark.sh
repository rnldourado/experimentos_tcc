#!/bin/bash

TEST_FILE="fio_test_file"
FILE_SIZE="5G"         
RUNTIME=60              
ITERATIONS=30
SLEEP_INTERVAL=20
OUTPUT_FILE="disk_results_$(date +%Y%m%d_%H%M%S).csv"

echo "test,iteration,iops,bandwidth_MBps,latency_ms" > "$OUTPUT_FILE"


run_test () {

  TEST_NAME=$1
  RW_MODE=$2
  BS=$3
  IODEPTH=$4

  for ((i=1; i<=ITERATIONS; i++))
  do
    echo "Rodando $TEST_NAME - Iteração $i"

    # Limpar cache
    sudo sync
    echo 3 | sudo tee /proc/sys/vm/drop_caches > /dev/null

    RESULT=$(fio --name=$TEST_NAME \
      --filename=$TEST_FILE \
      --size=$FILE_SIZE \
      --bs=$BS \
      --rw=$RW_MODE \
      --iodepth=$IODEPTH \
      --runtime=$RUNTIME \
      --time_based \
      --direct=1 \
      --group_reporting)

    IOPS=$(echo "$RESULT" | grep -oP 'IOPS=\K[0-9\.]+[kMG]*')
    BW=$(echo "$RESULT" | grep -oP 'BW=\K[0-9\.]+(?=[KMG]iB/s)')
    UNIT=$(echo "$RESULT" | grep -oP 'BW=[0-9\.]+\K[KMG]iB/s')
    
    if [[ "$UNIT" == "KiB/s" ]]; then
        BW=$(echo "$BW / 1024" | bc -l)
    elif [[ "$UNIT" == "GiB/s" ]]; then
        BW=$(echo "$BW * 1024" | bc -l)
    fi

    LAT=$(echo "$RESULT" | grep -oP 'avg=\K[0-9\.]+' | head -n 1)

    echo "$TEST_NAME,$i,$IOPS,$BW,$LAT" >> "$OUTPUT_FILE"

    if [ "$i" -lt "$ITERATIONS" ]; then
      sleep $SLEEP_INTERVAL
    fi
  done
}

run_test "seq_read" "read" "1M" 16
run_test "seq_write" "write" "1M" 16
run_test "rand_read" "randread" "4k" 32
run_test "rand_write" "randwrite" "4k" 32

echo "Benchmark finalizado."
echo "Resultados salvos em: $OUTPUT_FILE"
