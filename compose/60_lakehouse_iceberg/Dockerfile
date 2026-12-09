# Spark oficial + runtime de Apache Iceberg + cliente S3A para escribir el warehouse en Garage
# (todos los jars verificados por SHA-1; mismos jars que el ejemplo 69)
FROM spark:4.1.4-scala2.13-java21-python3-ubuntu

USER root
ADD https://repo1.maven.org/maven2/org/apache/iceberg/iceberg-spark-runtime-4.1_2.13/1.12.0/iceberg-spark-runtime-4.1_2.13-1.12.0.jar /opt/spark/jars/
RUN echo "9e395e373a9a99643bf413ca1f74fa0c034887b4  /opt/spark/jars/iceberg-spark-runtime-4.1_2.13-1.12.0.jar" | sha1sum -c -

# hadoop-aws 3.4.2 coincide con el Hadoop 3.4.2 que trae Spark 4.1.4
ADD https://repo1.maven.org/maven2/org/apache/hadoop/hadoop-aws/3.4.2/hadoop-aws-3.4.2.jar /opt/spark/jars/
RUN echo "16f9de6da5c7862241d55a13d34843404d0cbb88  /opt/spark/jars/hadoop-aws-3.4.2.jar" | sha1sum -c -
# bundle del AWS SDK v2 que declara hadoop-aws 3.4.2 (aws-java-sdk-v2.version = 2.29.52)
ADD https://repo1.maven.org/maven2/software/amazon/awssdk/bundle/2.29.52/bundle-2.29.52.jar /opt/spark/jars/
RUN echo "b63eb928c2ac13bde07746bcfe7fb38bbdb4b5c5  /opt/spark/jars/bundle-2.29.52.jar" | sha1sum -c -

# ADD deja los jars con permisos 600 de root; el usuario spark debe poder leerlos
RUN chmod 644 /opt/spark/jars/hadoop-aws-3.4.2.jar /opt/spark/jars/bundle-2.29.52.jar

USER spark
