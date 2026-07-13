#!/bin/bash
set -e

echo "=== Hadoop Container Starting ==="

echo "Waiting for HDFS NameNode..."
until hdfs dfs -ls / >/dev/null 2>&1; do
    echo "HDFS not available yet, retrying in 5s..."
    sleep 5
done
echo "HDFS is available!"

echo "Waiting for YARN ResourceManager..."
until yarn node -list >/dev/null 2>&1; do
    echo "YARN not available yet, retrying in 5s..."
    sleep 5
done
echo "YARN is available!"

echo "Task 1: Creating /createme directory on HDFS..."
hdfs dfs -mkdir -p /createme
echo "✓ /createme created"

echo "Task 2: Deleting /delme directory on HDFS..."
hdfs dfs -rm -r -f /delme
echo "✓ /delme deleted"

echo "Task 3: Creating /nonnull.txt on HDFS..."
echo "This is some arbitrary content for the nonnull file." | hdfs dfs -put - /nonnull.txt
echo "✓ /nonnull.txt created"

echo "Task 4: Running WordCount MapReduce job on /shadow.txt..."
if ! hdfs dfs -test -e /shadow.txt; then
    echo "ERROR: /shadow.txt not found on HDFS!"
    exit 1
fi

hadoop jar ${HADOOP_HOME}/share/hadoop/mapreduce/hadoop-mapreduce-examples-${HADOOP_VERSION}.jar \
    wordcount /shadow.txt /wordcount_output
echo "✓ WordCount job completed"

echo "Task 5: Extracting 'Innsmouth' count..."
INNSMOUTH_COUNT=$(hdfs dfs -cat /wordcount_output/part-r-* | grep -i "^Innsmouth" | cut -f2)
if [ -z "$INNSMOUTH_COUNT" ]; then
    INNSMOUTH_COUNT="0"
fi
echo "Innsmouth count: $INNSMOUTH_COUNT"
echo "$INNSMOUTH_COUNT" | hdfs dfs -put -f - /whataboutinnsmouth.txt
echo "✓ /whataboutinnsmouth.txt created"

echo ""
echo "=== All tasks completed successfully! ==="

tail -f /dev/null
