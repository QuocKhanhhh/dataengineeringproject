from bs4 import BeautifulSoup
from dataclasses import dataclass, field
from parser import WebParser
from log import log


@dataclass
class ProxyRecord:
    ip_address: str
    port: int
    country_code: str
    country: str
    anonymity: str
    google: str
    https: str
    last_checked: str
    proxy: dict = field(init=False, default=None)

    def __post_init__(self):
        self.proxy = self.format_proxy()

    def format_proxy(self):
        protocol = "https" if self.https == "yes" else "http"
        url = f"{protocol}://{self.ip_address}:{self.port}"
        return {"http": url, "https": url}


@log
class ProxyPoolScraper:
    def __init__(self, url, bs_parser="lxml"):
        self.parser = WebParser(url)
        self.bs_parser = bs_parser

    def get_proxy_stream(self, limit):
        raw_records = self.extract_table_raw_records()
        count = 0
        for raw in raw_records:
            if count >= limit: break
            record_data = self._clear_up_record(raw)
            if len(record_data) >= 8:
                count += 1
                yield ProxyRecord(*record_data[:8])

    def extract_table_raw_records(self):
        content = self.parser.get_content()
        if content is None:
            self.logger.error("Không thể lấy nội dung từ nguồn proxy.")
            return []
        
        soup = BeautifulSoup(content, self.bs_parser)
        table = soup.find("table", class_="table") or soup.find("table")
        
        if not table:
            self.logger.error("Không tìm thấy bảng proxy trên trang web.")
            return []

        return table.find("tbody").find_all("tr")

    def _clear_up_record(self, raw_record):
        return [
            val.text for val
            in raw_record.find_all("td")
        ]
