# Spark oficial 4.2.0 (Java 25) + Delta Lake 4.4.0 + cliente S3A para escribir el warehouse en Garage.
# Todos los jars verificados por SHA-1 contra Maven Central.
# hadoop-aws 3.5.0 coincide con el Hadoop 3.5.0 que trae Spark 4.2.0.
FROM spark:4.2.0-scala2.13-java25-python3-ubuntu

USER root
ADD https://repo1.maven.org/maven2/io/delta/delta-spark_2.13/4.4.0/delta-spark_2.13-4.4.0.jar /opt/spark/jars/
ADD https://repo1.maven.org/maven2/io/delta/delta-storage/4.4.0/delta-storage-4.4.0.jar /opt/spark/jars/
RUN echo "c2ab26421b8de44a2161b5e0b7da7954049f1ca1  /opt/spark/jars/delta-spark_2.13-4.4.0.jar" | sha1sum -c - \
 && echo "a068e489ce20d7f79bc4ca2d3392f12adbb69ddd  /opt/spark/jars/delta-storage-4.4.0.jar" | sha1sum -c -

ADD https://repo1.maven.org/maven2/org/apache/hadoop/hadoop-aws/3.5.0/hadoop-aws-3.5.0.jar /opt/spark/jars/
RUN echo "9e594525d264c0db653c7f68da98b245f7d61ea5  /opt/spark/jars/hadoop-aws-3.5.0.jar" | sha1sum -c -
# bundle del AWS SDK v2 que declara hadoop-aws 3.5.0 (aws-java-sdk-v2.version = 2.35.4)
ADD https://repo1.maven.org/maven2/software/amazon/awssdk/bundle/2.35.4/bundle-2.35.4.jar /opt/spark/jars/
RUN echo "7252265e3970b214708e68a8b74a8fa8c875af1e  /opt/spark/jars/bundle-2.35.4.jar" | sha1sum -c -

# hadoop-aws 3.5.0 necesita también analyticsaccelerator-s3 (versión fijada por hadoop-project 3.5.0)
ADD https://repo1.maven.org/maven2/software/amazon/s3/analyticsaccelerator/analyticsaccelerator-s3/1.3.1/analyticsaccelerator-s3-1.3.1.jar /opt/spark/jars/
RUN echo "6c9bd0f6c440c9a78e82d272f5f0252d942419f6  /opt/spark/jars/analyticsaccelerator-s3-1.3.1.jar" | sha1sum -c -

# ADD deja los jars con permisos 600 de root; el usuario spark debe poder leerlos
RUN chmod 644 /opt/spark/jars/hadoop-aws-3.5.0.jar /opt/spark/jars/bundle-2.35.4.jar /opt/spark/jars/analyticsaccelerator-s3-1.3.1.jar

USER spark
