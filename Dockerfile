# Stage 1: Build React/Vite frontend
FROM node:20-slim AS frontend-builder

WORKDIR /frontend
COPY frontend/package*.json ./
RUN npm ci
COPY frontend/ ./
RUN npm run build

# Stage 2: Python FastAPI backend + MCsquare
FROM python:3.11-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    MPLBACKEND=Agg

RUN apt-get update && apt-get install -y --no-install-recommends \
        libgomp1 \
        libpango-1.0-0 \
        libpangocairo-1.0-0 \
        libgdk-pixbuf-2.0-0 \
        shared-mime-info \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY backend/ ./backend/
COPY MCsquare/ ./MCsquare/
COPY --from=frontend-builder /frontend/dist ./frontend/dist

RUN chmod +x /app/MCsquare/MCsquare_linux* /app/MCsquare/MCsquare_double 2>/dev/null || true \
    && mkdir -p /app/backend/data/dicom_store /app/backend/data/results /app/backend/data/dicom_watch /app/backend/ml/models

WORKDIR /app/backend

EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/login', timeout=3)"

CMD ["python", "-u", "main.py"]
