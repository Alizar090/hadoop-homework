FROM python:3.9-slim

ENV DEBIAN_FRONTEND=noninteractive
ENV HADOOP_VERSION=3.3.6
ENV JAVA_HOME=/usr/lib/jvm/java-11-openjdk-amd64
ENV HADOOP_CONF_DIR=/opt/hadoop/etc/hadoop

RUN apt-get update && apt-get install -y openjdk-11-jdk-headless wget curl && rm -rf /var/lib/apt/lists/*

RUN pip install --no-cache-dir pyspark==3.4.1 pandas scikit-learn

RUN wget -q https://archive.apache.org/dist/hadoop/common/hadoop-${HADOOP_VERSION}/hadoop-${HADOOP_VERSION}.tar.gz && tar -xzf hadoop-${HADOOP_VERSION}.tar.gz -C /opt && mv /opt/hadoop-${HADOOP_VERSION} /opt/hadoop && rm hadoop-${HADOOP_VERSION}.tar.gz && rm -rf /opt/hadoop/share/doc /opt/hadoop/share/hadoop/yarn /opt/hadoop/share/hadoop/mapreduce

COPY core-site.xml ${HADOOP_CONF_DIR}/
COPY yarn-site.xml ${HADOOP_CONF_DIR}/
COPY mapred-site.xml ${HADOOP_CONF_DIR}/
COPY hdfs-site.xml ${HADOOP_CONF_DIR}/

COPY entrypoint.py /entrypoint.py
RUN chmod +x /entrypoint.py

ENTRYPOINT ["python3", "/entrypoint.py"]
