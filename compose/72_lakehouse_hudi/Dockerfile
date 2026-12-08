# Spark oficial + Apache Hudi (bundle para Spark 4.1, verificado por SHA-1 contra Maven Central)
FROM spark:4.1.4-scala2.13-java21-python3-ubuntu

USER root
ADD https://repo1.maven.org/maven2/org/apache/hudi/hudi-spark4.1-bundle_2.13/1.2.1/hudi-spark4.1-bundle_2.13-1.2.1.jar /opt/spark/jars/
RUN echo "90d03303ca994bdae82f91136d8c149e8df26b68  /opt/spark/jars/hudi-spark4.1-bundle_2.13-1.2.1.jar" | sha1sum -c -

USER spark
