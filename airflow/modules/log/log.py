import logging


class Logger:
    __register = False

    def __init__(self):
        if not self.__register:
            self._init_default_register()

    def _init_default_register(self):
        Logger.__register = True

    def get_logger(self, filename):
        logger = logging.getLogger(filename)
        if not logger.handlers:
            logger.setLevel(logging.INFO)
        return logger


def log(cls):
    from airflow.models.baseoperator import BaseOperator
    if not issubclass(cls, BaseOperator):
        cls.logger = Logger().get_logger(cls.__name__)
    return cls
