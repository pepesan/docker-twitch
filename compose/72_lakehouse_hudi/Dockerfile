# Spark oficial 4.1.4 (Java 21) + Apache Hudi (bundle para Spark 4.1) + cliente S3A para escribir en Garage.
# Todos los jars verificados por SHA-1 contra Maven Central.
FROM spark:4.1.4-scala2.13-java21-python3-ubuntu

USER root
ADD https://repo1.maven.org/maven2/org/apache/hudi/hudi-spark4.1-bundle_2.13/1.2.1/hudi-spark4.1-bundle_2.13-1.2.1.jar /opt/spark/jars/
RUN echo "90d03303ca994bdae82f91136d8c149e8df26b68  /opt/spark/jars/hudi-spark4.1-bundle_2.13-1.2.1.jar" | sha1sum -c -

# hadoop-aws 3.4.2 coincide con el Hadoop 3.4.2 que trae Spark 4.1.4
ADD https://repo1.maven.org/maven2/org/apache/hadoop/hadoop-aws/3.4.2/hadoop-aws-3.4.2.jar /opt/spark/jars/
RUN echo "16f9de6da5c7862241d55a13d34843404d0cbb88  /opt/spark/jars/hadoop-aws-3.4.2.jar" | sha1sum -c -
# bundle del AWS SDK v2 que declara hadoop-aws 3.4.2 (aws-java-sdk-v2.version = 2.29.52)
ADD https://repo1.maven.org/maven2/software/amazon/awssdk/bundle/2.29.52/bundle-2.29.52.jar /opt/spark/jars/
RUN echo "b63eb928c2ac13bde07746bcfe7fb38bbdb4b5c5  /opt/spark/jars/bundle-2.29.52.jar" | sha1sum -c -

# ADD deja los jars con permisos 600 de root; el usuario spark debe poder leerlos
RUN chmod 644 /opt/spark/jars/hadoop-aws-3.4.2.jar /opt/spark/jars/bundle-2.29.52.jar

USER spark
