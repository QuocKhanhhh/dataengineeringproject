from log import log
from retry import RetryOnException as retry
from proxypool import RedisProxyPoolClient
from rss_news import (
    NewsProducer,
    NewsExporter,
    NewsValidator
)

from airflow.models.baseoperator import BaseOperator



class RSSNewsOperator(BaseOperator):

    # bỏ @apply_defaults
    def __init__(
            self,
            validator_config,
            rss_feed,
            language,
            redis_config,
            redis_key,
            bootstrap_servers,
            topic,
            *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.validator_config = validator_config
        self.rss_feed = rss_feed
        self.language = language
        self.redis_config = redis_config
        self.redis_key = redis_key
        self.bootstrap_servers = bootstrap_servers
        self.topic = topic

    @retry(5)
    def execute(self, context):
        validator = NewsValidator(self.validator_config)
        producer = NewsProducer(self.rss_feed, self.language)
        redis = RedisProxyPoolClient(self.redis_key, self.redis_config)

        with RedisProxyPoolClient(self.redis_key, self.redis_config) as redis_client:
            with NewsExporter(self.bootstrap_servers) as exporter:
                proxy = redis_client.get_proxy()
                self.log.info(f"Using proxy: {proxy}")
                
                try:
                    # Bắt đầu cào dữ liệu
                    news_found = False
                    for news in producer.get_news_stream(proxy):
                        news_found = True
                        self.log.info(f"Processing: {news.title}")
                        validator.validate_news(news)
                        exporter.export_news_to_broker(
                            self.topic,
                            news.as_dict()
                        )
                    
                    if not news_found:
                        self.log.warning("No news found in this RSS feed.")

                except Exception as err:
                    # Nếu lỗi do kết nối, xóa proxy hỏng khỏi danh sách
                    self.log.error(f"Scraping failed: {err}")
                    redis_client.lpop_proxy()
                    raise err
