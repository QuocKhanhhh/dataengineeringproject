import json
from concurrent.futures import ThreadPoolExecutor
from retry import RetryOnException as retry
from proxypool import (
    ProxyPoolValidator,
    ProxyPoolScraper,
    RedisProxyPoolClient
)

from airflow.models.baseoperator import BaseOperator


class ProxyPoolOperator(BaseOperator):

    # bỏ @apply_defaults
    def __init__(
            self,
            proxy_webpage,
            number_of_proxies,
            testing_url,
            max_workers,
            redis_config,
            redis_key,
            *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.proxy_webpage = proxy_webpage
        self.testing_url = testing_url
        self.number_of_proxies = number_of_proxies
        self.max_workers = max_workers
        self.redis_config = redis_config
        self.redis_key = redis_key

    
    def execute(self, context):
        self.log.info(f"Fetching proxies from: {self.proxy_webpage}")
        proxy_scraper = ProxyPoolScraper(self.proxy_webpage)
        proxy_validator = ProxyPoolValidator(self.testing_url)
        
        # Lấy danh sách proxy thô
        proxy_stream = list(proxy_scraper.get_proxy_stream(self.number_of_proxies))
        
        if not proxy_stream:
            raise ValueError(f"Không thể lấy dữ liệu từ {self.proxy_webpage}")
        self.log.info(f"Validating {len(proxy_stream)} proxies...")
        with ThreadPoolExecutor(max_workers=self.max_workers) as executor:
            results = list(executor.map(proxy_validator.validate_proxy, proxy_stream))
            
        valid_proxies = [r for r in results if r.is_valid]
        if not valid_proxies:
            raise ValueError("Không tìm thấy proxy nào còn sống sau khi validate.")
        valid_proxies.sort(key=lambda x: x.health, reverse=True)
        

        with RedisProxyPoolClient(self.redis_key, self.redis_config) as client:
            proxy_data = [json.dumps(p.proxy) for p in valid_proxies[:10]]
            client.override_proxies(proxy_data)