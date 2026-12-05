# Spark oficial + runtime de Apache Iceberg (verificado por SHA-1 contra Maven Central)
FROM spark:4.1.4-scala2.13-java21-python3-ubuntu

USER root
ADD https://repo1.maven.org/maven2/org/apache/iceberg/iceberg-spark-runtime-4.1_2.13/1.12.0/iceberg-spark-runtime-4.1_2.13-1.12.0.jar /opt/spark/jars/
RUN echo "9e395e373a9a99643bf413ca1f74fa0c034887b4  /opt/spark/jars/iceberg-spark-runtime-4.1_2.13-1.12.0.jar" | sha1sum -c -

USER spark
