import re
from dataclasses import dataclass
import atoma
from parser.web_parser import WebParser
from datetime import datetime

@dataclass(frozen=True)
class News:
    _id: str
    title: str
    link: str
    published: str
    description: str
    author: str
    language: str

    def as_dict(self):
        return {
            '_id': self._id,
            'title': self.title,
            'link': self.link,
            'published': self.published,
            'description': self.description,
            'author': self.author,
            'language': self.language
        }


class NewsProducer:
    def __init__(self, rss_feed, language):
        self.parser = WebParser(rss_feed, rotate_header=True)
        self.formatter = NewsFormatter(language)

    def _extract_news_feed_items(self, proxies):
        content = self.parser.get_content(proxies=proxies)
        if not content:
            return []
        try:
            news_feed = atoma.parse_rss_bytes(content)
            return news_feed.items
        except Exception as e:
            print(f"Lỗi parse RSS: {e}")
            return []

    def get_news_stream(self, proxies):
        news_feed_items = self._extract_news_feed_items(proxies)
        for entry in news_feed_items:
            formatted_entry = self.formatter.format_entry(entry)
            if formatted_entry:
                yield formatted_entry


class NewsFormatter:
    def __init__(self, language):
        self.language = language
        self.date_format = "%Y-%m-%d %H:%M:%S"
        self.id_regex = "[^0-9a-zA-Z_-]+"
        self.default_author = "Unknown"

    def format_entry(self, entry):
        # try:    
        #     description = self.format_description(entry)
        #     return News(
        #         self.construct_id(entry.title),
        #         entry.title,
        #         entry.link,
        #         self.unify_date(entry.pub_date),
        #         description,
        #         self.assign_author(entry.author),
        #         self.language
        #     )
        # except Exception:
        #     return None
        try:
            # Sử dụng getattr để tránh lỗi AttributeError nếu feed thiếu trường
            title = getattr(entry, 'title', 'No Title')
            link = getattr(entry, 'link', '')
            
            # Xử lý ngày tháng: nếu không có thì lấy thời gian hiện tại
            pub_date = getattr(entry, 'pub_date', None)
            formatted_date = self.unify_date(pub_date) if pub_date else datetime.now().strftime(self.date_format)

            # Xử lý tác giả
            author_raw = getattr(entry, 'author', self.default_author)

            return News(
                _id=self.construct_id(title),
                title=title,
                link=link,
                published=formatted_date,
                description=self.format_description(entry),
                author=self.assign_author(author_raw),
                language=self.language
            )
        except Exception as e:
            # Bỏ qua các entry bị lỗi định dạng nặng
            return None

    def construct_id(self, title):
        return re.sub(self.id_regex, "", title).lower()

    def unify_date(self, date):
        return date.strftime(self.date_format)

    def assign_author(self, author):
        return self.default_author if not author else author

    def format_description(self, entry):
        # Lấy nội dung mô tả an toàn
        raw_desc = getattr(entry, 'description', None)
        title = getattr(entry, 'title', "")
        
        # Nếu description trống, dùng title thay thế
        raw = raw_desc or title or ""
        
        # Làm sạch HTML tags và giới hạn độ dài
        tmp = re.sub("<.*?>", "", raw[:1000])
        
        # Cố gắng cắt chuỗi tại dấu chấm câu cuối cùng để nội dung có nghĩa
        index = tmp.rfind(".")
        if index != -1 and index > 10:
            short = tmp[:index + 1]
        else:
            short = tmp[:200] # Nếu không thấy dấu chấm, lấy 200 ký tự đầu
            
        return short if short.strip() else title
