"""Default tests to local media even when the developer has configured a real bucket."""
import pytest

from workers.config import get_settings


@pytest.fixture(autouse=True)
def local_media(monkeypatch):
    monkeypatch.setenv("STORAGE_PROVIDER", "local")
    get_settings.cache_clear()
    yield
    get_settings.cache_clear()
