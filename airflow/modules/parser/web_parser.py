import re
import random
from contextlib import closing
import requests
from log import log
import urllib3
from parser.random_headers_list import headers_list

urllib3.disable_warnings(urllib3.exceptions.InsecureRequestWarning)
@log
class WebParser:
    def __init__(self, website_url, rotate_header=True):
        self.url = website_url
        self.rotate_header = rotate_header

    def get_random_header(self):
        if self.rotate_header:
            return random.choice(headers_list)

    def get_content(self, timeout=30, proxies=None):
        headers = self.get_random_header()
        
        try:
            # Sửa từ get() đơn lẻ sang requests.get() để đồng nhất
            response = requests.get(
                self.url,
                headers=headers,
                timeout=timeout,
                proxies=proxies,
                verify=False  # Cần thiết khi dùng Proxy miễn phí hoặc SSL lỗi thời
            )
            
            if self.is_good_response(response):
                return response.content
            else:
                self.logger.warning(f"Bad response from {self.url}: Status {response.status_code}")
                return None
        except Exception as e:
            self.logger.error(f"Error fetching {self.url}: {str(e)}")
            return None
        
    @staticmethod
    def is_good_response(response):
        content_type = response.headers['Content-Type'].lower()
        return (
            response.status_code == 200
            and content_type is not None
            and ('html' in content_type or 'xml' in content_type or 'rss' in content_type)
        )

    def __str__(self):
        domain = re.sub("(http[s]?://|www.)", "", self.url)
        return f"WebParser of {domain.upper()}"