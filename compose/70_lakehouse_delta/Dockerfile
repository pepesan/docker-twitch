# Spark oficial 4.2.0 (Java 25) + Delta Lake 4.4.0 (verificados por SHA-1 contra Maven Central)
FROM spark:4.2.0-scala2.13-java25-python3-ubuntu

USER root
ADD https://repo1.maven.org/maven2/io/delta/delta-spark_2.13/4.4.0/delta-spark_2.13-4.4.0.jar /opt/spark/jars/
ADD https://repo1.maven.org/maven2/io/delta/delta-storage/4.4.0/delta-storage-4.4.0.jar /opt/spark/jars/
RUN echo "c2ab26421b8de44a2161b5e0b7da7954049f1ca1  /opt/spark/jars/delta-spark_2.13-4.4.0.jar" | sha1sum -c - \
 && echo "a068e489ce20d7f79bc4ca2d3392f12adbb69ddd  /opt/spark/jars/delta-storage-4.4.0.jar" | sha1sum -c -

USER spark
