"""
Tests for persistent rotating-file application diagnostics logging.
"""
import logging
from logging.handlers import RotatingFileHandler
from pathlib import Path

from main import configure_logging


def _detach_handler_for(log_path: Path) -> None:
    resolved = log_path.resolve()
    for target in (
        logging.getLogger(),
        logging.getLogger("uvicorn.error"),
        logging.getLogger("uvicorn.access"),
    ):
        for h in list(target.handlers):
            if isinstance(h, RotatingFileHandler) and Path(h.baseFilename).resolve() == resolved:
                target.removeHandler(h)
                h.close()


def test_configure_logging_writes_service_logs_without_duplicates(tmp_path):
    log_file = tmp_path / "logs" / "virtual_psqa.log"
    try:
        resolved = configure_logging(str(log_file))
        assert resolved == log_file.resolve()

        # Calling configure_logging repeatedly must be idempotent
        configure_logging(str(log_file))

        root = logging.getLogger()
        matching = [
            h
            for h in root.handlers
            if isinstance(h, RotatingFileHandler) and Path(h.baseFilename).resolve() == log_file.resolve()
        ]
        assert len(matching) == 1

        test_logger = logging.getLogger("services.orthanc_service")
        test_logger.info("Test import diagnostic message")
        matching[0].flush()

        contents = log_file.read_text(encoding="utf-8")
        assert contents.count("Test import diagnostic message") == 1
        assert "services.orthanc_service" in contents
    finally:
        _detach_handler_for(log_file)


def test_configure_logging_empty_path_disables_file_logging():
    assert configure_logging("") is None
