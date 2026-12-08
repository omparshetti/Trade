FROM python:3.12.16-slim-bookworm

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    MODEL_ARTIFACTS_DIR=/var/lib/equitydesk/model-artifacts

WORKDIR /app
RUN apt-get update \
    && apt-get install -y --no-install-recommends libgomp1 \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /var/lib/equitydesk/model-artifacts

COPY pyproject.toml ./
COPY research ./research
RUN pip install --no-cache-dir .

EXPOSE 8090
CMD ["uvicorn", "research.api.main:app", "--host", "0.0.0.0", "--port", "8090"]
