import functools
from log import log


@log
class RetryOnException:
    def __init__(self, retries):
        self._retries = retries

    def __call__(self, function):
        functools.update_wrapper(self, function)
        initial_retries = self._retries  

        def wrapper(*args, **kwargs):
            retries = initial_retries
            self.logger.info(f"Calling {function.__name__}, retries: {retries}")
            last_exception = None
            while retries > 0:
                try:
                    return function(*args, **kwargs)
                except Exception as err:
                    last_exception = err
                    retries -= 1
                    self.logger.info(
                        f"Error in {function.__name__}: {err}. "
                        f"Retries left: {retries}"
                    )
            raise last_exception
        return wrapper

    def _raise_on_condition(self, retries, exception):
        if retries == 0:
            raise exception
        else:
            self.logger.info(f"Retries: {retries}")
