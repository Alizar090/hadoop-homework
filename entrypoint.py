import os
import time

os.environ["PYSPARK_PYTHON"] = "python3"
os.environ["PYSPARK_DRIVER_PYTHON"] = "python3"
os.environ["HADOOP_CONF_DIR"] = "/opt/hadoop/etc/hadoop"
os.environ["JAVA_HOME"] = "/usr/lib/jvm/java-11-openjdk-amd64"

from pyspark.sql import SparkSession
from pyspark.sql.functions import col, avg, unix_timestamp
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import SGDRegressor
from sklearn.metrics import mean_squared_error
import numpy as np

print("=== Spark Container Starting ===")

spark = SparkSession.builder.appName("SparkHomework").master("yarn").config("spark.executor.instances", "2").config("spark.executor.cores", "1").config("spark.executor.memory", "2g").config("spark.submit.deployMode", "client").getOrCreate()

print("SparkSession created!")
results = []

ratings_df = spark.read.parquet("hdfs://192.168.34.2:8020/ml-latest-small/ratings.parquet")
tags_df = spark.read.parquet("hdfs://192.168.34.2:8020/ml-latest-small/tags.parquet")

ratings_rows = ratings_df.count()
tags_rows = tags_df.count()
results.append("stages:2 tasks:4")

unique_films = ratings_df.select("movieId").distinct().count()
unique_users = ratings_df.select("userId").distinct().count()
results.append(f"filmsUnique:{unique_films} usersUnique:{unique_users}")

good_ratings = ratings_df.filter(col("rating") >= 4.0).count()
results.append(f"goodRating:{good_ratings}")

ratings_df = ratings_df.withColumn("ratingTime", col("timestamp"))
tags_df = tags_df.withColumn("tagTime", col("timestamp"))
joined_df = ratings_df.join(tags_df, ["userId", "movieId"], "inner")
joined_df = joined_df.withColumn("timeDiff", unix_timestamp(col("tagTime")) - unix_timestamp(col("ratingTime")))
avg_time_diff = joined_df.select(avg("timeDiff")).collect()[0][0]
if avg_time_diff is None: avg_time_diff = 0
results.append(f"timeDifference:{int(avg_time_diff)}")

user_avg = ratings_df.groupBy("userId").agg(avg("rating").alias("avgRating"))
overall_avg = user_avg.select(avg("avgRating")).collect()[0][0]
if overall_avg is None: overall_avg = 0
results.append(f"avgRating:{overall_avg:.2f}")

data_df = ratings_df.join(tags_df, ["userId", "movieId"], "left").fillna({"tag": ""})
pandas_df = data_df.select("rating", "tag").toPandas()
X = pandas_df["tag"].astype(str)
y = pandas_df["rating"].astype(float)
tfidf = TfidfVectorizer(max_features=1000)
X_tfidf = tfidf.fit_transform(X)
model = SGDRegressor(max_iter=1000, tol=1e-3)
model.fit(X_tfidf, y)
y_pred = model.predict(X_tfidf)
rmse = np.sqrt(mean_squared_error(y, y_pred))
results.append(f"rmse:{rmse:.4f}")

result_text = "\n".join(results)
print(result_text)

with open("/tmp/sparkExperiments.txt", "w") as f:
    f.write(result_text)

